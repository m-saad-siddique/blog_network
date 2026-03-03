"""
BlogNet AI — Celery Application
Configures Celery with Redis as broker and result backend.
"""

import os
from celery import Celery
from celery.schedules import crontab
from dotenv import load_dotenv

load_dotenv()

REDIS_URL = os.getenv("REDIS_URL", "redis://redis:6379/0")

app = Celery(
    "blognet",
    broker=REDIS_URL,
    backend=REDIS_URL,
    include=[
        "agents.keyword_agent",
        "agents.content_agent",
    ],
)

# Celery config
app.conf.update(
    task_serializer="json",
    accept_content=["json"],
    result_serializer="json",
    timezone="UTC",
    enable_utc=True,
    task_track_started=True,
    task_acks_late=True,
    worker_prefetch_multiplier=1,
    result_expires=3600,
)

# Beat schedule — automated tasks
app.conf.beat_schedule = {
    # Keyword research — every Monday at 2 AM UTC
    "keyword-research-weekly": {
        "task": "agents.keyword_agent.research_keywords",
        "schedule": crontab(hour=2, minute=0, day_of_week=1),
        "args": [],
    },
    # Content generation — daily at 4 AM UTC
    "content-generation-daily": {
        "task": "agents.content_agent.generate_article",
        "schedule": crontab(hour=4, minute=0),
        "args": [],
    },
}
