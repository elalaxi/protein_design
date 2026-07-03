# Design Tasks — Hands-on Exercises

After reviewing the demonstrations in `design_examples/`, complete the exercises below. Your goal is to design **de novo protein binders** against a new target protein called **PX** using the same three computational pipelines.

---

## Target protein: PX


| Property       | Value                                              |
| -------------- | -------------------------------------------------- |
| Structure file | `target/PX.pdb` (provided in each task folder)     |
| Chain          | A                                                  |
| Length         | 44 amino acids                                     |
| Sequence       | `SVIRSIIKSSRL EEDRKR YLMTLLDDIK GANDLAKFHQ MLVKII` |


Unlike the MDM2–p53 examples (a two-chain complex), **PX is a single-chain monomer**. You will design binders that bind to PX chain A.

> **Important:** The starter scripts and config files in this folder are based on the MDM2–p53 examples. Before submitting jobs, you must **update the configuration** to point to `PX.pdb`, set appropriate hotspot residues on PX, and adjust binder length and contigs. Use the `design_examples/` folder as a reference.

---

## Task overview


| Task folder                             | Method                   | Script to run           | Deliverable                                                  |
| --------------------------------------- | ------------------------ | ----------------------- | ------------------------------------------------------------ |
| `PX_binder_by_PX/`                      | PXDesign                 | `01_PX_MDM2_binder.sh`  | Validated PX binder designs + `summary.csv`                  |
| `PX_binder_by_RFdiffusion_proteinMPNN/` | RFdiffusion + MPNN + AF2 | `01_RF_PPX_binder.sh`   | Backbone designs, MPNN sequences, AF2-validated structures   |
| `PX_binder_by_Bindcraft/`               | BindCraft                | `01_BC_PX_binder.sh`    | Accepted binder designs in `output/`                         |
| `PX_binder_by_Boltzgen_API/`            | **Boltz Generation API** | `01_Boltz_PX_binder.sh` | Ranked designs + `results.csv` + predicted `.cif` structures |


You may work on **one, two, or all four** tasks depending on time available.

---

## Task 1: PX binder with PXDesign

**Folder:** `PX_binder_by_PX/`

### What to do

1. **Inspect the target structure**
  ```bash
   cd design_tasks/PX_binder_by_PX
   # Open target/PX.pdb in PyMOL or Mol* and identify potential binding surface residues
  ```
2. **Update the configuration file** `target/MDM2_binder.yaml`:
  - Change `file` to `"target/PX.pdb"`
  - Set `chains.A` as the target chain
  - Define **hotspot residues** on PX (residues you want the binder to contact)
  - Set an appropriate `binder_length` (e.g. 80–100 aa, as in the examples)
   Example starting point:
3. **Submit the job**
  ```bash
   sbatch 01_PX_MDM2_binder.sh
  ```
4. **Analyze results**
  - Check `Results/<timestamp>_MDM2_binder/design_outputs/*/summary.csv`
  - Identify designs passing AF2 and/or Protenix filters
  - Visualize top-ranked `.cif` structures

### Success criteria

- Job completes without errors
- At least one design passes validation filters (`passing-AF2-IG-easy/` or `passing-Protenix-basic/`)
- You can explain which metrics (ipTM, pLDDT, ipAE) support your top design

---

## Task 2: PX binder with RFdiffusion + ProteinMPNN + AlphaFold2

**Folder:** `PX_binder_by_RFdiffusion_proteinMPNN/`

### What to do

1. **Inspect the target structure** (`target/PX.pdb` — copy or symlink from the PX task folder if needed)
2. **Update** `01_RF_PPX_binder.sh`:
  - Set `rf_input_pdb="target/PX.pdb"`
  - Define **RFdiffusion contigs** for a PX binder, e.g.:
    ```
    80-100 A1-44/0    # 80–100 aa binder + PX chain A (1–44)
    ```
  - Set **hotspot residues** on PX chain A, e.g.:
    ```bash
    rf_hotspot="A10,A20,A30"   # replace with your chosen hotspots
    ```
  - Adjust `output_dir` and `rf_output_prefix` to reflect PX (e.g. `outputs/PX_binder`)
3. **Submit the job**
  ```bash
   cd design_tasks/PX_binder_by_RFdiffusion_proteinMPNN
   mkdir -p logs outputs
   sbatch 01_RF_PPX_binder.sh
  ```
4. **Analyze results**
  - Inspect RFdiffusion backbones: `outputs/PX_binder/PX_binder_*.pdb`
  - View diffusion trajectories in Mol*: `outputs/PX_binder/traj/*_molstar.pdb`
  - Rank MPNN/AF2 sequences: `outputs/PX_binder/mpnn_results.csv`
  - Open the best validated complex: `outputs/PX_binder/best.pdb`

### Success criteria

