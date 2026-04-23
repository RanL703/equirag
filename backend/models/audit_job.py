from __future__ import annotations

from datetime import datetime
from enum import Enum

from pydantic import BaseModel, Field

from models.results import AuditResults, RemediationSimulation


class SourceType(str, Enum):
    csv = "csv"
    api = "api"


class RegulatoryContext(str, Enum):
    none = "none"
    eu_ai_act = "eu_ai_act"
    eeoc = "eeoc"
    rbi_fair_lending = "rbi_fair_lending"
    custom = "custom"


class AuditStatus(str, Enum):
    queued = "queued"
    parsing = "parsing"
    generating = "generating"
    analyzing = "analyzing"
    reporting = "reporting"
    complete = "complete"
    error = "error"


class StartAuditRequest(BaseModel):
    name: str
    source_type: SourceType
    csv_storage_path: str | None = None
    protected_attributes: list[str]
    outcome_column: str
    positive_outcome_value: str
    feature_columns: list[str] = Field(default_factory=list)
    counterfactual_count: int = 500
    intersectional_enabled: bool = True
    regulatory_context: RegulatoryContext = RegulatoryContext.none
    rows: list[dict[str, str]] = Field(default_factory=list)


class StartAuditResponse(BaseModel):
    audit_id: str
    status: AuditStatus
    estimated_duration_seconds: int


class AuditStatusResponse(BaseModel):
    audit_id: str
    status: AuditStatus
    progress_counterfactuals: int
    total_counterfactuals: int
    current_step: str
    error_message: str | None = None


class AuditListItem(BaseModel):
    audit_id: str
    name: str
    created_at: datetime
    status: AuditStatus
    overall_severity: str | None = None
    dataset_rows: int


class AuditListResponse(BaseModel):
    audits: list[AuditListItem]
    total: int
    page: int


class AuditJob(BaseModel):
    id: str
    user_id: str
    created_at: datetime
    updated_at: datetime
    name: str
    source_type: SourceType
    csv_storage_path: str | None = None
    api_endpoint: str | None = None
    api_headers: dict[str, str] = Field(default_factory=dict)
    protected_attributes: list[str] = Field(default_factory=list)
    outcome_column: str
    positive_outcome_value: str
    feature_columns: list[str] = Field(default_factory=list)
    counterfactual_count: int
    intersectional_enabled: bool
    regulatory_context: RegulatoryContext
    status: AuditStatus
    progress_counterfactuals: int = 0
    error_message: str | None = None
    results: AuditResults | None = None
    remediation_simulations: list[RemediationSimulation] = Field(default_factory=list)
    rows: list[dict[str, str]] = Field(default_factory=list)
