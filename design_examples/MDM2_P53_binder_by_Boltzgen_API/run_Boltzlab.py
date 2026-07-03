#!/usr/bin/env python3
"""Run a Boltz protein design job via the Boltz Generation API.

Configuration is read from environment variables (set in the shell scripts):

  BOLTZ_API_KEY               API key (required)
  BOLTZ_INPUT_YAML            Path to input YAML  [default: hackathon.yaml]
  BOLTZ_RUN_NAME              Idempotency key / output folder name
  BOLTZ_ROOT_DIR              Parent directory for downloaded runs  [default: boltz-experiments]
  BOLTZ_POLL_INTERVAL_SECONDS Poll interval while waiting for the job  [default: 10]

Output structure
----------------
  <BOLTZ_ROOT_DIR>/<BOLTZ_RUN_NAME>/
    run.json          — full job metadata from the API
    results.csv       — designs ranked by binding_confidence ↓, min_interaction_pae ↑
    results/
      index.jsonl     — raw per-design metadata
      pres_<id>/
        files/result/
          pres_<id>_predicted.cif   — predicted complex structure
          metrics.json              — per-design metrics
          pae.npz                   — predicted aligned error matrix
"""

from __future__ import annotations

import csv, logging, os, sys, time
from dataclasses import dataclass
from pathlib import Path

import yaml
from boltz_api import Boltz

logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
log = logging.getLogger(__name__)

TERMINAL_STATUSES = ("succeeded", "failed", "stopped")

CSV_FIELDS = (
    "rank",
    "result_id",
    "created_at",
    "binder_sequence",
    "binder_length",
    "binding_confidence",
    "structure_confidence",
    "iptm",
    "min_interaction_pae",
    "helix_fraction",
    "sheet_fraction",
    "loop_fraction",
)


@dataclass(frozen=True)
class BoltzLabSettings:
    """Runtime settings resolved from environment variables."""

    input_yaml: Path
    run_name: str
    root_dir: Path
    poll_interval_seconds: float
    auto_confirm: bool  # skip interactive prompt (e.g. when running under sbatch)

    @classmethod
    def from_env(cls, script_dir: Path | None = None) -> BoltzLabSettings:
        base_dir = script_dir or Path(__file__).resolve().parent
        return cls(
            input_yaml=Path(os.environ.get("BOLTZ_INPUT_YAML", base_dir / "target/MDM2_binder.yaml")),
            run_name=os.environ.get("BOLTZ_RUN_NAME", "MDM2-binder"),
            root_dir=Path(os.environ.get("BOLTZ_ROOT_DIR", base_dir / "boltz-experiments")),
            poll_interval_seconds=float(os.environ.get("BOLTZ_POLL_INTERVAL_SECONDS", "10")),
            auto_confirm=os.environ.get("BOLTZ_AUTO_CONFIRM", "false").lower() in {"1", "true", "yes"},
        )


@dataclass(frozen=True)
class DesignPayload:
    """Parsed protein design request from the input YAML."""

    target: dict
    binder_specification: dict
    num_proteins: int
    binder_chain_id: str

    @classmethod
    def from_yaml(cls, yaml_path: Path) -> DesignPayload:
        with yaml_path.open(encoding="utf-8") as fh:
            payload = yaml.safe_load(fh)
        binder_chain_id = next(
            entity["chain_ids"][0]
            for entity in payload["binder_specification"]["entities"]
            if entity.get("type") == "designed_protein"
        )
        return cls(
            target=payload["target"],
            binder_specification=payload["binder_specification"],
            num_proteins=payload["num_proteins"],
            binder_chain_id=binder_chain_id,
        )


