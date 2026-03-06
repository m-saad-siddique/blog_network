"""Posts API endpoints — CRUD for blog posts. Posts belong to sites."""

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from typing import Optional

from app.auth import get_current_user_id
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
    keywords: list[str] = Field(default_factory=list)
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
    slug = "".join(c if c.isalnum() or c in {" ", "-"} else "" for c in slug)
    slug = "-".join(slug.split())
    slug = "-".join(part for part in slug.split("-") if part)
    return slug[:80] or "post"


def _unique_slug(site_id: str, base_slug: str, exclude_post_id: str | None = None) -> str:
    """Ensure slug uniqueness within a site by suffixing -2, -3, ..."""
    sb = get_supabase()
    candidate = base_slug
    suffix = 2
    while True:
        query = sb.table("posts").select("id").eq("site_id", site_id).eq("slug", candidate)
        if exclude_post_id:
            query = query.neq("id", exclude_post_id)
        existing = query.limit(1).execute()
        if not existing.data:
            return candidate
        candidate = f"{base_slug[:72]}-{suffix}"
        suffix += 1


def _get_user_site_ids(user_id: str) -> list[str]:
    """Return all site IDs owned by the current user."""
    sb = get_supabase()
    site_result = sb.table("sites").select("id").eq("user_id", user_id).execute()
    return [row["id"] for row in (site_result.data or [])]


def _assert_site_owned(site_id: str, user_id: str) -> None:
    """Ensure a site belongs to current user."""
    sb = get_supabase()
    owned_site = (
        sb.table("sites").select("id").eq("id", site_id).eq("user_id", user_id).limit(1).execute()
    )
    if not owned_site.data:
        raise HTTPException(status_code=403, detail="You do not have access to this site")


@router.get("/posts")
async def list_posts(
    user_id: str = Depends(get_current_user_id),
    site_id: Optional[str] = None,
    status: Optional[str] = None,
    limit: int = 20,
    offset: int = 0,
):
    """List posts, filtered by site and/or status."""
    sb = get_supabase()
    user_site_ids = _get_user_site_ids(user_id)
    if not user_site_ids:
        return {"posts": [], "total": 0}

    if site_id and site_id not in user_site_ids:
        raise HTTPException(status_code=403, detail="You do not have access to this site")

    query = sb.table("posts").select("*, categories(name, slug)", count="exact")
    query = query.in_("site_id", [site_id] if site_id else user_site_ids)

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
async def create_post(post: PostCreate, user_id: str = Depends(get_current_user_id)):
    """Create a new post for a site."""
    _assert_site_owned(post.site_id, user_id)
    sb = get_supabase()

    data = post.model_dump()

    # Auto-generate slug if not provided
    requested_slug = data.get("slug") or _generate_slug(data["title"])
    data["slug"] = _unique_slug(data["site_id"], _generate_slug(requested_slug))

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
async def get_post(post_id: str, user_id: str = Depends(get_current_user_id)):
    """Get a single post by ID."""
    user_site_ids = _get_user_site_ids(user_id)
    if not user_site_ids:
        raise HTTPException(status_code=404, detail="Post not found")

    sb = get_supabase()
    result = (
        sb.table("posts")
        .select("*, categories(name, slug), sites(domain, name)")
        .eq("id", post_id)
        .in_("site_id", user_site_ids)
        .single()
        .execute()
    )

    if not result.data:
        raise HTTPException(status_code=404, detail="Post not found")

    return result.data


@router.patch("/posts/{post_id}")
async def update_post(post_id: str, post: PostUpdate, user_id: str = Depends(get_current_user_id)):
    """Update a post."""
    user_site_ids = _get_user_site_ids(user_id)
    if not user_site_ids:
        raise HTTPException(status_code=404, detail="Post not found")

    sb = get_supabase()
    update_data = {k: v for k, v in post.model_dump().items() if v is not None}

    if not update_data:
        raise HTTPException(status_code=400, detail="No fields to update")

    # Recalculate word count if content changed
    if "content" in update_data:
        words = len(update_data["content"].split())
        update_data["word_count"] = words
        update_data["reading_time"] = max(1, round(words / 200))

    if "slug" in update_data:
        post_site = (
            sb.table("posts")
            .select("site_id")
            .eq("id", post_id)
            .in_("site_id", user_site_ids)
            .single()
            .execute()
        )
        if not post_site.data:
            raise HTTPException(status_code=404, detail="Post not found")
        update_data["slug"] = _unique_slug(
            post_site.data["site_id"],
            _generate_slug(update_data["slug"]),
            exclude_post_id=post_id,
        )

    result = (
        sb.table("posts")
        .update(update_data)
        .eq("id", post_id)
        .in_("site_id", user_site_ids)
        .execute()
    )

    if not result.data:
        raise HTTPException(status_code=404, detail="Post not found")

    return result.data[0]


@router.delete("/posts/{post_id}")
async def delete_post(post_id: str, user_id: str = Depends(get_current_user_id)):
    """Delete a post permanently."""
    user_site_ids = _get_user_site_ids(user_id)
    if not user_site_ids:
        raise HTTPException(status_code=404, detail="Post not found")

    sb = get_supabase()
    result = (
        sb.table("posts")
        .delete()
        .eq("id", post_id)
        .in_("site_id", user_site_ids)
        .execute()
    )
    if not result.data:
        raise HTTPException(status_code=404, detail="Post not found")

    return {"message": "Post deleted", "id": post_id}


@router.patch("/posts/{post_id}/publish")
async def publish_post(post_id: str, user_id: str = Depends(get_current_user_id)):
    """Publish a post — sets status to 'published' and published_at timestamp."""
    user_site_ids = _get_user_site_ids(user_id)
    if not user_site_ids:
        raise HTTPException(status_code=404, detail="Post not found")

    sb = get_supabase()
    from datetime import datetime, timezone

    result = (
        sb.table("posts")
        .update({"status": "published", "published_at": datetime.now(timezone.utc).isoformat()})
        .eq("id", post_id)
        .in_("site_id", user_site_ids)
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
