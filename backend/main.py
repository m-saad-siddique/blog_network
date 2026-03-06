"""
BlogNet AI — FastAPI Backend
Thin API layer for AI job triggers, webhooks, and site resolution.
"""

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from dotenv import load_dotenv
import os

load_dotenv()

from app.routers import health, sites, posts, content, publishing

app = FastAPI(
    title="BlogNet AI API",
    description="Backend API for BlogNet AI autonomous blog network platform",
    version="1.0.0",
    docs_url="/api/docs",
    redoc_url="/api/redoc",
    openapi_url="/api/openapi.json",
)

# CORS
origins = os.getenv("BACKEND_CORS_ORIGINS", "http://localhost:3000").split(",")
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Mount routers
app.include_router(health.router, prefix="/api/v1", tags=["Health"])
app.include_router(sites.router, prefix="/api/v1", tags=["Sites"])
app.include_router(posts.router, prefix="/api/v1", tags=["Posts"])
app.include_router(content.router, prefix="/api/v1", tags=["Content AI"])
app.include_router(publishing.router, prefix="/api/v1", tags=["Publishing"])


@app.get("/")
async def root():
    return {"service": "BlogNet AI API", "version": "1.0.0"}
