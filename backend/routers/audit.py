from __future__ import annotations

from datetime import datetime
from typing import Any
from uuid import uuid4

from fastapi import APIRouter, HTTPException

from models.audit_job import (
    AuditJob,
    AuditStatus,
    AuditStatusResponse,
    StartAuditRequest,
    StartAuditResponse,
)
from models.results import AuditResults
from services.bias_metrics import build_demo_results
from services.counterfactual import generate_counterfactual_summary
from services.remediation import build_demo_simulation

router = APIRouter(prefix="/audit", tags=["audit"])

_AUDITS: dict[str, AuditJob] = {}


@router.post("/start", response_model=StartAuditResponse, status_code=201)
async def start_audit(payload: StartAuditRequest) -> StartAuditResponse:
    if len(payload.protected_attributes) < 1:
        raise HTTPException(status_code=422, detail="SCHEMA_INVALID")

    audit_id = uuid4().hex
    now = datetime.utcnow()
    _AUDITS[audit_id] = AuditJob(
        id=audit_id,
        user_id="demo-user",
        created_at=now,
        updated_at=now,
        name=payload.name,
        source_type=payload.source_type,
        csv_storage_path=payload.csv_storage_path,
        protected_attributes=payload.protected_attributes,
        outcome_column=payload.outcome_column,
        positive_outcome_value=payload.positive_outcome_value,
        feature_columns=payload.feature_columns,
        counterfactual_count=payload.counterfactual_count,
        intersectional_enabled=payload.intersectional_enabled,
        regulatory_context=payload.regulatory_context,
        status=AuditStatus.queued,
    )
    await generate_counterfactual_summary(
        payload.protected_attributes,
        payload.counterfactual_count,
    )
    return StartAuditResponse(
        audit_id=audit_id,
        status=AuditStatus.queued,
        estimated_duration_seconds=45,
    )


@router.get("/{audit_id}/status", response_model=AuditStatusResponse)
async def get_audit_status(audit_id: str) -> AuditStatusResponse:
    audit = _AUDITS.get(audit_id)
    if audit is None:
        raise HTTPException(status_code=404, detail="AUDIT_NOT_FOUND")

    next_progress = min(audit.progress_counterfactuals + 125, audit.counterfactual_count)
    if next_progress == audit.counterfactual_count:
        next_status = AuditStatus.complete
    elif next_progress >= int(audit.counterfactual_count * 0.75):
        next_status = AuditStatus.reporting
    elif next_progress >= int(audit.counterfactual_count * 0.5):
        next_status = AuditStatus.analyzing
    elif next_progress >= 1:
        next_status = AuditStatus.generating
    else:
        next_status = AuditStatus.parsing

    audit.progress_counterfactuals = next_progress
    audit.status = next_status
    audit.updated_at = datetime.utcnow()
    if audit.status == AuditStatus.complete and audit.results is None:
        audit.results = build_demo_results(audit.counterfactual_count)

    current_step = {
        AuditStatus.queued: "Queued",
        AuditStatus.parsing: "Schema parsed",
        AuditStatus.generating: "Generating counterfactuals",
        AuditStatus.analyzing: "Running bias analysis",
        AuditStatus.reporting: "Generating report card",
        AuditStatus.complete: "Complete",
        AuditStatus.error: "Error",
    }[audit.status]

    return AuditStatusResponse(
        audit_id=audit_id,
        status=audit.status,
        progress_counterfactuals=audit.progress_counterfactuals,
        total_counterfactuals=audit.counterfactual_count,
        current_step=current_step,
    )


@router.get("/{audit_id}/results", response_model=AuditResults)
async def get_audit_results(audit_id: str) -> AuditResults:
    audit = _AUDITS.get(audit_id)
    if audit is None:
        raise HTTPException(status_code=404, detail="AUDIT_NOT_FOUND")
    if audit.results is None:
        raise HTTPException(status_code=202, detail="AUDIT_IN_PROGRESS")
    return audit.results


@router.post("/{audit_id}/remediate")
async def run_remediation_simulation(
    audit_id: str,
    payload: dict[str, Any],
) -> dict[str, Any]:
    audit = _AUDITS.get(audit_id)
    if audit is None:
        raise HTTPException(status_code=404, detail="AUDIT_NOT_FOUND")

    thresholds = payload.get("thresholds", {})
    simulation = build_demo_simulation(audit_id, thresholds)
    audit.remediation_simulations.append(simulation)
    return simulation.model_dump()
