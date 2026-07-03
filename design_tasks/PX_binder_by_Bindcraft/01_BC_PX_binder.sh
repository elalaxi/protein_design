#!/usr/bin/bash
#SBATCH --output=logs/%j_MDM2_binder.out 
#SBATCH --error=logs/%j_MDM2_binder.err
#SBATCH --partition=gpu
#SBATCH --gres=gpu:1        # remember 1 GPU
#SBATCH --mem=40G
#SBATCH --cpus-per-task=8

module load apptainer
sif_path="../../scrs/BindCraft/apptainer/BindCraft_20250429.sif"

# Define and run BindCraft command in one step
apptainer run --nv -B /pasteur -B /local $sif_path \
  python -u ../../scrs/BindCraft/bindcraft.py \
  --settings target/MDM2_binder.json \
  --filters ../../scrs/BindCraft/settings_filters/default_filters.json \
  --advanced ../../scrs/BindCraft/settings_advanced/default_4stage_multimer.json
