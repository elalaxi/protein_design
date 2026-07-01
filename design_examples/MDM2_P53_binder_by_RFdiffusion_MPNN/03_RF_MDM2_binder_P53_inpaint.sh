#!/bin/bash
#SBATCH --output=logs/%j_MDM2_binder_P53_inpaint.out
#SBATCH --error=logs/%j_MDM2_binder_P53_inpaint.err
#SBATCH --partition=gpu
#SBATCH --gres=gpu:1
#SBATCH --mem=40G
#SBATCH --cpus-per-task=8


#===============================================================================
# PART 1: RFdiffusion - Generate MDM2 binder with P53 sequence inpainting
#===============================================================================

module load apptainer

# Paths and settings
RF_sif="../../scrs/RFdiffusion/apptainer/RFdiffusion_20250509.sif"
RF_src="../../scrs/RFdiffusion/run_inference.py"
output_dir="outputs/MDM2_binder_P53_inpaint"
mkdir -p "${output_dir}" logs

# RFdiffusion parameters
rf_output_prefix="${output_dir}/MDM2_binder_p53_inpaint"
rf_input_pdb="target/MDM2_P53.pdb"
rf_contigs="A1-82/0 30-50/B4-11/30-50"  # MDM2 A(1-82), chainbreak, 50aa, P53 B(4-11), 50aa
rf_num_designs=5
rf_inpaint_seq="B4/B7/B11"  # Keep these P53 residues during inpainting
rf_ckpt="../../scrs/RFdiffusion/models/Complex_base_ckpt.pt"


# Run RFdiffusion with sequence inpainting
apptainer exec --nv -B /pasteur "${RF_sif}" bash -c "
  python3.9 ${RF_src} \
    inference.output_prefix=${rf_output_prefix} \
    inference.input_pdb=${rf_input_pdb} \
    'contigmap.contigs=[${rf_contigs}]' \
    'contigmap.inpaint_seq=[${rf_inpaint_seq}]' \
    inference.num_designs=${rf_num_designs} \
    inference.ckpt_override_path=${rf_ckpt} \
    denoiser.noise_scale_ca=0 \
    denoiser.noise_scale_frame=0
"


#===============================================================================
# PART 2: Convert trajectory files for Mol* visualization
#===============================================================================

module load Python/3.10.13
python3 ../../scrs/utils/RF_traj_convert.py "${output_dir}/traj"

#===============================================================================
# PART 3: ProteinMPNN + AlphaFold2 validation
#===============================================================================

# MPNN settings
num_seqs=3                  # Number of sequences to sample per design
mpnn_sampling_temp=0.1      # Sampling temperature (higher = more diverse)
rm_aa="C"                   # Amino acids to exclude (cysteines)
use_solubleMPNN=false       # Use standard MPNN (soluble variant not yet supported in this script)

# AlphaFold settings
initial_guess=true          # Use soft initialization with RFdiffusion coordinates
num_recycles=3              # Number of recycles for AlphaFold prediction
use_multimer=true           # Use AlphaFold Multimer v3 parameters
af_params_dir="../../scrs/BindCraft/params"  # AlphaFold parameters directory

# Prepare arguments for mpnn_af2.py


# Extract target length (before /0)
[[ $(echo "${rf_contigs}" | cut -d'/' -f1) =~ ([0-9]+)-([0-9]+) ]] && target_len=$((${BASH_REMATCH[2]}-${BASH_REMATCH[1]}+1))

# Calculate min/max binder length from segments after /0
binder_parts=$(echo "${rf_contigs}" | sed 's/.*\/0 //')
min_len=0; max_len=0
for seg in $(echo "$binder_parts" | tr '/' ' '); do
  [[ $seg =~ ^([0-9]+)-([0-9]+)$ ]] && min_len=$((min_len + ${BASH_REMATCH[1]})) && max_len=$((max_len + ${BASH_REMATCH[2]}))
  [[ $seg =~ ^([0-9]+)$ ]] && min_len=$((min_len + ${BASH_REMATCH[1]})) && max_len=$((max_len + ${BASH_REMATCH[1]}))
  [[ $seg =~ ^[A-Z]([0-9]+)-([0-9]+)$ ]] && len=$((${BASH_REMATCH[2]} - ${BASH_REMATCH[1]} + 1)) && min_len=$((min_len + len)) && max_len=$((max_len + len))
done

contigs_str="${min_len}-${max_len}:B1-${target_len}"



# Build command arguments
mpnn_af2_args="--pdb=${rf_output_prefix}_0.pdb"
mpnn_af2_args="${mpnn_af2_args} --loc=${output_dir}"
mpnn_af2_args="${mpnn_af2_args} --contigs=${contigs_str}"
mpnn_af2_args="${mpnn_af2_args} --num_seqs=${num_seqs}"
mpnn_af2_args="${mpnn_af2_args} --num_designs=${rf_num_designs}"
mpnn_af2_args="${mpnn_af2_args} --mpnn_sampling_temp=${mpnn_sampling_temp}"
mpnn_af2_args="${mpnn_af2_args} --num_recycles=${num_recycles}"
mpnn_af2_args="${mpnn_af2_args} --rm_aa=${rm_aa}"
mpnn_af2_args="${mpnn_af2_args} --af_params_dir=${af_params_dir}"

# Add boolean flags
if [[ "${initial_guess}" == "true" ]]; then
  mpnn_af2_args="${mpnn_af2_args} --initial_guess"
fi

if [[ "${use_multimer}" == "true" ]]; then
  mpnn_af2_args="${mpnn_af2_args} --use_multimer"
fi

# For inpainting: preserve non-glycine residues (inpainted residues)
mpnn_af2_args="${mpnn_af2_args} --fix_inpainted"

# Run MPNN + AF2 validation
sif_bindcraft="../../scrs/BindCraft/apptainer/BindCraft_20250429.sif"

apptainer run --nv -B /pasteur -B /local "${sif_bindcraft}" \
  python -u ../../scrs/utils/mpnn_af2.py ${mpnn_af2_args}




