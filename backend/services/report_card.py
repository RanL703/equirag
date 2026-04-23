from __future__ import annotations

import json
import os

from models.audit_job import RegulatoryContext
from models.results import AuditResults
from services.bias_metrics import build_report_card_markdown


async def render_report_card(
    *,
    results: AuditResults,
    dataset_name: str,
    regulatory_context: RegulatoryContext,
) -> str:
    gemini_api_key = os.getenv("GEMINI_API_KEY")
    if not gemini_api_key:
        return build_report_card_markdown(
            overall_severity=results.overall_severity,
            metrics=results.per_attribute_metrics,
            intersectional_cells=results.intersectional_cells,
            regulatory_context=regulatory_context,
            overall_positive_rate=_overall_rate_from_metrics(results),
        )

    try:
        import google.generativeai as genai

        genai.configure(api_key=gemini_api_key)
        model = genai.GenerativeModel("gemini-3.1-flash")
        prompt = _build_prompt(
            dataset_name=dataset_name,
            regulatory_context=regulatory_context,
            results=results,
        )
        response = model.generate_content(prompt)
        text = getattr(response, "text", "").strip()
        return text or results.report_card
    except Exception:
        return results.report_card


def _build_prompt(
    *,
    dataset_name: str,
    regulatory_context: RegulatoryContext,
    results: AuditResults,
) -> str:
    payload = {
        "dataset_name": dataset_name,
        "regulatory_context": regulatory_context.value,
        "results": results.model_dump(mode="json"),
    }
    return (
        "You are an AI fairness expert writing a report for a compliance officer. "
        "Use plain English and valid Markdown with these sections only: "
        "Executive Summary, Key Findings, Intersectional Findings, Regulatory Risk Assessment, Recommended Actions.\n\n"
        f"{json.dumps(payload, indent=2)}"
    )


def _overall_rate_from_metrics(results: AuditResults) -> float:
    if not results.per_attribute_metrics:
        return 0.0
    metric = results.per_attribute_metrics[0]
    total_n = sum(metric.n_per_group.values())
    if total_n == 0:
        return 0.0
    total_positive = sum(
        metric.positive_rate_per_group[group] * metric.n_per_group[group]
        for group in metric.groups
    )
    return total_positive / total_n
