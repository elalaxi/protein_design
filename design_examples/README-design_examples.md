# Design Examples — Workshop Demonstrations

This folder contains **demonstration scripts and pre-configured runs** for protein binder design on the **MDM2–p53** system. Each pipeline is represented by **one script** that designs a **de novo MDM2 binder** (chain A), so you can compare methods on the same target.

---

## Biological system

All examples use the same starting structure: `target/MDM2_P53.pdb`

| Chain | Protein                     | Length | Role                               |
| ----- | --------------------------- | ------ | ---------------------------------- |
| **A** | MDM2 (N-terminal domain)    | 82 aa  | E3 ubiquitin ligase that binds p53 |
| **B** | p53 transactivation peptide | 15 aa  | Native peptide ligand of MDM2      |

**Design goal (all examples):** generate a **de novo protein binder** against **MDM2 chain A**, targeting the same binding surface region.

---

## Overview of the four pipelines

| Folder                                 | Method                                     | Script                      | Key idea                                               |
| -------------------------------------- | ------------------------------------------ | --------------------------- | ------------------------------------------------------ |
| `MDM2_P53_binder_by_PXdesign/`         | **PXDesign**                               | `01_PX_MDM2_binder.sh`      | Single command; validates with AlphaFold2 and Protenix |
| `MDM2_P53_binder_by_RFdiffusion_MPNN/` | **RFdiffusion + ProteinMPNN + AlphaFold2** | `01_RF_MDM2_binder.sh`      | Modular pipeline; full control over each step          |
| `MDM2_P53_binder_by_BindCraft/`        | **BindCraft**                              | `01_BC_MDM2_binder.sh`      | Integrated RFdiffusion, MPNN, and AF2 filtering        |
| `MDM2_P53_binder_by_Boltzgen_API/`     | **BoltzGen API**                           | `01_Boltz_MDM2_binder.sh`   | Cloud API; no GPU needed                               |

---

## 1. PXDesign (`MDM2_P53_binder_by_PXdesign/`)

### Script

| Script                 | Target         | Input config              | Description                          |
| ---------------------- | -------------- | ------------------------- | ------------------------------------ |
| `01_PX_MDM2_binder.sh` | MDM2 (chain A) | `target/MDM2_binder.yaml` | Design a ~100 aa binder against MDM2 |

### Key parameters

- **Preset:** `extended` (full design + validation pipeline)
- **Samples:** 10 designs per run (`--N_sample 10`)
- **Hotspots:** residues 28, 67 on chain A
- **Binder length:** 100 amino acids

### How to run

```bash
cd design_examples/MDM2_P53_binder_by_PXdesign
sbatch 01_PX_MDM2_binder.sh
```

### Expected outputs

```
Results/
└── YYYYMMDD_HHMMSS_MDM2_binder/
    └── design_outputs/MDM2_binder/
        ├── summary.csv              # Ranked designs with all metrics
        ├── orig_designed/           # All 10 initial designs
        ├── passing-AF2-IG-easy/     # Designs passing AF2 initial-guess filters
        └── passing-Protenix-basic/  # Designs passing Protenix filters
```

### Metrics to inspect in `summary.csv`

| Column                  | Meaning                               | Good values (approx.)  |
| ----------------------- | ------------------------------------- | ---------------------- |
| `af2_iptm`              | AlphaFold2 interface confidence       | > 0.5                  |
| `af2_ipAE`              | Interface predicted aligned error (Å) | < 10                   |
| `ptx_iptm`              | Protenix interface confidence         | > 0.8                  |
| `ptx_plddt`             | Protenix overall confidence           | > 85                   |
| `alpha`, `beta`, `loop` | Secondary structure content           | Depends on design goal |

---

## 2. RFdiffusion + ProteinMPNN + AlphaFold2 (`MDM2_P53_binder_by_RFdiffusion_MPNN/`)

### Script

| Script                 | Target         | RFdiffusion contigs | Hotspots          |
| ---------------------- | -------------- | ------------------- | ----------------- |
| `01_RF_MDM2_binder.sh` | MDM2 (chain A) | `A1-82/0 80-100`    | A21, A28, A35     |

