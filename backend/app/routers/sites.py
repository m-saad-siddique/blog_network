"""Sites API endpoints — CRUD for blog sites."""

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from typing import Optional
import os
import re
import uuid

from app.auth import get_current_user_id
from app.supabase_client import get_supabase

router = APIRouter()


class SiteCreate(BaseModel):
    name: str
    niche: str
    domain: Optional[str] = None
    description: Optional[str] = None
    template_id: Optional[str] = None


class SiteUpdate(BaseModel):
    name: Optional[str] = None
    niche: Optional[str] = None
    description: Optional[str] = None
    template_id: Optional[str] = None
    status: Optional[str] = None
    logo_url: Optional[str] = None
    favicon_url: Optional[str] = None
    adsense_pub_id: Optional[str] = None


@router.get("/sites")
async def list_sites(user_id: str = Depends(get_current_user_id)):
    """List all sites for the current user."""
    sb = get_supabase()
    result = (
        sb.table("sites")
        .select("*, templates(slug, name)")
        .eq("user_id", user_id)
        .order("created_at", desc=True)
        .execute()
    )
    return {"sites": result.data, "total": len(result.data)}


@router.post("/sites")
async def create_site(site: SiteCreate, user_id: str = Depends(get_current_user_id)):
    """Create a new blog site."""
    sb = get_supabase()

    domain = site.domain
    if not domain:
        slug = re.sub(r"[^a-z0-9]+", "-", site.name.lower()).strip("-")
        if not slug:
            slug = "site"
        unique_suffix = uuid.uuid4().hex[:6]
        root_domain = os.getenv("NEXT_PUBLIC_ROOT_DOMAIN", "localhost")
        domain = f"{slug}-{unique_suffix}.{root_domain}"

    data = {
        "user_id": user_id,
        "domain": domain,
        "name": site.name,
        "niche": site.niche,
        "description": site.description,
    }

    if site.template_id:
        data["template_id"] = site.template_id

    result = sb.table("sites").insert(data).execute()

    if not result.data:
        raise HTTPException(status_code=400, detail="Failed to create site")

    return result.data[0]


@router.get("/sites/{site_id}")
async def get_site(site_id: str, user_id: str = Depends(get_current_user_id)):
    """Get a specific site by ID."""
    sb = get_supabase()
    result = (
        sb.table("sites")
        .select("*, templates(slug, name, default_config)")
        .eq("id", site_id)
        .eq("user_id", user_id)
        .single()
        .execute()
    )

    if not result.data:
        raise HTTPException(status_code=404, detail="Site not found")

    return result.data


@router.patch("/sites/{site_id}")
async def update_site(site_id: str, site: SiteUpdate, user_id: str = Depends(get_current_user_id)):
    """Update a site."""
    sb = get_supabase()
    update_data = {k: v for k, v in site.model_dump().items() if v is not None}

    if not update_data:
        raise HTTPException(status_code=400, detail="No fields to update")

    result = (
        sb.table("sites")
        .update(update_data)
        .eq("id", site_id)
        .eq("user_id", user_id)
        .execute()
    )

    if not result.data:
        raise HTTPException(status_code=404, detail="Site not found")

    return result.data[0]


@router.delete("/sites/{site_id}")
async def delete_site(site_id: str, user_id: str = Depends(get_current_user_id)):
    """Delete a site (soft delete — sets status to 'deleted')."""
    sb = get_supabase()
    result = (
        sb.table("sites")
        .update({"status": "deleted"})
        .eq("id", site_id)
        .eq("user_id", user_id)
        .execute()
    )
    if not result.data:
        raise HTTPException(status_code=404, detail="Site not found")

    return {"message": "Site deleted", "id": site_id}


@router.get("/sites/by-domain/{domain}")
async def get_site_by_domain(domain: str):
    """Resolve a domain to its site config. Used by Next.js for multi-domain routing."""
    sb = get_supabase()
    result = (
        sb.table("sites")
        .select("*, templates(slug, name, default_config), site_customizations(*)")
        .eq("domain", domain)
        .eq("status", "active")
        .single()
        .execute()
    )

    if not result.data:
        raise HTTPException(status_code=404, detail="Site not found for domain")

    return result.data
