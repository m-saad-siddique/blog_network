-- ============================================
-- BlogNet AI — 005 Editorial Order + Post Revisions
-- ============================================

-- Add manual ordering support for categories
ALTER TABLE categories
  ADD COLUMN IF NOT EXISTS order_index INTEGER NOT NULL DEFAULT 0;

CREATE INDEX IF NOT EXISTS idx_categories_site_order
  ON categories(site_id, order_index, created_at);

-- Post revisions (manual snapshots and restore points)
CREATE TABLE IF NOT EXISTS post_revisions (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    post_id         UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
    site_id         UUID NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    title           TEXT NOT NULL,
    content         TEXT,
    excerpt         TEXT,
    meta_title      TEXT,
    meta_desc       TEXT,
    snapshot_label  TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_post_revisions_post_created
  ON post_revisions(post_id, created_at DESC);

ALTER TABLE post_revisions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Site owner can manage post revisions"
    ON post_revisions FOR ALL
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = post_revisions.site_id AND sites.user_id = auth.uid()));
