"""Celery helpers for backend task dispatching."""

import os
from celery import Celery

_celery: Celery | None = None


def get_celery() -> Celery:
    """Get or create backend Celery client."""
    global _celery
    if _celery is None:
        redis_url = os.getenv("REDIS_URL", "redis://redis:6379/0")
        _celery = Celery("blognet-backend", broker=redis_url, backend=redis_url)
    return _celery
