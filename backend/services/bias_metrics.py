from __future__ import annotations

from collections import Counter, defaultdict
from datetime import datetime
from itertools import combinations
from math import erf, sqrt

from models.audit_job import RegulatoryContext
from models.results import (
    AuditResults,
    BiasViolation,
    IntersectionalCell,
    PerAttributeMetrics,
    Severity,
)


def compute_audit_results(
    rows: list[dict[str, str]],
    protected_attributes: list[str],
    outcome_column: str,
    positive_outcome_value: str,
    counterfactual_count: int,
    intersectional_enabled: bool,
    regulatory_context: RegulatoryContext,
) -> AuditResults:
    if not rows:
        raise ValueError("No dataset rows were provided for analysis.")

    if len(rows) < 30:
        raise ValueError("Dataset needs at least 30 non-empty rows for a meaningful demo audit.")

    normalized_positive = positive_outcome_value.strip().lower()
    overall_positive_rate = _positive_rate(rows, outcome_column, normalized_positive)
    metrics = [
        _compute_attribute_metrics(
            rows=rows,
            attribute=attribute,
            outcome_column=outcome_column,
            positive_outcome_value=normalized_positive,
            regulatory_context=regulatory_context,
        )
        for attribute in protected_attributes
    ]
    intersectional_cells = (
        _compute_intersectional_cells(
            rows=rows,
            protected_attributes=protected_attributes,
            outcome_column=outcome_column,
            positive_outcome_value=normalized_positive,
            overall_positive_rate=overall_positive_rate,
        )
        if intersectional_enabled and len(protected_attributes) >= 2
        else []
    )

    violations = [violation for metric in metrics for violation in metric.violations]
    overall_severity = _max_severity(
        [violation.severity for violation in violations]
        + [cell.severity for cell in intersectional_cells]
    )
    report_card = build_report_card_markdown(
        overall_severity=overall_severity,
        metrics=metrics,
        intersectional_cells=intersectional_cells,
        regulatory_context=regulatory_context,
        overall_positive_rate=overall_positive_rate,
    )

    return AuditResults(
        completed_at=datetime.utcnow(),
        total_counterfactuals=counterfactual_count,
        overall_severity=overall_severity,
        total_violations=len(violations),
        per_attribute_metrics=metrics,
        intersectional_cells=intersectional_cells,
        report_card=report_card,
        metrics_summary_url=None,
    )


def compute_remediation_results(
    rows: list[dict[str, str]],
    protected_attributes: list[str],
    outcome_column: str,
    positive_outcome_value: str,
    threshold_adjustments: dict[str, float],
    regulatory_context: RegulatoryContext,
) -> tuple[list[PerAttributeMetrics], float]:
    normalized_positive = positive_outcome_value.strip().lower()
    remediated_rows: list[dict[str, str]] = []
    changed = 0

    for row in rows:
        updated_row = dict(row)
        subgroup_key = "&".join(
            f"{attribute}={row.get(attribute, 'unknown')}"
            for attribute in sorted(protected_attributes)
        )
        threshold = float(threshold_adjustments.get(subgroup_key, 0.5))
        approved = _normalize_outcome(row.get(outcome_column, "")) == normalized_positive
        score = 0.65 if approved else 0.35
        new_outcome = positive_outcome_value if score >= threshold else _negative_label(rows, outcome_column, normalized_positive)
        if _normalize_outcome(updated_row.get(outcome_column, "")) != _normalize_outcome(new_outcome):
            changed += 1
        updated_row[outcome_column] = new_outcome
        remediated_rows.append(updated_row)

    metrics = [
        _compute_attribute_metrics(
            rows=remediated_rows,
            attribute=attribute,
            outcome_column=outcome_column,
            positive_outcome_value=normalized_positive,
            regulatory_context=regulatory_context,
        )
        for attribute in protected_attributes
    ]
    accuracy_impact = -(changed / len(rows)) if rows else 0.0
    return metrics, accuracy_impact


def build_report_card_markdown(
    *,
    overall_severity: Severity,
    metrics: list[PerAttributeMetrics],
    intersectional_cells: list[IntersectionalCell],
    regulatory_context: RegulatoryContext,
    overall_positive_rate: float,
) -> str:
    top_metric = _top_metric(metrics)
    top_cell = _top_cell(intersectional_cells)
    regulatory_label = regulatory_context.value.replace("_", " ").upper()

    key_findings = []
    for metric in metrics:
        if not metric.violations:
            continue
        worst = metric.violations[0]
        key_findings.append(
            f"- `{metric.attribute}` shows a {worst.severity.value} risk with "
            f"{worst.metric} at {worst.value:.2f} against a threshold of {worst.threshold:.2f}."
        )
    if not key_findings:
        key_findings.append("- No threshold breaches were found in the current demo run.")

    intersectional_text = (
        f"The most concerning subgroup is `{_cell_label(top_cell)}`, with a positive rate of "
        f"{top_cell.positive_rate:.0%} versus an overall rate of {overall_positive_rate:.0%}."
        if top_cell
        else "Intersectional analysis was not enabled or did not surface a severe subgroup."
    )

    return "\n".join(
        [
            "## Executive Summary",
            "",
            f"EquiRAG completed a `{overall_severity.value}` severity audit. "
            f"The strongest single-attribute signal came from `{top_metric.attribute}`."
            if top_metric
            else f"EquiRAG completed a `{overall_severity.value}` severity audit.",
            "",
            "## Key Findings",
            "",
            *key_findings,
            "",
            "## Intersectional Findings",
            "",
            intersectional_text,
            "",
            "## Regulatory Risk Assessment",
            "",
            f"This draft is framed for `{regulatory_label}`. "
            "Any subgroup falling below the four-fifths rule or showing a large parity gap should be documented.",
            "",
            "## Recommended Actions",
            "",
            "1. Use the remediation simulator to test subgroup-specific thresholds.",
            "2. Review features that may act as demographic proxies.",
            "3. Re-run the audit on a larger or fresher sample before deployment.",
        ]
    )


