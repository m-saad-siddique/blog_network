"""Posts API endpoints — CRUD for blog posts. Posts belong to sites."""

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
from typing import Optional
from app.supabase_client import get_supabase

router = APIRouter()


class PostCreate(BaseModel):
    site_id: str
    title: str
    slug: Optional[str] = None
    content: Optional[str] = None
    excerpt: Optional[str] = None
    meta_title: Optional[str] = None
    meta_desc: Optional[str] = None
    featured_image: Optional[str] = None
    keywords: Optional[list[str]] = []
    category_id: Optional[str] = None
    status: Optional[str] = "draft"
    author_name: Optional[str] = "AI Writer"


class PostUpdate(BaseModel):
    title: Optional[str] = None
    slug: Optional[str] = None
    content: Optional[str] = None
    excerpt: Optional[str] = None
    meta_title: Optional[str] = None
    meta_desc: Optional[str] = None
    featured_image: Optional[str] = None
    keywords: Optional[list[str]] = None
    category_id: Optional[str] = None
    status: Optional[str] = None
    ai_score: Optional[float] = None


def _generate_slug(title: str) -> str:
    """Generate a URL-safe slug from a title."""
    slug = title.lower().strip()
    slug = "".join(c if c.isalnum() or c == " " else "" for c in slug)
    slug = "-".join(slug.split())
    return slug[:80]


@router.get("/posts")
async def list_posts(
    site_id: Optional[str] = None,
    status: Optional[str] = None,
    limit: int = 20,
    offset: int = 0,
):
    """List posts, filtered by site and/or status."""
    sb = get_supabase()
    query = sb.table("posts").select("*, categories(name, slug)", count="exact")

    if site_id:
        query = query.eq("site_id", site_id)
    if status:
        query = query.eq("status", status)

    result = (
        query
        .order("created_at", desc=True)
        .range(offset, offset + limit - 1)
        .execute()
    )

    return {"posts": result.data, "total": result.count or len(result.data)}


@router.post("/posts")
async def create_post(post: PostCreate):
    """Create a new post for a site."""
    sb = get_supabase()

    data = post.model_dump()

    # Auto-generate slug if not provided
    if not data.get("slug"):
        data["slug"] = _generate_slug(data["title"])

    # Calculate word count and reading time
    if data.get("content"):
        words = len(data["content"].split())
        data["word_count"] = words
        data["reading_time"] = max(1, round(words / 200))

    result = sb.table("posts").insert(data).execute()

    if not result.data:
        raise HTTPException(status_code=400, detail="Failed to create post")

    return result.data[0]


@router.get("/posts/{post_id}")
async def get_post(post_id: str):
    """Get a single post by ID."""
    sb = get_supabase()
    result = (
        sb.table("posts")
        .select("*, categories(name, slug), sites(domain, name)")
        .eq("id", post_id)
        .single()
        .execute()
    )

    if not result.data:
        raise HTTPException(status_code=404, detail="Post not found")

    return result.data


@router.patch("/posts/{post_id}")
async def update_post(post_id: str, post: PostUpdate):
    """Update a post."""
    sb = get_supabase()
    update_data = {k: v for k, v in post.model_dump().items() if v is not None}

    if not update_data:
        raise HTTPException(status_code=400, detail="No fields to update")

    # Recalculate word count if content changed
    if "content" in update_data:
        words = len(update_data["content"].split())
        update_data["word_count"] = words
        update_data["reading_time"] = max(1, round(words / 200))

    result = sb.table("posts").update(update_data).eq("id", post_id).execute()

    if not result.data:
        raise HTTPException(status_code=404, detail="Post not found")

    return result.data[0]


@router.delete("/posts/{post_id}")
async def delete_post(post_id: str):
    """Delete a post permanently."""
    sb = get_supabase()
    sb.table("posts").delete().eq("id", post_id).execute()
    return {"message": "Post deleted", "id": post_id}


@router.patch("/posts/{post_id}/publish")
async def publish_post(post_id: str):
    """Publish a post — sets status to 'published' and published_at timestamp."""
    sb = get_supabase()
    from datetime import datetime, timezone

    result = (
        sb.table("posts")
        .update({"status": "published", "published_at": datetime.now(timezone.utc).isoformat()})
        .eq("id", post_id)
        .execute()
    )

    if not result.data:
        raise HTTPException(status_code=404, detail="Post not found")

    return result.data[0]


@router.get("/posts/by-slug/{site_id}/{slug}")
async def get_post_by_slug(site_id: str, slug: str):
    """Get a published post by site and slug. Used for public blog rendering."""
    sb = get_supabase()
    result = (
        sb.table("posts")
        .select("*, categories(name, slug)")
        .eq("site_id", site_id)
        .eq("slug", slug)
        .eq("status", "published")
        .single()
        .execute()
    )

    if not result.data:
        raise HTTPException(status_code=404, detail="Post not found")

    return result.data
