"""Authentication helpers for protected backend routes."""

from fastapi import Header, HTTPException

from app.supabase_client import get_supabase


async def get_current_user_id(authorization: str | None = Header(default=None)) -> str:
    """Resolve current user id from Supabase JWT bearer token."""
    if not authorization:
        raise HTTPException(status_code=401, detail="Missing Authorization header")

    scheme, _, token = authorization.partition(" ")
    if scheme.lower() != "bearer" or not token:
        raise HTTPException(status_code=401, detail="Invalid Authorization header")

    try:
        user_response = get_supabase().auth.get_user(token)
        user = getattr(user_response, "user", None)
    except Exception as exc:
        raise HTTPException(status_code=401, detail="Invalid or expired token") from exc

    if not user:
        raise HTTPException(status_code=401, detail="Invalid or expired token")

    return user.id