The script runs **three stages**:

1. **RFdiffusion** — generate 5 backbone designs (GPU, Apptainer)
2. **Trajectory conversion** — convert diffusion trajectories for Mol* visualization
3. **ProteinMPNN + AlphaFold2** — design 3 sequences per backbone and validate with AF2 Multimer

### Contig notation

```
A1-82/0 80-100
│       │  └── Binder: 80–100 aa (de novo)
│       └── Chain break
└── Target: MDM2 chain A, residues 1–82
```

### How to run

```bash
cd design_examples/MDM2_P53_binder_by_RFdiffusion_MPNN
sbatch 01_RF_MDM2_binder.sh
```

### Expected outputs

```
outputs/MDM2_binder/
├── MDM2_binder_0.pdb … MDM2_binder_4.pdb   # RFdiffusion backbones
├── traj/                                    # Diffusion trajectories (Mol* ready)
├── mpnn_results.csv                         # MPNN + AF2 scores per sequence
├── alphafold_detailed_output.csv            # Detailed AF2 metrics
├── best.pdb                                 # Top-ranked validated design
└── all_pdb/                                 # All MPNN/AF2 models
```

**Key output files:**

- `mpnn_results.csv` — columns: `plddt`, `i_ptm`, `i_pae`, `rmsd`, `seq`
- `best.pdb` — highest-scoring validated complex structure

---

## 3. BindCraft (`MDM2_P53_binder_by_BindCraft/`)

### Script

| Script                 | Target         | Config                    | Binder length |
| ---------------------- | -------------- | ------------------------- | ------------- |
| `01_BC_MDM2_binder.sh` | MDM2 (chain A) | `target/MDM2_binder.json` | 80–100 aa     |

BindCraft runs the full design cycle automatically: RFdiffusion backbone generation → ProteinMPNN sequence design → AlphaFold2 validation → filtering.

### Configuration (`target/MDM2_binder.json`)

```json
{
    "starting_pdb": "target/MDM2_P53.pdb",
    "chains": "A",
    "target_hotspot_residues": "21,28,35",
    "lengths": [80, 100],
    "number_of_final_designs": 10
}
```

### How to run

```bash
cd design_examples/MDM2_P53_binder_by_BindCraft
sbatch 01_BC_MDM2_binder.sh
```

### Expected outputs

```
output/MDM2_binder/
├── Accepted/          # Designs passing all filters
├── MPNN/              # MPNN sequence models
├── Rejected/          # Failed designs
├── Trajectory/        # RFdiffusion trajectories + animations
└── mpnn_design_stats.csv
```

---

## 4. Boltz Generation API (`MDM2_P53_binder_by_Boltzgen_API/`)

### Script

| Script                    | Target         | Config                    | Description                                          |
| ------------------------- | -------------- | ------------------------- | ---------------------------------------------------- |
| `01_Boltz_MDM2_binder.sh` | MDM2 (chain A) | `target/MDM2_binder.yaml` | Design an 80–100 aa binder against MDM2 via cloud API |

Unlike the GPU-based pipelines, Boltz runs entirely in the cloud — no Apptainer container or cluster GPU is required. A **one-time Python environment setup** is needed:

```bash
# From the workshop root
module load Python/3.12.9
python3 -m venv scrs/.venv
scrs/.venv/bin/pip install -r design_examples/MDM2_P53_binder_by_Boltzgen_API/requirements.txt
```

Set your API key in the script or export `BOLTZ_API_KEY` before submitting.

### Configuration (`target/MDM2_binder.yaml`)

```yaml
target:
  type: no_template
  entities:
  - type: protein
    value: LVRPKPLLLKLLKSVGAQKDTYTMKEVLFYLGQYIMTKRLYDAAQQHIVYCSNDLLGDLFGVPSFSVKEHRKIYTMIYRNLV
    chain_ids: [A]
  epitope_residues:
    A: [20, 27, 34]   # 0-indexed hotspot residues (= positions 21, 28, 35)
binder_specification:
  type: no_template
  modality: custom_protein
  entities:
  - type: designed_protein
    chain_ids: [B]
    value: "80..100"
  rules:
    excluded_amino_acids: [C]
    max_hydrophobic_fraction: 0.5
num_proteins: 10
```

