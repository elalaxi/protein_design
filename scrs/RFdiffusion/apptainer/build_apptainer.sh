#!/bin/bash
#SBATCH --job-name=RFdiffusion_build
#SBATCH --partition=cyaa
#SBATCH --output=logs/RFdiffusion_build_%j.out
#SBATCH --error=logs/RFdiffusion_build_%j.err
#SBATCH --mem=80G
#SBATCH --cpus-per-task=8   

module load apptainer


apptainer build RFdiffusion_20250509.sif RF_20250509.def