- RFdiffusion generates backbone designs
- MPNN produces sequences and AF2 validates the binder–PX complex
- You identify the best design based on `i_ptm`, `plddt`, and `i_pae` in `mpnn_results.csv`

---

## Task 3: PX binder with BindCraft

**Folder:** `PX_binder_by_Bindcraft/`

### What to do

1. **Update the configuration file** `target/PX_binder.json`:
  ```json
   {
       "design_path": "output/PX_binder",
       "binder_name": "PX_binder",
       "starting_pdb": "target/PX.pdb",
       "chains": "A",
       "target_hotspot_residues": "YOUR,HOTSPOT,RESIDUES",
       "lengths": [80, 100],
       "number_of_final_designs": 10
   }
  ```
2. **Update the submission script** `01_BC_PX_binder.sh`:
  - Point `--settings` to `target/PX_binder.json` (currently references `MDM2_binder.json`)
  - Update SLURM job name and log file names if desired
3. **Submit the job**
  ```bash
   cd design_tasks/PX_binder_by_Bindcraft
   mkdir -p logs
   sbatch 01_BC_PX_binder.sh
  ```
4. **Analyze results**
  - Check `output/PX_binder/Accepted/` for passing designs
  - Review `mpnn_design_stats.csv` for metrics
  - View trajectory animations: `output/PX_binder/Trajectory/Animation/*.html`

### Success criteria

- BindCraft run completes and produces accepted designs
- You can compare accepted vs. rejected designs and explain the filtering criteria

---

## General instructions

### Choosing hotspot residues

Hotspots guide the design toward specific regions of the target surface. To pick them:

1. Open `PX.pdb` in Mol*
2. Look for surface-exposed, chemically diverse residues (Arg, Lys, Tyr, Phe, Trp), hydrophobic residures are preferred
3. Select 2–4 residues that cluster on one face of the protein
4. Use these residue numbers in your config files

### Expected run times (approximate)


| Method                                        | Resource           | Time           |
| --------------------------------------------- | ------------------ | -------------- |
| PXDesign (10 samples)                         | 1 GPU              | ~15–30 min     |
| RFdiffusion + MPNN + AF2 (5 designs × 3 seqs) | 1 GPU              | ~15–30 min     |
| BindCraft (10 final designs)                  | 1 GPU              | ~1 hour        |
| **Boltz Generation API** (10 designs)         | **No GPU — cloud** | **~10–20 min** |


---

## Task 4: PX binder with Boltz Generation API

**Folder:** `PX_binder_by_Boltzgen_API/`

Unlike the other three methods, Boltz runs **entirely in the cloud** — no GPU allocation needed. You only need a Python environment and an API key.

### What to do

1. **Inspect the target structure**
  ```bash
   cd design_tasks/PX_binder_by_Boltzgen_API
   # Open target/PX.pdb in PyMOL or Mol* and identify 2–4 surface hotspot residues
  ```
2. **Update the configuration file** `target/PX_binder.yaml`:
  - Replace the example `epitope_residues` with your chosen hotspot positions (**0-indexed**)
  - Optionally adjust `value: "80..100"` to change the binder length range
   Residue reference (1-indexed → 0-indexed):

  | Residue | 1-idx | 0-idx | Character              |
  | ------- | ----- | ----- | ---------------------- |
  | R       | 4     | 3     | Basic, surface-exposed |
  | K       | 8     | 7     | Basic                  |
  | R       | 11    | 10    | Basic                  |
  | Y       | 19    | 18    | Aromatic, hydrophobic  |
  | K       | 28    | 27    | Basic                  |
  | K       | 35    | 34    | Basic                  |
  | F       | 36    | 35    | Aromatic, hydrophobic  |
  | K       | 42    | 41    | Basic                  |

3. **Submit the job**
  ```bash
   sbatch 01_Boltz_PX_binder.sh
  ```
4. **Analyze results** in `boltz-experiments/PX-binder-<timestamp>/`:
  - Open `results.csv` — designs ranked by `binding_confidence` ↓
  - Open top `.cif` files in Mol* or PyMOL:
  `results/pres_<id>/files/result/pres_<id>_predicted.cif`

### Success criteria

- Job completes and `results.csv` is produced
- At least one design has `binding_confidence > 0.3` and `iptm > 0.7`
- You can explain which hotspot choice influenced the designs

### Key metrics in `results.csv`


| Column                 | Meaning                                  | Good values |
| ---------------------- | ---------------------------------------- | ----------- |
| `binding_confidence`   | Overall binder–target binding confidence | > 0.3       |
| `iptm`                 | Interface TM-score                       | > 0.7       |
| `min_interaction_pae`  | Minimum interface PAE (Å)                | < 3         |
| `structure_confidence` | Overall structure quality                | > 0.3       |


---

