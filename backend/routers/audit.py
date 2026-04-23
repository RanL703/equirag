from __future__ import annotations

import asyncio
from datetime import datetime
from typing import Any
from uuid import uuid4

from fastapi import APIRouter, HTTPException, Query, Response

from models.audit_job import (
    AuditJob,
    AuditListItem,
    AuditListResponse,
    AuditStatus,
    AuditStatusResponse,
    StartAuditRequest,
    StartAuditResponse,
)
from models.results import AuditResults
from services.bias_metrics import compute_audit_results, compute_remediation_results
from services.remediation import build_simulation
from services.report_card import render_report_card

router = APIRouter(prefix="/audit", tags=["audit"])

_AUDITS: dict[str, AuditJob] = {}


@router.post("/start", response_model=StartAuditResponse, status_code=201)
async def start_audit(payload: StartAuditRequest) -> StartAuditResponse:
    _validate_start_request(payload)

    audit_id = uuid4().hex
    now = datetime.utcnow()
    audit = AuditJob(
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
        rows=payload.rows,
    )
    _AUDITS[audit_id] = audit
    asyncio.create_task(_process_audit(audit_id))
    return StartAuditResponse(
        audit_id=audit_id,
        status=AuditStatus.queued,
        estimated_duration_seconds=20,
    )


@router.get("/{audit_id}/status", response_model=AuditStatusResponse)
async def get_audit_status(audit_id: str) -> AuditStatusResponse:
    audit = _get_audit(audit_id)
    return AuditStatusResponse(
        audit_id=audit.id,
        status=audit.status,
        progress_counterfactuals=audit.progress_counterfactuals,
        total_counterfactuals=audit.counterfactual_count,
        current_step=_current_step(audit.status),
        error_message=audit.error_message,
    )


@router.get("/{audit_id}/results", response_model=AuditResults)
async def get_audit_results(audit_id: str) -> AuditResults:
    audit = _get_audit(audit_id)
    if audit.results is None:
        raise HTTPException(status_code=202, detail="AUDIT_IN_PROGRESS")
    return audit.results


@router.get("/list", response_model=AuditListResponse)
async def list_audits(
    page: int = Query(default=1, ge=1),
    limit: int = Query(default=20, ge=1, le=100),
    status: AuditStatus | None = Query(default=None),
) -> AuditListResponse:
    audits = sorted(_AUDITS.values(), key=lambda audit: audit.created_at, reverse=True)
    if status is not None:
        audits = [audit for audit in audits if audit.status == status]

    start_index = (page - 1) * limit
    page_items = audits[start_index : start_index + limit]
    return AuditListResponse(
        audits=[
            AuditListItem(
                audit_id=audit.id,
                name=audit.name,
                created_at=audit.created_at,
                status=audit.status,
                overall_severity=audit.results.overall_severity.value if audit.results else None,
                dataset_rows=len(audit.rows),
            )
            for audit in page_items
        ],
        total=len(audits),
        page=page,
    )


@router.delete("/{audit_id}", status_code=204)
async def delete_audit(audit_id: str) -> Response:
    if audit_id not in _AUDITS:
        raise HTTPException(status_code=404, detail="AUDIT_NOT_FOUND")
    del _AUDITS[audit_id]
    return Response(status_code=204)


@router.post("/{audit_id}/remediate")
async def run_remediation_simulation(
    audit_id: str,
    payload: dict[str, Any],
) -> dict[str, Any]:
    audit = _get_audit(audit_id)
    threshold_adjustments = {
        key: float(value)
        for key, value in payload.get("threshold_adjustments", {}).items()
    }
    metrics, accuracy_impact = compute_remediation_results(
        rows=audit.rows,
        protected_attributes=audit.protected_attributes,
        outcome_column=audit.outcome_column,
        positive_outcome_value=audit.positive_outcome_value,
        threshold_adjustments=threshold_adjustments,
        regulatory_context=audit.regulatory_context,
    )
    simulation = build_simulation(
        audit_id=audit_id,
        threshold_adjustments=threshold_adjustments,
        resulting_metrics=metrics,
        accuracy_impact=accuracy_impact,
    )
    audit.remediation_simulations.append(simulation)
    return {
        "simulation_id": simulation.id,
        "resulting_metrics": [metric.model_dump(mode="json") for metric in metrics],
        "accuracy_impact": accuracy_impact,
        "threshold_config_json": {
            "thresholds": threshold_adjustments,
            "generated_at": simulation.created_at.isoformat(),
            "audit_id": audit_id,
            "note": "Apply these thresholds post-hoc in your prediction pipeline before serving final decisions.",
        },
    }


async def _process_audit(audit_id: str) -> None:
    audit = _AUDITS[audit_id]
    try:
        await _update_progress(audit, AuditStatus.parsing, max(1, audit.counterfactual_count // 10))
        await _update_progress(audit, AuditStatus.generating, max(1, audit.counterfactual_count // 2))
        await _update_progress(audit, AuditStatus.analyzing, max(1, audit.counterfactual_count * 3 // 4))

        results = compute_audit_results(
            rows=audit.rows,
            protected_attributes=audit.protected_attributes,
            outcome_column=audit.outcome_column,
            positive_outcome_value=audit.positive_outcome_value,
            counterfactual_count=audit.counterfactual_count,
            intersectional_enabled=audit.intersectional_enabled,
            regulatory_context=audit.regulatory_context,
        )
        audit.results = results

        await _update_progress(audit, AuditStatus.reporting, audit.counterfactual_count)
        audit.results.report_card = await render_report_card(
            results=audit.results,
            dataset_name=audit.name,
            regulatory_context=audit.regulatory_context,
        )
        audit.status = AuditStatus.complete
        audit.updated_at = datetime.utcnow()
    except Exception as exc:
        audit.status = AuditStatus.error
        audit.error_message = str(exc)
        audit.updated_at = datetime.utcnow()


async def _update_progress(audit: AuditJob, status: AuditStatus, progress: int) -> None:
    audit.status = status
    audit.progress_counterfactuals = min(progress, audit.counterfactual_count)
    audit.updated_at = datetime.utcnow()
    await asyncio.sleep(0.8)


def _validate_start_request(payload: StartAuditRequest) -> None:
    if payload.source_type.value != "csv":
        raise HTTPException(status_code=422, detail="Only CSV demo mode is implemented in this iteration.")
    if len(payload.protected_attributes) < 1:
        raise HTTPException(status_code=422, detail="SCHEMA_INVALID")
    if not payload.rows:
        raise HTTPException(status_code=422, detail="CSV_PARSE_FAILED")
    if len(payload.rows) < 30:
        raise HTTPException(status_code=422, detail="INSUFFICIENT_DATA")

    unique_outcomes = {
        (row.get(payload.outcome_column, "") or "").strip()
        for row in payload.rows
        if (row.get(payload.outcome_column, "") or "").strip()
    }
    if len(unique_outcomes) != 2:
        raise HTTPException(status_code=422, detail="OUTCOME_NOT_BINARY")


def _get_audit(audit_id: str) -> AuditJob:
    audit = _AUDITS.get(audit_id)
    if audit is None:
        raise HTTPException(status_code=404, detail="AUDIT_NOT_FOUND")
    return audit


def _current_step(status: AuditStatus) -> str:
    return {
        AuditStatus.queued: "Queued",
        AuditStatus.parsing: "Schema parsed",
        AuditStatus.generating: "Generating counterfactuals",
        AuditStatus.analyzing: "Running bias analysis",
        AuditStatus.reporting: "Generating report card",
        AuditStatus.complete: "Complete",
        AuditStatus.error: "Error",
    }[status]
