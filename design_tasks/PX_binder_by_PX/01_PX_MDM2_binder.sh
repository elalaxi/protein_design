#!/usr/bin/bash
#SBATCH --output=logs/%A_%a.out  # %A=job ID, %a=array task ID
#SBATCH --error=logs/%A_%a.err
#SBATCH --job-name=PXdesign
#SBATCH --partition=gpu
#SBATCH --gres=gpu:1        # remember 1 GPU
#SBATCH --mem=40G
#SBATCH --cpus-per-task=8

module load apptainer


sif_path="../../scrs/PXDesign/apptainer/PXdesign_202605.sif"

mkdir -p Results


apptainer run --nv -B /pasteur -B /local \
  -B "../../scrs/PXDesign/release_data:/data/release_data" \
  -B "../../scrs/PXDesign/tool_weights:/data/tool_weights" \
  -B "../../scrs/PXDesign/cutlass:/data/cutlass" \
  --env PROTENIX_DATA_ROOT_DIR=/data/release_data/ccd_cache \
  --env TOOL_WEIGHTS_ROOT=/data/tool_weights \
  --env CUTLASS_PATH=/data/cutlass \
  "$sif_path" \
  pxdesign pipeline \
    --preset extended \
    --load_checkpoint_dir "../../scrs/PXDesign/release_data/checkpoint" \
    -i "target/MDM2_binder.yaml" \
    -o "Results/$(date +"%Y%m%d_%H%M%S")_MDM2_binder/" \
    --N_sample 10 \
    --dtype bf16 \
    --use_fast_ln False \
    --use_deepspeed_evo_attention True
