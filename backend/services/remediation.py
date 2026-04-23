from __future__ import annotations

from datetime import datetime

from models.results import RemediationSimulation


def build_demo_simulation(
    audit_id: str,
    threshold_adjustments: dict[str, float],
) -> RemediationSimulation:
    impact = sum(abs(0.5 - threshold) for threshold in threshold_adjustments.values())
    return RemediationSimulation(
        id=f"sim-{audit_id}",
        audit_id=audit_id,
        created_at=datetime.utcnow(),
        threshold_adjustments=threshold_adjustments,
        resulting_metrics=[],
        accuracy_impact=-(impact * 0.04),
    )