Key fields:

- `epitope_residues` — 0-indexed positions on the target the binder should contact (hotspots)
- `value: "80..100"` — binder length range in amino acids
- `modality` — `custom_protein`, `peptide`, `antibody`, or `nanobody`

### How to run

```bash
cd design_examples/MDM2_P53_binder_by_Boltzgen_API
sbatch 01_Boltz_MDM2_binder.sh
```

The script will:

1. Estimate the API cost (auto-confirmed under sbatch)
2. Submit the design job and poll every 10 s
3. Download all designed structures once complete
4. Write a ranked `results.csv`

### Expected outputs

```
boltz-experiments/
└── MDM2-binder-<timestamp>/
    ├── run.json          # Full job metadata (engine version, status, input)
    ├── results.csv       # Ranked designs with all metrics
    └── results/
        ├── index.jsonl   # Raw per-design metadata
        └── pres_<id>/
            └── files/result/
                ├── pres_<id>_predicted.cif  # Predicted complex structure
                ├── metrics.json             # Per-design metrics
                └── pae.npz                  # Predicted aligned error
```

### Metrics in `results.csv`

| Column                 | Meaning                                  | Good values (approx.) |
| ---------------------- | ---------------------------------------- | --------------------- |
| `binding_confidence`   | Overall binder–target binding confidence | > 0.3                 |
| `iptm`                 | Interface predicted TM-score             | > 0.7                 |
| `min_interaction_pae`  | Minimum interface PAE (Å)                | < 3                   |
| `structure_confidence` | Overall structure quality                | > 0.3                 |
| `helix_fraction`       | Fraction of helical secondary structure  | Design-dependent      |

---

## Comparing the four methods

| Feature                  | PXDesign       | RFdiffusion + MPNN + AF2 | BindCraft      | Boltz API                 |
| ------------------------ | -------------- | ------------------------ | -------------- | ------------------------- |
| Script per pipeline      | 1              | 1                        | 1              | 1                         |
| Ease of use              | Single command | Multi-step, configurable | Single command | Single command            |
| Infrastructure           | Cluster GPU    | Cluster GPU              | Cluster GPU    | **Cloud (no GPU needed)** |
| Validation               | AF2 + Protenix | AF2 Multimer             | AF2 Multimer   | Built-in (Boltz-2)        |
| Customization            | YAML config    | Full control per stage   | JSON settings  | YAML config               |
| Trajectory visualization | No             | Yes (Mol*)               | Yes (HTML)     | No                        |
| Output format            | `.cif`         | `.pdb`                   | `.pdb`         | `.cif`                    |

---

## Visualizing results

- **PXDesign:** open `.cif` files from `passing-*` folders in Mol*
- **RFdiffusion:** view `traj/*_molstar.pdb` trajectories in Mol*; inspect `best.pdb`
- **BindCraft:** open `Trajectory/Animation/*.html` in a browser; view accepted PDBs in PyMOL
- **Boltz API:** open `results/pres_<id>/files/result/pres_<id>_predicted.cif` in Mol* or PyMOL

---

## Shared resources

The GPU-based pipelines use Apptainer containers and shared tool directories under `../../scrs/`:

| Tool                   | Container / script                                        |
| ---------------------- | --------------------------------------------------------- |
| PXDesign               | `scrs/PXDesign/apptainer/PXdesign_202605.sif`             |
| RFdiffusion            | `scrs/RFdiffusion/apptainer/RFdiffusion_20250509.sif`     |
| BindCraft / MPNN / AF2   | `scrs/BindCraft/apptainer/BindCraft_20250429.sif`         |
| Boltz API (Python)     | `scrs/.venv/` + `run_Boltzlab.py`                         |
| Utilities              | `scrs/utils/mpnn_af2.py`, `scrs/utils/RF_traj_convert.py` |

GPU jobs require **1 GPU**, **40 GB RAM**, and **8 CPUs** (SLURM partition: `gpu`).

The **Boltz API** runs on the **common** partition — no GPU needed, only the shared Python environment and an API key.
