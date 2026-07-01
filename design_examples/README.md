# Design Examples — Workshop Demonstrations

This folder contains **completed demonstration runs** for protein binder design on the **MDM2–p53** system. During the workshop, these examples were used to show three different computational design pipelines and how to interpret their outputs.

---

## Biological system

All examples use the same starting structure: `target/MDM2_P53.pdb`

| Chain | Protein | Length | Role |
|-------|---------|--------|------|
| **A** | MDM2 (N-terminal domain) | 82 aa | E3 ubiquitin ligase that binds p53 |
| **B** | p53 transactivation peptide | 15 aa | Native peptide ligand of MDM2 |

**Design goal:** generate **de novo protein binders** that target either MDM2 or the p53 peptide, mimicking the natural MDM2–p53 interaction interface.

---

## Overview of the three pipelines

| Folder | Method | Workflow | Key idea |
|--------|--------|----------|----------|
| `MDM2_P53_binder_by_PXdesign/` | **PXDesign** | End-to-end diffusion design + built-in validation | Single command; validates with AlphaFold2 and Protenix |
| `MDM2_P53_binder_by_RFdiffusion_MPNN/` | **RFdiffusion + ProteinMPNN + AlphaFold2** | Backbone generation → sequence design → structure prediction | Modular pipeline; full control over each step |
| `MDM2_P53_binder_by_BindCraft/` | **BindCraft** | All-in-one automated binder design | Integrated RFdiffusion, MPNN, and AF2 filtering |

---

## 1. PXDesign (`MDM2_P53_binder_by_PXdesign/`)

### Scripts demonstrated

| Script | Target | Input config | Description |
|--------|--------|--------------|-------------|
| `01_PX_MDM2_binder.sh` | MDM2 (chain A) | `target/MDM2_binder.yaml` | Design a ~100 aa binder against MDM2 |
| `02_PX_P53_binder.sh` | p53 peptide (chain B) | `target/P53_binder.yaml` | Design a ~100 aa binder against the p53 peptide |

### Key parameters

- **Preset:** `extended` (full design + validation pipeline)
- **Samples:** 10 designs per run (`--N_sample 10`)
- **Hotspots (MDM2):** residues 28, 67 on chain A
- **Hotspots (p53):** residues 5, 9 on chain B
- **Binder length:** 100 amino acids

### How to run (for reference)

```bash
cd design_examples/MDM2_P53_binder_by_PXdesign
sbatch 01_PX_MDM2_binder.sh
sbatch 02_PX_P53_binder.sh
```

### Example results

Pre-computed outputs are in `Results/`:

```
Results/
└── YYYYMMDD_HHMMSS_<task_name>/
    └── design_outputs/<task_name>/
        ├── summary.csv              # Ranked designs with all metrics
        ├── orig_designed/           # All 10 initial designs
        ├── passing-AF2-IG-easy/     # Designs passing AF2 initial-guess filters
        └── passing-Protenix-basic/  # Designs passing Protenix filters
```

**MDM2 binder run** (`20260628_130428_MDM2_binder/`):
- 3 designs passed validation filters (ranks 1–3)
- Best design (rank 1): AF2 ipTM = 0.75, Protenix ipTM = 0.93, pLDDT = 93.2

**p53 binder run** (`20260628_131158_P53_binder/`):
- 1 design passed all filters (rank 1)
- Best design: AF2 ipTM = 0.66, Protenix ipTM = 0.90, pLDDT = 90.8

### Metrics to inspect in `summary.csv`

| Column | Meaning | Good values (approx.) |
|--------|---------|------------------------|
| `af2_iptm` | AlphaFold2 interface confidence | > 0.5 |
| `af2_ipAE` | Interface predicted aligned error (Å) | < 10 |
| `ptx_iptm` | Protenix interface confidence | > 0.8 |
| `ptx_plddt` | Protenix overall confidence | > 85 |
| `alpha`, `beta`, `loop` | Secondary structure content | Depends on design goal |

---

## 2. RFdiffusion + ProteinMPNN + AlphaFold2 (`MDM2_P53_binder_by_RFdiffusion_MPNN/`)

### Scripts demonstrated

| Script | Design task | RFdiffusion contigs | Hotspots |
|--------|-------------|---------------------|----------|
| `01_RF_P53_binder.sh` | p53 binder | `80-100 B1-15/0` | B5, B9 |
| `02_RF_MDM2_binder.sh` | MDM2 binder | `A1-82/0 80-100` | A21, A28, A35 |
| `03_RF_MDM2_binder_P53_inpaint.sh` | MDM2 binder with p53 motif inpainting | `A1-82/0 30-50/B4-11/30-50` | Sequence inpaint: B4, B7, B11 |

Each script runs **three stages**:

1. **RFdiffusion** — generate 5 backbone designs (GPU, Apptainer)
2. **Trajectory conversion** — convert diffusion trajectories for Mol* visualization
3. **ProteinMPNN + AlphaFold2** — design 3 sequences per backbone and validate with AF2 Multimer

### Contig notation (RFdiffusion)

