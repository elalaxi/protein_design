#!/bin/bash
# Here, we're partially noising and denoising from a starting structure, to generate diversity around this fold
# We first specify the output path, and the path to the 79aa input pdb, 2KL8
# We then specify the contig corresponding to what we want to noise.
# In this case, we want to noise the whole structure, so we specify [79-79], i.e. noise all 79 residues
# We could instead just noise the latter 59 residues, by specifying [A1-19/59]
# But, in either case, the contig length must sum to the length of the input pdb file
# We generate 10 designs, and noise and denoise 10 steps (20% of the full trajectory)
#!/usr/bin/bash
#SBATCH --output=logs/%j_design_partialdiffusion.out  # Append job ID to output file for uniqueness
#SBATCH --error=logs/%j_design_partialdiffusion.err
#SBATCH --partition=cyaa
#SBATCH --gres=gpu:1        # remember 1 GPU
#SBATCH --mem=40G
#SBATCH --cpus-per-task=16

module load apptainer

sif="/pasteur/appa/scratch/dvu/github/RFdiffusion/apptainer/RFdiffusion_20250509.sif"
src_dir="/pasteur/appa/scratch/dvu/github/RFdiffusion/run_inference.py"
apptainer exec --nv -B /pasteur  "${sif}" bash -c \
    "python3.9 ${src_dir} \
    inference.output_prefix=example_outputs/design_partialdiffusion \
    inference.input_pdb=input_pdbs/2KL8.pdb \
    'contigmap.contigs=[79-79]' \
    inference.num_designs=10 \
    diffuser.partial_T=10\
    inference.ckpt_override_path=/pasteur/appa/scratch/dvu/github/RFdiffusion/models/Base_ckpt.pt"
