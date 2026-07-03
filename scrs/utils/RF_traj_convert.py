#!/usr/bin/env python3
"""Convert RFdiffusion trajectory PDBs for Mol* multi-model visualization."""

import argparse
from pathlib import Path

def convert_traj(input_file, output_file=None):
    """Convert a trajectory PDB to MolStar-compatible multi-model PDB."""
    input_path = Path(input_file)
    output_path = (
        input_path.parent / f"{input_path.stem}_molstar.pdb"
        if output_file is None else Path(output_file)
    )

    model_idx = 0
    prev_atom = None
    with open(input_path) as fin, open(output_path, "w") as fout:
        for line in fin:
            if line.startswith(("ATOM", "HETATM")):
                atom = int(line[6:11])
                if prev_atom is not None and atom == 1 and prev_atom > 1:
                    fout.write("ENDMDL\n")
                    model_idx += 1
                    fout.write(f"MODEL     {model_idx:4d}\n")
                elif prev_atom is None:
                    model_idx = 1
                    fout.write(f"MODEL     {model_idx:4d}\n")
                fout.write(line)
                prev_atom = atom
        if model_idx:
            fout.write("ENDMDL\nEND\n")
    return str(output_path)

def batch_convert(directory):
    """Convert all matching _traj.pdb files in a directory."""
    dirpath = Path(directory)
    if not dirpath.is_dir():
        print(f"Error: Not a directory: {directory}")
        return
    files = sorted(dirpath.glob("*_traj.pdb"))
    if not files:
        print(f"No *_traj.pdb files found in {directory}")
        return
    print(f"Converting {len(files)} trajectory files in {directory}")
    for f in files:
        print(f"  {f.name}", end=" ... ")
        out = convert_traj(f)
        print(f"→ {Path(out).name}")
    print("Done.")

def main():
    parser = argparse.ArgumentParser(
        description="Convert RFdiffusion trajectory PDBs to MolStar multi-model PDB."
    )
    parser.add_argument("input", type=str, help="Trajectory file or directory with *_traj.pdb files.")
    parser.add_argument("-o", "--output", type=str, help="Output filename (single-file mode only)")
    args = parser.parse_args()

    path = Path(args.input)
    if path.is_dir():
        batch_convert(path)
    else:
        out = convert_traj(path, args.output)
        print(f"Converted: {path} → {out}")

if __name__ == "__main__":
    main()
