"""Health check endpoint."""

from fastapi import APIRouter
from datetime import datetime, timezone

router = APIRouter()


@router.get("/health")
async def health_check():
    """Returns the API health status and current timestamp."""
    return {
        "status": "ok",
        "service": "BlogNet AI API",
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }
