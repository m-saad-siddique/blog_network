"""Content AI endpoints — triggers AI tasks and manages content calendar."""

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
from typing import Optional
from app.supabase_client import get_supabase

router = APIRouter()


class CalendarCreate(BaseModel):
    site_id: str
    keyword: str
    search_volume: Optional[int] = None
    competition: Optional[float] = None
    estimated_rpm: Optional[float] = None
    priority_score: Optional[float] = None
    scheduled_date: Optional[str] = None


@router.post("/content/generate")
async def trigger_content_generation(site_id: str):
    """Trigger AI article generation for a specific site."""
    # TODO: Queue Celery task
    # from workers.celery_app import app
    # app.send_task("agents.content_agent.generate_article", args=[site_id])
    return {
        "message": f"Content generation queued for site {site_id}",
        "status": "queued",
    }


@router.post("/content/research")
async def trigger_keyword_research(site_id: str):
    """Trigger keyword research for a specific site."""
    # TODO: Queue Celery task
    return {
        "message": f"Keyword research queued for site {site_id}",
        "status": "queued",
    }


@router.get("/content/calendar/{site_id}")
async def get_content_calendar(site_id: str, status: Optional[str] = None):
    """Get the content calendar for a site."""
    sb = get_supabase()
    query = sb.table("content_calendar").select("*, posts(title, slug, status)").eq("site_id", site_id)

    if status:
        query = query.eq("status", status)

    result = query.order("priority_score", desc=True).execute()
    return {"calendar": result.data, "total": len(result.data)}


@router.post("/content/calendar")
async def add_to_calendar(entry: CalendarCreate):
    """Add a keyword to the content calendar."""
    sb = get_supabase()
    result = sb.table("content_calendar").insert(entry.model_dump()).execute()

    if not result.data:
        raise HTTPException(status_code=400, detail="Failed to add calendar entry")

    return result.data[0]


@router.get("/templates")
async def list_templates():
    """List all available blog templates."""
    sb = get_supabase()
    result = sb.table("templates").select("*").order("created_at").execute()
    return {"templates": result.data, "total": len(result.data)}


@router.get("/templates/{template_id}")
async def get_template(template_id: str):
    """Get a specific template with its default config."""
    sb = get_supabase()
    result = sb.table("templates").select("*").eq("id", template_id).single().execute()

    if not result.data:
        raise HTTPException(status_code=404, detail="Template not found")

    return result.data
