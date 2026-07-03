#!/bin/bash
#SBATCH --job-name=apptainer_build
#SBATCH --partition=common
#SBATCH --output=logs/apptainer_build_%j.out
#SBATCH --error=logs/apptainer_build_%j.err
#SBATCH --mem=80G
#SBATCH --cpus-per-task=8   

module load apptainer


apptainer build PXdesign_202605.sif PXdesign_202605.def