```
A1-82/0 80-100
│       │  └── Binder: 80–100 aa (de novo)
│       └── Chain break
└── Target: MDM2 chain A, residues 1–82
```

For **sequence inpainting** (`03_RF_MDM2_binder_P53_inpaint.sh`), the binder backbone incorporates the p53 peptide segment (B4–11) while keeping those residues fixed during design — useful for mimicking native binding motifs.

### Example results

Pre-computed outputs are in `outputs/`:

```
outputs/
├── P53_binder/
│   ├── P53_binder_0.pdb … P53_binder_4.pdb   # RFdiffusion backbones
│   ├── traj/                                  # Diffusion trajectories (Mol* ready)
│   ├── mpnn_results.csv                       # MPNN + AF2 scores per sequence
│   ├── alphafold_detailed_output.csv          # Detailed AF2 metrics
│   ├── best.pdb                               # Top-ranked validated design
│   └── all_pdb/                               # All MPNN/AF2 models
├── MDM2_binder/
└── MDM2_binder_P53_inpaint/
```

**Key output files:**
- `mpnn_results.csv` — columns: `plddt`, `i_ptm`, `i_pae`, `rmsd`, `seq`
- `best.pdb` — highest-scoring validated complex structure

### How to run (for reference)

```bash
cd design_examples/MDM2_P53_binder_by_RFdiffusion_MPNN
sbatch 01_RF_P53_binder.sh
sbatch 02_RF_MDM2_binder.sh
sbatch 03_RF_MDM2_binder_P53_inpaint.sh
```

---

## 3. BindCraft (`MDM2_P53_binder_by_BindCraft/`)

### Scripts demonstrated

| Script | Target | Config | Binder length | Filters |
|--------|--------|--------|---------------|---------|
| `01_BC_MDM2_binder.sh` | MDM2 (chain A) | `target/MDM2_binder.json` | 80–100 aa | Default multimer |
| `02_BC_P53_binder.sh` | p53 (chain B) | `target/P53_binder.json` | 80–100 aa | Default multimer |
| `03_BC_MDM2_peptide_binder.sh` | MDM2 (chain A) | `target/MDM2_peptide_binder.json` | **10–20 aa** (peptide) | Peptide-specific |

BindCraft runs the full design cycle automatically: RFdiffusion backbone generation → ProteinMPNN sequence design → AlphaFold2 validation → filtering.

### Configuration files

**MDM2 binder** (`MDM2_binder.json`):
```json
{
    "starting_pdb": "target/MDM2_P53.pdb",
    "chains": "A",
    "target_hotspot_residues": "21,28,35",
    "lengths": [80, 100],
    "number_of_final_designs": 10
}
```

**Peptide binder** (`MDM2_peptide_binder.json`) — shorter binders using peptide-specific settings:
```json
{
    "lengths": [10, 20],
    ...
}
```

### Example results

Pre-computed outputs are in `output/`:

```
output/
├── MDM2_binder/
│   ├── Accepted/          # Designs passing all filters
│   ├── MPNN/              # MPNN sequence models
│   ├── Rejected/          # Failed designs
│   ├── Trajectory/        # RFdiffusion trajectories + animations
│   └── mpnn_design_stats.csv
├── P53_binder/
└── MDM2_peptide_binder/
```

### How to run (for reference)

```bash
cd design_examples/MDM2_P53_binder_by_BindCraft
sbatch 01_BC_MDM2_binder.sh
sbatch 02_BC_P53_binder.sh
sbatch 03_BC_MDM2_peptide_binder.sh
```

---

## Comparing the three methods

| Feature | PXDesign | RFdiffusion + MPNN + AF2 | BindCraft |
|---------|----------|--------------------------|-----------|
| Ease of use | Single command | Multi-step, highly configurable | Single command |
| Validation | AF2 + Protenix | AF2 Multimer only | AF2 Multimer |
| Customization | YAML config | Full control per stage | JSON settings |
| Trajectory visualization | No | Yes (Mol* trajectories) | Yes (HTML animations) |
| Peptide design | Not shown | Not shown | Yes (dedicated settings) |
| Inpainting | Not shown | Yes (script 03) | Not shown |

---

## Visualizing results

- **PXDesign:** open `.cif` files from `passing-*` folders in Mol*
- **RFdiffusion:** view `traj/*_molstar.pdb` trajectories in Mol*; inspect `best.pdb`
- **BindCraft:** open `Trajectory/Animation/*.html` in a browser; view accepted PDBs in PyMOL

---

## Shared resources

All pipelines use Apptainer containers and shared tool directories under `../../scrs/`:

| Tool | Container / script |
|------|---------------------|
| PXDesign | `scrs/PXDesign/apptainer/PXdesign_202605.sif` |
| RFdiffusion | `scrs/RFdiffusion/apptainer/RFdiffusion_20250509.sif` |
| BindCraft / MPNN / AF2 | `scrs/BindCraft/apptainer/BindCraft_20250429.sif` |
| Utilities | `scrs/utils/mpnn_af2.py`, `scrs/utils/RF_traj_convert.py` |

All jobs require **1 GPU**, **40 GB RAM**, and **8 CPUs** (SLURM partition: `gpu` or `your-own-partition`).
