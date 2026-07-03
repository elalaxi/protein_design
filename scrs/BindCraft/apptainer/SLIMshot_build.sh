#!/bin/bash
#SBATCH --job-name=SLIMshot_build
#SBATCH --partition=cosb
#SBATCH --output=logs/SLIMshot_build_%j.out
#SBATCH --error=logs/SLIMshot_build_%j.err
#SBATCH --mem=40G
#SBATCH --cpus-per-task=8   

module load apptainer


apptainer build SLIMshot_20250429.sif SLIMshot_20250429.def