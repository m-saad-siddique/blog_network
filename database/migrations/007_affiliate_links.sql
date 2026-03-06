-- ============================================
-- BlogNet AI — 007 Affiliate Links Manager
-- ============================================

CREATE TABLE IF NOT EXISTS affiliate_links (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id         UUID NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    label           TEXT NOT NULL,
    destination_url TEXT NOT NULL,
    cloaked_slug    TEXT NOT NULL,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    rel_nofollow    BOOLEAN NOT NULL DEFAULT TRUE,
    rel_sponsored   BOOLEAN NOT NULL DEFAULT TRUE,
    notes           TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(site_id, cloaked_slug)
);

CREATE INDEX IF NOT EXISTS idx_affiliate_links_site
    ON affiliate_links(site_id, is_active);

ALTER TABLE affiliate_links ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Site owner can manage affiliate links"
    ON affiliate_links FOR ALL
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = affiliate_links.site_id AND sites.user_id = auth.uid()));
