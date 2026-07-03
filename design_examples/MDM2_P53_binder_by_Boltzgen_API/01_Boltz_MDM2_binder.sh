#!/usr/bin/env bash
#SBATCH --job-name=Boltz_MDM2
#SBATCH --output=logs/%j_MDM2_binder.out
#SBATCH --error=logs/%j_MDM2_binder.err
#SBATCH --partition=common
#SBATCH --mem=8G
#SBATCH --cpus-per-task=2
#SBATCH --time=4:00:00
#
# Design a de novo protein binder against MDM2 using the Boltz Generation API.
# No GPU needed — all computation runs in the cloud via the REST API.
#
# Usage:
#   sbatch 01_Boltz_MDM2_binder.sh
#
# Outputs land in boltz-experiments/MDM2_binder/ as:
#   run.json          — job metadata
#   results.csv       — ranked designs with all metrics
#   results/pres_*/   — per-design folder with predicted .cif structure

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

BOLTZ_API_KEY="${BOLTZ_API_KEY:-[YOUR API KEY]}"
BOLTZ_INPUT_YAML="target/MDM2_binder.yaml"
BOLTZ_RUN_NAME="MDM2-binder-$(date +%Y%m%d_%H%M%S)"
BOLTZ_ROOT_DIR="boltz-experiments"
BOLTZ_POLL_INTERVAL_SECONDS="10"
BOLTZ_AUTO_CONFIRM="true"    # skip interactive cost prompt when running under sbatch

export BOLTZ_API_KEY BOLTZ_INPUT_YAML BOLTZ_RUN_NAME BOLTZ_ROOT_DIR BOLTZ_POLL_INTERVAL_SECONDS BOLTZ_AUTO_CONFIRM

# ---------------------------------------------------------------------------
# Python environment
# ---------------------------------------------------------------------------

PYTHON="../../scrs/.venv/bin/python"

mkdir -p "${BOLTZ_ROOT_DIR}" logs

exec "${PYTHON}" run_Boltzlab.py 2>&1 | tee "logs/$(date +%Y%m%d_%H%M%S)_MDM2_binder.log"
