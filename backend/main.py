from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from routers.audit import router as audit_router
from routers.health import router as health_router
from services.firebase import settings

app = FastAPI(
    title="EquiRAG API",
    version="1.0.0",
    description="Bias audit orchestration service for EquiRAG.",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(health_router)
app.include_router(audit_router)