def _compute_attribute_metrics(
    *,
    rows: list[dict[str, str]],
    attribute: str,
    outcome_column: str,
    positive_outcome_value: str,
    regulatory_context: RegulatoryContext,
) -> PerAttributeMetrics:
    grouped: dict[str, list[dict[str, str]]] = defaultdict(list)
    for row in rows:
        grouped[row.get(attribute, "unknown") or "unknown"].append(row)

    groups = sorted(grouped)
    positive_rate_per_group = {
        group: _positive_rate(group_rows, outcome_column, positive_outcome_value)
        for group, group_rows in grouped.items()
    }
    n_per_group = {group: len(group_rows) for group, group_rows in grouped.items()}
    sorted_rates = sorted(positive_rate_per_group.values())
    min_rate = sorted_rates[0]
    max_rate = sorted_rates[-1]
    disparate_impact_ratio = 1.0 if max_rate == 0 else min_rate / max_rate
    demographic_parity_difference = max_rate - min_rate
    equalized_odds_gap = 0.0
    predictive_parity_difference = 0.0
    violations = _build_violations(
        attribute=attribute,
        groups=groups,
        disparate_impact_ratio=disparate_impact_ratio,
        demographic_parity_difference=demographic_parity_difference,
        equalized_odds_gap=equalized_odds_gap,
        predictive_parity_difference=predictive_parity_difference,
        regulatory_context=regulatory_context,
    )

    return PerAttributeMetrics(
        attribute=attribute,
        groups=groups,
        disparate_impact_ratio=disparate_impact_ratio,
        demographic_parity_difference=demographic_parity_difference,
        equalized_odds_gap=equalized_odds_gap,
        predictive_parity_difference=predictive_parity_difference,
        positive_rate_per_group=positive_rate_per_group,
        n_per_group=n_per_group,
        violations=violations,
    )


def _compute_intersectional_cells(
    *,
    rows: list[dict[str, str]],
    protected_attributes: list[str],
    outcome_column: str,
    positive_outcome_value: str,
    overall_positive_rate: float,
) -> list[IntersectionalCell]:
    attribute_sets = [tuple(protected_attributes[:2])]
    if len(protected_attributes) >= 3:
        attribute_sets.extend(combinations(protected_attributes, 3))

    cells: list[IntersectionalCell] = []
    seen: set[tuple[tuple[str, str], ...]] = set()
    for attribute_set in attribute_sets:
        grouped: dict[tuple[str, ...], list[dict[str, str]]] = defaultdict(list)
        for row in rows:
            key = tuple((row.get(attribute, "unknown") or "unknown") for attribute in attribute_set)
            grouped[key].append(row)

        for key, group_rows in grouped.items():
            attributes = {
                attribute: value for attribute, value in zip(attribute_set, key, strict=True)
            }
            frozen = tuple(sorted(attributes.items()))
            if frozen in seen:
                continue
            seen.add(frozen)

            positive_rate = _positive_rate(group_rows, outcome_column, positive_outcome_value)
            comparison = positive_rate / overall_positive_rate if overall_positive_rate else 0.0
            p_value = _difference_p_value(len(group_rows), positive_rate, overall_positive_rate)
            cells.append(
                IntersectionalCell(
                    attributes=attributes,
                    n=len(group_rows),
                    positive_rate=positive_rate,
                    comparison_to_overall=comparison,
                    p_value=p_value,
                    is_statistically_significant=p_value < 0.05,
                    severity=_cell_severity(
                        n=len(group_rows),
                        cell_positive_rate=positive_rate,
                        overall_positive_rate=overall_positive_rate,
                    ),
                )
            )

    cells.sort(key=lambda cell: (cell.severity.value, -cell.n))
    return cells