class BoltzDesignRunner:
    """Orchestrate estimate → confirm → submit → poll → download → CSV export."""

    def __init__(self, settings: BoltzLabSettings) -> None:
        self.settings = settings
        self.client = self._create_client()
        self.payload = DesignPayload.from_yaml(settings.input_yaml)

    @staticmethod
    def _create_client() -> Boltz:
        if not os.environ.get("BOLTZ_API_KEY"):
            raise RuntimeError("Set BOLTZ_API_KEY before running (see the shell scripts)")
        return Boltz()

    def run(self) -> int:
        try:
            self._step("Setup")
            log.info("Input YAML : %s", self.settings.input_yaml)
            log.info("Run name   : %s", self.settings.run_name)
            log.info("# designs  : %d", self.payload.num_proteins)

            self._step("Cost estimate")
            if not self._estimate_and_confirm():
                return 0

            self._step("Submit design job")
            design = self._submit()

            self._step("Waiting for completion")
            design = self._poll(design.id)

            self._step("Fetch results")
            results = self._fetch_results(design.id)

            self._step("Download & export CSV")
            run_dir = self._download_and_export(design.id, results)
            log.info("Done — output directory: %s", run_dir)
            return 0

        except RuntimeError as err:
            log.error("%s", err)
            return 1

    @staticmethod
    def _step(title: str) -> None:
        log.info("--- %s ---", title)

    def _estimate_and_confirm(self) -> bool:
        estimate = self.client.protein.design.estimate_cost(
            target=self.payload.target,
            binder_specification=self.payload.binder_specification,
            num_proteins=self.payload.num_proteins,
            idempotency_key=self.settings.run_name,
        )
        bd = estimate.breakdown
        log.info(
            "Estimated cost: $%s  (%d units × $%s for %s)",
            estimate.estimated_cost_usd, bd.num_units, bd.cost_per_unit_usd, bd.application,
        )
        if self.settings.auto_confirm:
            log.info("BOLTZ_AUTO_CONFIRM=true — launching without interactive prompt.")
            return True
        answer = input(
            f"Estimated cost: ${estimate.estimated_cost_usd} for {self.payload.num_proteins} designs. "
            "Launch? [y/N]: "
        ).strip().lower()
        if answer not in {"y", "yes"}:
            log.info("Cancelled.")
            return False
        return True

    def _submit(self):
        design = self.client.protein.design.start(
            target=self.payload.target,
            binder_specification=self.payload.binder_specification,
            num_proteins=self.payload.num_proteins,
            idempotency_key=self.settings.run_name,
        )
        log.info("Job ID: %s", design.id)
        return design

    def _poll(self, design_id: str):
        design = self.client.protein.design.retrieve(design_id)
        while design.status not in TERMINAL_STATUSES:
            time.sleep(self.settings.poll_interval_seconds)
            design = self.client.protein.design.retrieve(design_id)
            p = design.progress
            log.info("%s — %d / %d binders generated", design.status,
                     p.num_proteins_generated, p.total_proteins_to_generate)
        if design.status == "failed":
            raise RuntimeError(f"Design job failed: {design.error}")
        log.info("Status: %s", design.status)
        return design

    def _fetch_results(self, design_id: str):
        results = list(self.client.protein.design.list_results(design_id))
        return sorted(
            results,
            key=lambda r: (-r.metrics.binding_confidence, r.metrics.min_interaction_pae),
        )

    def _download_and_export(self, design_id: str, results) -> Path:
        run_dir = Path(
            self.client.experiments.download_results(
                id=design_id,
                name=self.settings.run_name,
                root_dir=str(self.settings.root_dir),
                poll_interval_seconds=self.settings.poll_interval_seconds,
            )
        )
        csv_path = run_dir / "results.csv"
        with csv_path.open("w", newline="", encoding="utf-8") as fh:
            writer = csv.DictWriter(fh, fieldnames=CSV_FIELDS)
            writer.writeheader()
            for rank, result in enumerate(results, start=1):
                writer.writerow(self._to_row(rank, result))
        log.info("Exported %d results → %s", len(results), csv_path)
        return run_dir

    def _binder_sequence(self, result) -> str:
        cid = self.payload.binder_chain_id
        return next(e.value for e in result.entities if cid in e.chain_ids)

    def _to_row(self, rank: int, result) -> dict:
        seq = self._binder_sequence(result)
        m = result.metrics
        return {
            "rank": rank,
            "result_id": result.id,
            "created_at": result.created_at.isoformat(),
            "binder_sequence": seq,
            "binder_length": len(seq),
            "binding_confidence": m.binding_confidence,
            "structure_confidence": m.structure_confidence,
            "iptm": m.iptm,
            "min_interaction_pae": m.min_interaction_pae,
            "helix_fraction": m.helix_fraction,
            "sheet_fraction": m.sheet_fraction,
            "loop_fraction": m.loop_fraction,
        }


def main() -> int:
    settings = BoltzLabSettings.from_env()
    return BoltzDesignRunner(settings).run()


if __name__ == "__main__":
    sys.exit(main())
