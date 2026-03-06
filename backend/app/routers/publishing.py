"""Publishing system endpoints: sitemap, robots, redirects, audits, backup/restore."""

from datetime import datetime, timezone
from typing import Any
import re
from urllib.parse import urlparse

from fastapi import APIRouter, Depends, HTTPException, Response
from pydantic import BaseModel

from app.auth import get_current_user_id
from app.supabase_client import get_supabase

router = APIRouter()


class RedirectCreate(BaseModel):
    from_path: str
    to_path: str
    status_code: int = 301
    is_active: bool = True


class RedirectUpdate(BaseModel):
    from_path: str | None = None
    to_path: str | None = None
    status_code: int | None = None
    is_active: bool | None = None


class RestoreRequest(BaseModel):
    payload: dict[str, Any]
    replace_existing: bool = True


def _normalize_path(path: str) -> str:
    clean = (path or "").strip()
    if not clean:
        return "/"
    if not clean.startswith("/"):
        clean = "/" + clean
    if len(clean) > 1 and clean.endswith("/"):
        clean = clean[:-1]
    return clean


def _assert_site_owned(site_id: str, user_id: str) -> None:
    sb = get_supabase()
    owned = sb.table("sites").select("id").eq("id", site_id).eq("user_id", user_id).limit(1).execute()
    if not owned.data:
        raise HTTPException(status_code=403, detail="You do not have access to this site")


def _extract_links(content: str) -> list[str]:
    if not content:
        return []
    md_links = re.findall(r"\[[^\]]+\]\(([^)]+)\)", content)
    html_links = re.findall(r'href=["\']([^"\']+)["\']', content)
    links: list[str] = []
    for link in md_links + html_links:
        if link not in links:
            links.append(link.strip())
    return links


@router.get("/publishing/sites/{site_id}/redirects")
async def list_redirects(site_id: str, user_id: str = Depends(get_current_user_id)):
    _assert_site_owned(site_id, user_id)
    sb = get_supabase()
    result = sb.table("site_redirects").select("*").eq("site_id", site_id).order("created_at", desc=True).execute()
    return {"redirects": result.data, "total": len(result.data)}


@router.post("/publishing/sites/{site_id}/redirects")
async def create_redirect(site_id: str, payload: RedirectCreate, user_id: str = Depends(get_current_user_id)):
    _assert_site_owned(site_id, user_id)
    sb = get_supabase()
    data = {
        "site_id": site_id,
        "from_path": _normalize_path(payload.from_path),
        "to_path": _normalize_path(payload.to_path),
        "status_code": payload.status_code,
        "is_active": payload.is_active,
    }
    result = sb.table("site_redirects").insert(data).execute()
    if not result.data:
        raise HTTPException(status_code=400, detail="Failed to create redirect")
    return result.data[0]


@router.patch("/publishing/sites/{site_id}/redirects/{redirect_id}")
async def update_redirect(
    site_id: str,
    redirect_id: str,
    payload: RedirectUpdate,
    user_id: str = Depends(get_current_user_id),
):
    _assert_site_owned(site_id, user_id)
    update_data = {k: v for k, v in payload.model_dump().items() if v is not None}
    if "from_path" in update_data:
        update_data["from_path"] = _normalize_path(update_data["from_path"])
    if "to_path" in update_data:
        update_data["to_path"] = _normalize_path(update_data["to_path"])
    if not update_data:
        raise HTTPException(status_code=400, detail="No fields to update")

    sb = get_supabase()
    result = (
        sb.table("site_redirects")
        .update(update_data)
        .eq("id", redirect_id)
        .eq("site_id", site_id)
        .execute()
    )
    if not result.data:
        raise HTTPException(status_code=404, detail="Redirect not found")
    return result.data[0]


@router.delete("/publishing/sites/{site_id}/redirects/{redirect_id}")
async def delete_redirect(site_id: str, redirect_id: str, user_id: str = Depends(get_current_user_id)):
    _assert_site_owned(site_id, user_id)
    sb = get_supabase()
    result = sb.table("site_redirects").delete().eq("id", redirect_id).eq("site_id", site_id).execute()
    if not result.data:
        raise HTTPException(status_code=404, detail="Redirect not found")
    return {"message": "Redirect deleted", "id": redirect_id}


@router.get("/publishing/sites/{site_id}/robots.txt")
async def robots_txt(site_id: str, user_id: str = Depends(get_current_user_id)):
    _assert_site_owned(site_id, user_id)
    sb = get_supabase()
    site = sb.table("sites").select("domain, robots_index, robots_follow").eq("id", site_id).single().execute().data
    if not site:
        raise HTTPException(status_code=404, detail="Site not found")
    sitemap_url = f"https://{site['domain']}/sitemap.xml"
    if not site.get("robots_index", True):
        body = f"User-agent: *\nDisallow: /\nSitemap: {sitemap_url}\n"
    else:
        follow = "" if site.get("robots_follow", True) else "Disallow: /"
        body = f"User-agent: *\nAllow: /\n{follow}\nSitemap: {sitemap_url}\n"
    return Response(content=body, media_type="text/plain")


