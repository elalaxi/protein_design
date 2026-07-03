#!/bin/bash
#SBATCH --job-name=RFdiffusion_test
#SBATCH --partition=cyaa
#SBATCH --output=logs/RFdiffusion_test_%j.out
#SBATCH --error=logs/RFdiffusion_test_%j.err
#SBATCH --mem=80G
#SBATCH --cpus-per-task=8   

module load apptainer
sif="/pasteur/appa/scratch/dvu/github/RFdiffusion/RFdiffusion_20250509.sif"

apptainer run --nv -B /pasteur -B /local $sif 