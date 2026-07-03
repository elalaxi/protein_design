# Workshop Onboarding

Welcome to the Pasteur Protein Design Workshop. Complete the steps below **before the hands-on session** so you can follow the demonstrations and run the design tasks on the cluster.

## Link to the Slide

[Slides](https://indd.adobe.com/view/85753998-c80d-470c-8db4-b2f114077c4b)

---

## Checklist

- [ ] Read the data-sharing rules below
- [ ] Register for the no-code design platforms

For people that participate in session 3
- [ ] Install VS Code and required extensions
- [ ] Set up SSH access to maestro
- [ ] Copy the workshop folder to your personal scratch space
- [ ] Verify you can submit a test job

---

## General reminders

### Do not upload unpublished data to public design platforms

The no-code platforms listed below are **third-party web services**. Do **not** upload:

- Unpublished protein structures (PDB/CIF files)
- Unpublished *de novo* protein sequences
- Confidential or embargoed project data
- Patient-derived or proprietary sequences

---

## 1. Register for no-code design platforms

These web-based tools let you explore protein design without writing code or using the cluster. Create a free account on any platform you are interested in:

| Platform | URL | What it does |
|----------|-----|--------------|
| **PXDesign** (Protenix Server) | https://protenix-server.com/ | End-to-end binder design with Protenix-based validation |
| **Vecura** | https://app.vecura.com/ | Integrated protein design and analysis platform |
| **BoltzGen Lab** | https://lab.boltz.bio/login | Boltz-based generative protein design |


---

## 2. Set up VS Code and SSH (For session 3 only)

You will edit scripts, inspect configs, and browse results on the cluster through VS Code Remote SSH.

### Install VS Code

Download and install [Visual Studio Code](https://code.visualstudio.com/) on your laptop:

- **macOS / Windows / Linux:** https://code.visualstudio.com/download
- Launch VS Code and complete the initial setup wizard.

### Install the Remote – SSH extension

1. Open VS Code.
2. Go to **Extensions** (`Ctrl+Shift+X` / `Cmd+Shift+X`).
3. Search for **Remote - SSH** (publisher: Microsoft).
4. Click **Install**.

This extension lets you open folders on `maestro.pasteur.fr` as if they were local.

### Connect to the Pasteur cluster

1. Press `F1` (or `Cmd+Shift+P` on macOS) and run **Remote-SSH: Connect to Host…**
2. Enter your SSH target, for example:
   ```
   your_username@maestro.pasteur.fr
   ```
3. If prompted, choose **Linux** as the remote OS.
4. Enter your Pasteur password (or use your SSH key if configured).
5. Once connected, use **File → Open Folder** and navigate to your workshop copy (see Section 3).


### Recommended extensions for structural biology

Install these from the Extensions panel while connected to the remote host (or locally):

| Extension          | Purpose                                                              |
| ------------------ | -------------------------------------------------------------------- |
| **bioSyntax**      | Syntax highlighting for PDB, FASTA, and other bioinformatics formats |
| **Protein Viewer** | Preview protein structures inside VS Code                            |
| **Python**         | Helpful if you inspect or edit utility scripts                       |
| **Rainbow CSV**    | Easier reading of design output tables (`summary.csv`, etc.)         |
|                    |                                                                      |



---

## 3. Copy the workshop folder

Do **not** work directly in the shared workshop directory. Copy it to your own scratch space so you can edit files and write outputs without affecting other participants.

### On the cluster (recommended)

```bash
# Replace YOUR_USER with your Pasteur username
cp -r /pasteur/helix/scratch/dvu/202607_Pasteur_protein_design_workshop \
      /pasteur/helix/scratch/YOUR_USER/202607_Pasteur_protein_design_workshop
```

Then open your copy in VS Code:

```
/pasteur/helix/scratch/YOUR_USER/202607_Pasteur_protein_design_workshop
```

### Folder layout (after copying)

```
202607_Pasteur_protein_design_workshop/
├── on-boarding.md          ← you are here
├── design_examples/        ← demonstration runs (MDM2–p53); see README inside
├── design_tasks/           ← hands-on exercises (PX binder); see README inside
└── scrs/                   ← tools, containers, and utility scripts
```

---

Good luck, and enjoy designing proteins!
