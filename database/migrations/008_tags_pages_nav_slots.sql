-- ============================================
-- BlogNet AI — 008 Tags, Custom Pages, Nav Slots
-- ============================================
-- Adds:
--   • sites.language            — per-site html lang attribute
--   • sites.theme_config        — visual settings color/typography overrides
--   • categories.color          — category color picker support
--   • site_nav.menu_slot        — distinguishes primary / secondary / footer menus
--   • tags                      — flat label taxonomy per site
--   • post_tags                 — many-to-many join between posts and tags
--   • pages                     — custom static pages per site
-- ============================================


-- ────────────────────────────────────────────
-- 1. SITES — new columns
-- ────────────────────────────────────────────

ALTER TABLE sites
    ADD COLUMN IF NOT EXISTS language     VARCHAR(10)  NOT NULL DEFAULT 'en',
    ADD COLUMN IF NOT EXISTS theme_config JSONB        NOT NULL DEFAULT '{}';

COMMENT ON COLUMN sites.language     IS 'BCP 47 language tag used for the <html lang> attribute (e.g. en, fr, de)';
COMMENT ON COLUMN sites.theme_config IS 'Theme color and typography overrides saved from Visual Settings (colors, typography keys)';


-- ────────────────────────────────────────────
-- 2. CATEGORIES — color column
-- ────────────────────────────────────────────

ALTER TABLE categories
    ADD COLUMN IF NOT EXISTS color VARCHAR(20) DEFAULT NULL;

COMMENT ON COLUMN categories.color IS 'Hex color string used by themes that support category_colors (e.g. #7c6aff)';


-- ────────────────────────────────────────────
-- 3. SITE_NAV — menu_slot column
-- ────────────────────────────────────────────
-- Existing rows without a slot are treated as 'primary' by the app.

ALTER TABLE site_nav
    ADD COLUMN IF NOT EXISTS menu_slot VARCHAR(20) NOT NULL DEFAULT 'primary'
        CHECK (menu_slot IN ('primary', 'secondary', 'footer'));

CREATE INDEX IF NOT EXISTS idx_site_nav_site_slot
    ON site_nav(site_id, menu_slot, order_index);

COMMENT ON COLUMN site_nav.menu_slot IS 'Which menu this link belongs to: primary (header), secondary (utility bar), or footer';


-- ────────────────────────────────────────────
-- 4. TAGS
-- ────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS tags (
    id         UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id    UUID        NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    name       TEXT        NOT NULL,
    slug       TEXT        NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (site_id, slug)
);

CREATE INDEX IF NOT EXISTS idx_tags_site_id ON tags(site_id);

ALTER TABLE tags ENABLE ROW LEVEL SECURITY;

-- Public read (needed for tag archive pages)
CREATE POLICY "Public can read tags"
    ON tags FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM sites
            WHERE sites.id = tags.site_id
              AND sites.status = 'active'
        )
    );

-- Site owner full access
CREATE POLICY "Site owner can manage tags"
    ON tags FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM sites
            WHERE sites.id = tags.site_id
              AND sites.user_id = auth.uid()
        )
    );


-- ────────────────────────────────────────────
-- 5. POST_TAGS  (join table)
-- ────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS post_tags (
    post_id UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
    tag_id  UUID NOT NULL REFERENCES tags(id)  ON DELETE CASCADE,

    PRIMARY KEY (post_id, tag_id)
);

CREATE INDEX IF NOT EXISTS idx_post_tags_tag_id  ON post_tags(tag_id);
CREATE INDEX IF NOT EXISTS idx_post_tags_post_id ON post_tags(post_id);

ALTER TABLE post_tags ENABLE ROW LEVEL SECURITY;

-- Public read (tag archive queries join through this table)
CREATE POLICY "Public can read post_tags"
    ON post_tags FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM posts
            WHERE posts.id = post_tags.post_id
              AND posts.status = 'published'
        )
    );

-- Site owner full access (checked via post → site)
CREATE POLICY "Site owner can manage post_tags"
    ON post_tags FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM posts
            JOIN sites ON sites.id = posts.site_id
            WHERE posts.id = post_tags.post_id
              AND sites.user_id = auth.uid()
        )
    );


-- ────────────────────────────────────────────
-- 6. PAGES  (custom static pages)
-- ────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS pages (
    id           UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id      UUID        NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    title        TEXT        NOT NULL,
    slug         TEXT        NOT NULL,
    content      TEXT        NOT NULL DEFAULT '',
    status       TEXT        NOT NULL DEFAULT 'draft'
                                CHECK (status IN ('draft', 'published')),
    template     TEXT        NOT NULL DEFAULT 'default'
                                CHECK (template IN ('default', 'full-width', 'landing')),
    show_in_nav  BOOLEAN     NOT NULL DEFAULT FALSE,
    meta_title   TEXT,
    meta_desc    TEXT,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (site_id, slug)
);

CREATE INDEX IF NOT EXISTS idx_pages_site_status ON pages(site_id, status);

-- Auto-update updated_at
CREATE OR REPLACE FUNCTION update_pages_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER pages_updated_at
    BEFORE UPDATE ON pages
    FOR EACH ROW EXECUTE FUNCTION update_pages_updated_at();

ALTER TABLE pages ENABLE ROW LEVEL SECURITY;

-- Public read for published pages
CREATE POLICY "Public can read published pages"
    ON pages FOR SELECT
    USING (
        status = 'published'
        AND EXISTS (
            SELECT 1 FROM sites
            WHERE sites.id = pages.site_id
              AND sites.status = 'active'
        )
    );

-- Site owner full access
CREATE POLICY "Site owner can manage pages"
    ON pages FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM sites
            WHERE sites.id = pages.site_id
              AND sites.user_id = auth.uid()
        )
    );