@router.get("/publishing/sites/{site_id}/sitemap.xml")
async def sitemap_xml(site_id: str, user_id: str = Depends(get_current_user_id)):
    _assert_site_owned(site_id, user_id)
    sb = get_supabase()
    site = sb.table("sites").select("id, domain").eq("id", site_id).single().execute().data
    if not site:
        raise HTTPException(status_code=404, detail="Site not found")

    posts = (
        sb.table("posts")
        .select("slug, updated_at, published_at")
        .eq("site_id", site_id)
        .eq("status", "published")
        .order("published_at", desc=True)
        .execute()
        .data
    )
    nav = sb.table("site_nav").select("url").eq("site_id", site_id).execute().data
    legal = sb.table("legal_pages").select("id").eq("site_id", site_id).execute().data

    urls: list[str] = [f"https://{site['domain']}/"]
    for item in nav or []:
        path = _normalize_path(item.get("url") or "/")
        urls.append(f"https://{site['domain']}{path}")
    if legal:
        urls.extend(
            [
                f"https://{site['domain']}/privacy",
                f"https://{site['domain']}/terms",
            ]
        )
    for post in posts or []:
        urls.append(f"https://{site['domain']}/{post['slug']}")

    unique_urls: list[str] = []
    for url in urls:
        if url not in unique_urls:
            unique_urls.append(url)

    lines = ['<?xml version="1.0" encoding="UTF-8"?>', '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">']
    now = datetime.now(timezone.utc).date().isoformat()
    for url in unique_urls:
        lines.append("  <url>")
        lines.append(f"    <loc>{url}</loc>")
        lines.append(f"    <lastmod>{now}</lastmod>")
        lines.append("  </url>")
    lines.append("</urlset>")
    return Response(content="\n".join(lines), media_type="application/xml")


@router.get("/publishing/sites/{site_id}/broken-links")
async def broken_links(site_id: str, user_id: str = Depends(get_current_user_id)):
    _assert_site_owned(site_id, user_id)
    sb = get_supabase()
    site = sb.table("sites").select("domain").eq("id", site_id).single().execute().data
    if not site:
        raise HTTPException(status_code=404, detail="Site not found")

    posts = sb.table("posts").select("id, title, slug, content, status").eq("site_id", site_id).execute().data or []
    redirects = sb.table("site_redirects").select("from_path").eq("site_id", site_id).eq("is_active", True).execute().data or []
    nav = sb.table("site_nav").select("url").eq("site_id", site_id).execute().data or []
    published_slugs = {p["slug"] for p in posts if p.get("status") == "published"}
    redirect_paths = {_normalize_path(r["from_path"]) for r in redirects}
    nav_paths = {_normalize_path(n["url"]) for n in nav if n.get("url")}
    valid_static = {"/", "/privacy", "/terms", "/about", "/contact"} | nav_paths

    issues: list[dict[str, Any]] = []

    for post in posts:
        links = _extract_links(post.get("content") or "")
        for link in links:
            if link.startswith(("mailto:", "tel:", "#", "javascript:")):
                continue

            internal_path = None
            if link.startswith("http://") or link.startswith("https://"):
                parsed = urlparse(link)
                if parsed.netloc != site["domain"]:
                    continue
                internal_path = _normalize_path(parsed.path or "/")
            elif link.startswith("/"):
                internal_path = _normalize_path(link)

            if internal_path is None:
                continue

            if internal_path in valid_static or internal_path in redirect_paths:
                continue

            slug_guess = internal_path[1:]
            if slug_guess in published_slugs:
                continue

            issues.append(
                {
                    "post_id": post["id"],
                    "post_title": post["title"],
                    "source_slug": post["slug"],
                    "broken_link": link,
                    "resolved_path": internal_path,
                }
            )

    return {"site_id": site_id, "broken_count": len(issues), "issues": issues}


