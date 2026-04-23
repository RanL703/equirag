from __future__ import annotations

from typing import Any


async def generate_counterfactual_summary(
    protected_attributes: list[str],
    counterfactual_count: int,
) -> dict[str, Any]:
    return {
        "protected_attributes": protected_attributes,
        "counterfactual_count": counterfactual_count,
        "generator": "demo-pipeline",
    }
