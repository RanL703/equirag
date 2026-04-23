from __future__ import annotations

from datetime import datetime
from enum import Enum

from pydantic import BaseModel, Field


class Severity(str, Enum):
    none = "none"
    low = "low"
    medium = "medium"
    high = "high"
    critical = "critical"


class BiasViolation(BaseModel):
    metric: str
    value: float
    threshold: float
    severity: Severity
    affected_groups: list[str] = Field(default_factory=list)
    regulatory_relevance: str


class PerAttributeMetrics(BaseModel):
    attribute: str
    groups: list[str]
    disparate_impact_ratio: float
    demographic_parity_difference: float
    equalized_odds_gap: float
    predictive_parity_difference: float
    positive_rate_per_group: dict[str, float]
    n_per_group: dict[str, int]
    violations: list[BiasViolation] = Field(default_factory=list)


class IntersectionalCell(BaseModel):
    attributes: dict[str, str]
    n: int
    positive_rate: float
    comparison_to_overall: float
    p_value: float
    is_statistically_significant: bool
    severity: Severity


class AuditResults(BaseModel):
    completed_at: datetime
    total_counterfactuals: int
    overall_severity: Severity
    total_violations: int
    per_attribute_metrics: list[PerAttributeMetrics] = Field(default_factory=list)
    intersectional_cells: list[IntersectionalCell] = Field(default_factory=list)
    report_card: str
    metrics_summary_url: str | None = None


class RemediationSimulation(BaseModel):
    id: str
    audit_id: str
    created_at: datetime
    threshold_adjustments: dict[str, float]
    resulting_metrics: list[PerAttributeMetrics]
    accuracy_impact: float
