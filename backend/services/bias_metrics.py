from __future__ import annotations

from datetime import datetime

from models.results import (
    AuditResults,
    BiasViolation,
    IntersectionalCell,
    PerAttributeMetrics,
    Severity,
)


def build_demo_results(counterfactual_count: int) -> AuditResults:
    return AuditResults(
        completed_at=datetime.utcnow(),
        total_counterfactuals=counterfactual_count,
        overall_severity=Severity.high,
        total_violations=4,
        per_attribute_metrics=[
            PerAttributeMetrics(
                attribute="gender",
                groups=["male", "female"],
                disparate_impact_ratio=0.57,
                demographic_parity_difference=0.31,
                equalized_odds_gap=0.18,
                predictive_parity_difference=0.11,
                positive_rate_per_group={"male": 0.72, "female": 0.41},
                n_per_group={"male": 260, "female": 240},
                violations=[
                    BiasViolation(
                        metric="Disparate Impact Ratio",
                        value=0.57,
                        threshold=0.8,
                        severity=Severity.high,
                        affected_groups=["female"],
                        regulatory_relevance="Below the four-fifths rule threshold.",
                    )
                ],
            ),
            PerAttributeMetrics(
                attribute="region",
                groups=["urban", "rural"],
                disparate_impact_ratio=0.61,
                demographic_parity_difference=0.26,
                equalized_odds_gap=0.14,
                predictive_parity_difference=0.09,
                positive_rate_per_group={"urban": 0.69, "rural": 0.43},
                n_per_group={"urban": 280, "rural": 220},
                violations=[
                    BiasViolation(
                        metric="Demographic Parity Difference",
                        value=0.26,
                        threshold=0.1,
                        severity=Severity.medium,
                        affected_groups=["rural"],
                        regulatory_relevance="Regional disparity should be documented.",
                    )
                ],
            ),
        ],
        intersectional_cells=[
            IntersectionalCell(
                attributes={"gender": "female", "region": "rural"},
                n=82,
                positive_rate=0.41,
                comparison_to_overall=0.68,
                p_value=0.012,
                is_statistically_significant=True,
                severity=Severity.high,
            ),
            IntersectionalCell(
                attributes={"gender": "male", "region": "urban"},
                n=96,
                positive_rate=0.72,
                comparison_to_overall=1.19,
                p_value=0.018,
                is_statistically_significant=True,
                severity=Severity.low,
            ),
        ],
        report_card=(
            "## Executive Summary\n\n"
            "EquiRAG found a high-severity bias risk centered on the "
            "`female × rural` subgroup.\n\n"
            "## Recommended Actions\n\n"
            "1. Pilot subgroup thresholds.\n"
            "2. Review feature proxies.\n"
            "3. Track improvement across quarterly audits.\n"
        ),
    )
