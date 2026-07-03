#!/bin/bash
#SBATCH --output=logs/%j_P53_binder_by_RF.out
#SBATCH --error=logs/%j_P53_binder_by_RF.err
#SBATCH --partition=cosb
#SBATCH --gres=gpu:1
#SBATCH --mem=40G
#SBATCH --cpus-per-task=8


#===============================================================================
# PART 1: RFdiffusion - Generate P53 binder backbones
#===============================================================================

module load apptainer

# Paths and settings
RF_sif="../../scrs/RFdiffusion/apptainer/RFdiffusion_20250509.sif"
RF_src="../../scrs/RFdiffusion/run_inference.py"
output_dir="outputs/P53_binder"
mkdir -p "${output_dir}" logs

# RFdiffusion parameters
rf_output_prefix="${output_dir}/P53_binder"
rf_input_pdb="target/MDM2_P53.pdb"
rf_contigs="80-100 B1-15/0"  # Binder (80-100aa), space separator, P53 chain B (1-15), chainbreak (/0)
rf_num_designs=5
rf_hotspot="B5,B9"  # Hotspot residues on P53 chain B
rf_ckpt="../../scrs/RFdiffusion/models/Complex_base_ckpt.pt"


# Run RFdiffusion
apptainer exec --nv -B /pasteur "${RF_sif}" bash -c "
  python3.9 ${RF_src} \
    inference.output_prefix=${rf_output_prefix} \
    inference.input_pdb=${rf_input_pdb} \
    'contigmap.contigs=[${rf_contigs}]' \
    inference.num_designs=${rf_num_designs} \
    'ppi.hotspot_res=[${rf_hotspot}]' \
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
cleaned_contigs=$(echo "${rf_contigs}" | sed 's/\/0//g')  # Remove chainbreak marker

# Split into parts
part1=$(echo "${cleaned_contigs}" | awk '{print $1}')
part2=$(echo "${cleaned_contigs}" | awk '{print $2}')

# Detect which is target (has letter) and which is binder (only numbers/hyphens)
if [[ $part1 =~ ^[A-Z] ]]; then
  target=$part1
  binder=$part2
else
  target=$part2
  binder=$part1
fi

# Change target's chain letter to B
target=$(echo "$target" | sed 's/^[A-Z]/B/')

contigs_str="${binder}:${target}"
echo "Derived MPNN contigs: ${contigs_str} (target=${target}, binder=${binder})"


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

# Run MPNN + AF2 validation
sif_bindcraft="../../scrs/BindCraft/apptainer/BindCraft_20250429.sif"

apptainer run --nv -B /pasteur -B /local "${sif_bindcraft}" \
  python -u ../../scrs/utils/mpnn_af2.py ${mpnn_af2_args}