@router.get("/publishing/posts/{post_id}/internal-link-suggestions")
async def internal_link_suggestions(post_id: str, user_id: str = Depends(get_current_user_id)):
    sb = get_supabase()
    post = sb.table("posts").select("id, site_id, title, content, keywords").eq("id", post_id).single().execute().data
    if not post:
        raise HTTPException(status_code=404, detail="Post not found")
    _assert_site_owned(post["site_id"], user_id)

    terms = set(re.findall(r"[a-zA-Z0-9]{4,}", (post.get("title") or "").lower()))
    terms.update({k.lower() for k in (post.get("keywords") or []) if isinstance(k, str)})
    candidates = (
        sb.table("posts")
        .select("id, title, slug, keywords")
        .eq("site_id", post["site_id"])
        .eq("status", "published")
        .neq("id", post_id)
        .limit(100)
        .execute()
        .data
        or []
    )

    scored: list[dict[str, Any]] = []
    for item in candidates:
        score = 0
        title_words = set(re.findall(r"[a-zA-Z0-9]{4,}", (item.get("title") or "").lower()))
        keyword_words = {k.lower() for k in (item.get("keywords") or []) if isinstance(k, str)}
        shared_title = terms.intersection(title_words)
        shared_keywords = terms.intersection(keyword_words)
        score += len(shared_title) * 2
        score += len(shared_keywords) * 3
        if score > 0:
            scored.append(
                {
                    "post_id": item["id"],
                    "title": item["title"],
                    "slug": item["slug"],
                    "url": f"/{item['slug']}",
                    "score": score,
                    "matched_terms": sorted(list(shared_title.union(shared_keywords)))[:8],
                }
            )
    scored.sort(key=lambda x: x["score"], reverse=True)
    return {"post_id": post_id, "suggestions": scored[:10]}


@router.get("/publishing/sites/{site_id}/export")
async def export_site(site_id: str, user_id: str = Depends(get_current_user_id)):
    _assert_site_owned(site_id, user_id)
    sb = get_supabase()
    payload = {
        "site": sb.table("sites").select("*").eq("id", site_id).single().execute().data,
        "site_nav": sb.table("site_nav").select("*").eq("site_id", site_id).order("order_index").execute().data,
        "authors": sb.table("authors").select("*").eq("site_id", site_id).execute().data,
        "categories": sb.table("categories").select("*").eq("site_id", site_id).order("order_index").execute().data,
        "posts": sb.table("posts").select("*").eq("site_id", site_id).order("created_at").execute().data,
        "legal_pages": sb.table("legal_pages").select("*").eq("site_id", site_id).execute().data,
        "site_customizations": sb.table("site_customizations").select("*").eq("site_id", site_id).execute().data,
        "redirects": sb.table("site_redirects").select("*").eq("site_id", site_id).execute().data,
        "affiliate_links": sb.table("affiliate_links").select("*").eq("site_id", site_id).execute().data,
        "sponsors": sb.table("sponsors").select("*").eq("site_id", site_id).execute().data,
        "exported_at": datetime.now(timezone.utc).isoformat(),
        "version": 1,
    }
    return payload


@router.post("/publishing/sites/{site_id}/restore")
async def restore_site(site_id: str, request: RestoreRequest, user_id: str = Depends(get_current_user_id)):
    _assert_site_owned(site_id, user_id)
    sb = get_supabase()
    payload = request.payload or {}

    if request.replace_existing:
        sb.table("site_nav").delete().eq("site_id", site_id).execute()
        sb.table("authors").delete().eq("site_id", site_id).execute()
        sb.table("categories").delete().eq("site_id", site_id).execute()
        sb.table("posts").delete().eq("site_id", site_id).execute()
        sb.table("legal_pages").delete().eq("site_id", site_id).execute()
        sb.table("site_customizations").delete().eq("site_id", site_id).execute()
        sb.table("site_redirects").delete().eq("site_id", site_id).execute()
        sb.table("affiliate_links").delete().eq("site_id", site_id).execute()
        sb.table("sponsors").delete().eq("site_id", site_id).execute()

    site_data = payload.get("site") or {}
    if site_data:
        safe_site = {k: v for k, v in site_data.items() if k not in {"id", "user_id", "created_at"}}
        sb.table("sites").update(safe_site).eq("id", site_id).execute()

    for table_name, rows in [
        ("site_nav", payload.get("site_nav") or []),
        ("authors", payload.get("authors") or []),
        ("categories", payload.get("categories") or []),
        ("posts", payload.get("posts") or []),
        ("site_customizations", payload.get("site_customizations") or []),
        ("site_redirects", payload.get("redirects") or []),
        ("affiliate_links", payload.get("affiliate_links") or []),
        ("sponsors", payload.get("sponsors") or []),
    ]:
        prepared = [{**row, "site_id": site_id} for row in rows]
        if prepared:
            sb.table(table_name).insert(prepared).execute()

    legal = payload.get("legal_pages") or []
    if legal:
        row = {**legal[0], "site_id": site_id}
        sb.table("legal_pages").upsert(row, on_conflict="site_id").execute()

    return {"status": "restored", "site_id": site_id, "replace_existing": request.replace_existing}
