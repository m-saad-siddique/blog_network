-- ============================================
-- BlogNet AI — 006 Publishing Redirects
-- ============================================

CREATE TABLE IF NOT EXISTS site_redirects (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id         UUID NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    from_path       TEXT NOT NULL,
    to_path         TEXT NOT NULL,
    status_code     INTEGER NOT NULL DEFAULT 301 CHECK (status_code IN (301, 302, 307, 308)),
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(site_id, from_path)
);

CREATE INDEX IF NOT EXISTS idx_site_redirects_site
    ON site_redirects(site_id, is_active);

ALTER TABLE site_redirects ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Site owner can manage redirects"
    ON site_redirects FOR ALL
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = site_redirects.site_id AND sites.user_id = auth.uid()));
