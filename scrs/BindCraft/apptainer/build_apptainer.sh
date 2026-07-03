#!/bin/bash
#SBATCH --job-name=BindCraft_build
#SBATCH --partition=cyaa
#SBATCH --output=logs/BindCraft_build_%j.out
#SBATCH --error=logs/BindCraft_build_%j.err
#SBATCH --mem=80G
#SBATCH --cpus-per-task=8   

module load apptainer


apptainer build BindCraft_20250429.sif BindCraft_20250428.def