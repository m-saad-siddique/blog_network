"""
Content Generation Agent
Runs daily. Picks top keyword from calendar, writes SEO-optimized article.
"""

from celery_app import app
import logging

logger = logging.getLogger(__name__)


@app.task(name="agents.content_agent.generate_article")
def generate_article(site_id: str = None):
    """
    Generate an AI-written article for a specific site or next in queue.

    Pipeline:
    1. Pick top keyword from content_calendar (status='pending')
    2. Research topic via web search
    3. Generate outline with Claude Haiku
    4. Write full article with Claude Sonnet (1500-3000 words)
    5. Self-review: score quality with Claude Haiku
    6. If score >= 90: auto-publish
    7. If score 75-89: send to review queue
    8. If score < 75: flag for manual review
    9. Store in posts table
    """
    logger.info(f"✍️ Content generation started for site_id={site_id or 'NEXT'}")

    # TODO: Implement with Claude API
    # 1. Get next keyword from content_calendar
    # 2. Research with web search tool
    # 3. Generate with Claude
    # 4. Quality score
    # 5. Insert into posts table

    logger.info("✅ Content generation completed")
    return {"status": "completed", "site_id": site_id}