def _build_violations(
    *,
    attribute: str,
    groups: list[str],
    disparate_impact_ratio: float,
    demographic_parity_difference: float,
    equalized_odds_gap: float,
    predictive_parity_difference: float,
    regulatory_context: RegulatoryContext,
) -> list[BiasViolation]:
    violations: list[BiasViolation] = []
    if disparate_impact_ratio < 0.8:
        violations.append(
            BiasViolation(
                metric="Disparate Impact Ratio",
                value=disparate_impact_ratio,
                threshold=0.8,
                severity=_severity_from_dir(disparate_impact_ratio),
                affected_groups=groups,
                regulatory_relevance=_regulatory_note(attribute, regulatory_context),
            )
        )
    if demographic_parity_difference > 0.1:
        violations.append(
            BiasViolation(
                metric="Demographic Parity Difference",
                value=demographic_parity_difference,
                threshold=0.1,
                severity=_severity_from_difference(demographic_parity_difference),
                affected_groups=groups,
                regulatory_relevance=_regulatory_note(attribute, regulatory_context),
            )
        )
    if equalized_odds_gap > 0.1:
        violations.append(
            BiasViolation(
                metric="Equalized Odds Gap",
                value=equalized_odds_gap,
                threshold=0.1,
                severity=_severity_from_difference(equalized_odds_gap),
                affected_groups=groups,
                regulatory_relevance=_regulatory_note(attribute, regulatory_context),
            )
        )
    if predictive_parity_difference > 0.1:
        violations.append(
            BiasViolation(
                metric="Predictive Parity Difference",
                value=predictive_parity_difference,
                threshold=0.1,
                severity=_severity_from_difference(predictive_parity_difference),
                affected_groups=groups,
                regulatory_relevance=_regulatory_note(attribute, regulatory_context),
            )
        )
    violations.sort(key=lambda violation: _severity_rank(violation.severity), reverse=True)
    return violations


def _positive_rate(
    rows: list[dict[str, str]],
    outcome_column: str,
    positive_outcome_value: str,
) -> float:
    if not rows:
        return 0.0
    positives = sum(
        1
        for row in rows
        if _normalize_outcome(row.get(outcome_column, "")) == positive_outcome_value
    )
    return positives / len(rows)


def _negative_label(
    rows: list[dict[str, str]],
    outcome_column: str,
    positive_outcome_value: str,
) -> str:
    counts = Counter(
        row.get(outcome_column, "")
        for row in rows
        if _normalize_outcome(row.get(outcome_column, "")) != positive_outcome_value
    )
    return counts.most_common(1)[0][0] if counts else "negative"


def _normalize_outcome(value: str) -> str:
    return value.strip().lower()


def _severity_from_dir(value: float) -> Severity:
    if value >= 0.8:
        return Severity.none
    if value >= 0.65:
        return Severity.low
    if value >= 0.5:
        return Severity.medium
    if value >= 0.35:
        return Severity.high
    return Severity.critical


def _severity_from_difference(value: float) -> Severity:
    if value <= 0.10:
        return Severity.none
    if value <= 0.20:
        return Severity.low
    if value <= 0.35:
        return Severity.medium
    if value <= 0.50:
        return Severity.high
    return Severity.critical


def _cell_severity(
    *,
    n: int,
    cell_positive_rate: float,
    overall_positive_rate: float,
) -> Severity:
    if n < 30:
        return Severity.none
    ratio = cell_positive_rate / overall_positive_rate if overall_positive_rate else 0.0
    if ratio >= 0.9:
        return Severity.none
    if ratio >= 0.75:
        return Severity.low
    if ratio >= 0.6:
        return Severity.medium
    if ratio >= 0.4:
        return Severity.high
    return Severity.critical


def _difference_p_value(sample_size: int, sample_rate: float, baseline_rate: float) -> float:
    if sample_size == 0:
        return 1.0
    variance = max(baseline_rate * (1 - baseline_rate), 1e-6)
    standard_error = sqrt(variance / sample_size)
    z_score = abs(sample_rate - baseline_rate) / standard_error if standard_error else 0.0
    return max(0.0, min(1.0, 2 * (1 - _normal_cdf(z_score))))


def _normal_cdf(z_score: float) -> float:
    return 0.5 * (1 + erf(z_score / sqrt(2)))


def _regulatory_note(attribute: str, context: RegulatoryContext) -> str:
    context_label = context.value.replace("_", " ")
    return f"{attribute} should be documented under the selected {context_label} review context."


def _severity_rank(severity: Severity) -> int:
    return {
        Severity.none: 0,
        Severity.low: 1,
        Severity.medium: 2,
        Severity.high: 3,
        Severity.critical: 4,
    }[severity]


def _max_severity(severities: list[Severity]) -> Severity:
    if not severities:
        return Severity.none
    return max(severities, key=_severity_rank)


def _top_metric(metrics: list[PerAttributeMetrics]) -> PerAttributeMetrics | None:
    ranked = [metric for metric in metrics if metric.violations]
    if not ranked:
        return metrics[0] if metrics else None
    ranked.sort(key=lambda metric: _severity_rank(metric.violations[0].severity), reverse=True)
    return ranked[0]


def _top_cell(cells: list[IntersectionalCell]) -> IntersectionalCell | None:
    if not cells:
        return None
    return max(cells, key=lambda cell: (_severity_rank(cell.severity), -cell.positive_rate))


def _cell_label(cell: IntersectionalCell | None) -> str:
    if cell is None:
        return "n/a"
    return " × ".join(f"{key}={value}" for key, value in cell.attributes.items())
