from __future__ import annotations

from datetime import datetime

from models.results import PerAttributeMetrics, RemediationSimulation


def build_simulation(
    *,
    audit_id: str,
    threshold_adjustments: dict[str, float],
    resulting_metrics: list[PerAttributeMetrics],
    accuracy_impact: float,
) -> RemediationSimulation:
    return RemediationSimulation(
        id=f"sim-{audit_id}-{int(datetime.utcnow().timestamp())}",
        audit_id=audit_id,
        created_at=datetime.utcnow(),
        threshold_adjustments=threshold_adjustments,
        resulting_metrics=resulting_metrics,
        accuracy_impact=accuracy_impact,
    )
