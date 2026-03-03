"""
BlogNet AI — App Configuration
"""

from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    """Application settings loaded from environment variables."""

    # Supabase
    supabase_url: str = ""
    supabase_key: str = ""

    # Redis
    redis_url: str = "redis://redis:6379/0"

    # AI APIs
    claude_api_key: str = ""
    elevenlabs_api_key: str = ""
    serp_api_key: str = ""

    # Email
    resend_api_key: str = ""

    # CORS
    backend_cors_origins: str = "http://localhost:3000"

    class Config:
        env_file = ".env"
        case_sensitive = False


settings = Settings()
