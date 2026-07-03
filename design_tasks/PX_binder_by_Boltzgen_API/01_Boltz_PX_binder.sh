#!/usr/bin/env bash
#SBATCH --job-name=Boltz_PX
#SBATCH --output=logs/%j_PX_binder.out
#SBATCH --error=logs/%j_PX_binder.err
#SBATCH --partition=common
#SBATCH --mem=8G
#SBATCH --cpus-per-task=2
#SBATCH --time=4:00:00
#
# Design a de novo protein binder against the PX target using the Boltz Generation API.
# No GPU needed — all computation runs in the cloud via the REST API.
#
# Before submitting:
#   1. Open target/PX.pdb, choose 2–4 hotspot residues on the binding surface
#   2. Update epitope_residues in target/PX_binder.yaml
#   3. sbatch 01_Boltz_PX_binder.sh
#
# Outputs land in boltz-experiments/PX-binder-<timestamp>/ as:
#   run.json          — job metadata
#   results.csv       — ranked designs with all metrics
#   results/pres_*/   — per-design folder with predicted .cif structure

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

BOLTZ_API_KEY="${BOLTZ_API_KEY:-[YOUR API KEY]}"
BOLTZ_INPUT_YAML="target/PX_binder.yaml"
BOLTZ_RUN_NAME="PX-binder-$(date +%Y%m%d_%H%M%S)"
BOLTZ_ROOT_DIR="boltz-experiments"
BOLTZ_POLL_INTERVAL_SECONDS="10"
BOLTZ_AUTO_CONFIRM="true"    # skip interactive cost prompt when running under sbatch

export BOLTZ_API_KEY BOLTZ_INPUT_YAML BOLTZ_RUN_NAME BOLTZ_ROOT_DIR BOLTZ_POLL_INTERVAL_SECONDS BOLTZ_AUTO_CONFIRM

# ---------------------------------------------------------------------------
# Python environment — shared venv under scrs/
# Set up once (from workshop root): module load Python/3.12.9 && python3 -m venv scrs/.venv && scrs/.venv/bin/pip install -r requirements.txt
# ---------------------------------------------------------------------------

PYTHON="../../scrs/.venv/bin/python"

if [[ ! -x "${PYTHON}" ]]; then
  echo "Virtual environment not found. Run from the workshop root:" >&2
  echo "  module load Python/3.12.9 && python3 -m venv scrs/.venv && scrs/.venv/bin/pip install -r design_tasks/PX_binder_by_Boltzgen_API/requirements.txt" >&2
  exit 1
fi

mkdir -p "${BOLTZ_ROOT_DIR}" logs

exec "${PYTHON}" run_Boltzlab.py 2>&1 | tee "logs/$(date +%Y%m%d_%H%M%S)_PX_binder.log"
