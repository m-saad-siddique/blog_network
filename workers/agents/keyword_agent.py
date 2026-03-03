"""
Keyword Research Agent
Runs weekly. Finds low-competition, high-intent keywords for each site's niche.
"""

from celery_app import app
import logging

logger = logging.getLogger(__name__)


@app.task(name="agents.keyword_agent.research_keywords")
def research_keywords(site_id: str = None):
    """
    Research keywords for a specific site or all active sites.

    Pipeline:
    1. Query active sites from Supabase
    2. For each site, use SerpAPI to find keyword opportunities
    3. Score by: search volume, competition, estimated RPM
    4. Store prioritized keywords in content_calendar table
    """
    logger.info(f"🔍 Keyword research started for site_id={site_id or 'ALL'}")

    # TODO: Implement with SerpAPI + Claude Haiku
    # 1. Get site config from Supabase
    # 2. Generate seed keywords with Claude
    # 3. Check competition via SerpAPI
    # 4. Score and prioritize
    # 5. Insert into content_calendar

    logger.info("✅ Keyword research completed")
    return {"status": "completed", "site_id": site_id}
