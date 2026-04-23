from __future__ import annotations

from models.results import AuditResults


async def render_report_card(results: AuditResults) -> str:
    return results.report_card
