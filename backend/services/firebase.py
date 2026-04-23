from __future__ import annotations

import os
from dataclasses import dataclass


@dataclass(frozen=True)
class Settings:
    project_id: str = os.getenv("PROJECT_ID", "equirag-audit")
    environment: str = os.getenv("ENVIRONMENT", "development")
    allowed_origins: list[str] = None  # type: ignore[assignment]
    gemini_model: str = os.getenv("GEMINI_MODEL", "gemini-3.1-flash")
    default_counterfactual_count: int = int(
        os.getenv("DEFAULT_COUNTERFACTUAL_COUNT", "500")
    )

    def __post_init__(self) -> None:
        object.__setattr__(
            self,
            "allowed_origins",
            [
                origin.strip()
                for origin in os.getenv(
                    "ALLOWED_ORIGINS",
                    "http://localhost:3000,https://equirag.web.app",
                ).split(",")
                if origin.strip()
            ],
        )


settings = Settings()
