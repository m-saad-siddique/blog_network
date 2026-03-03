-- ============================================
-- BlogNet AI — Initial Database Schema
-- ============================================
-- Run this in Supabase SQL Editor:
-- https://supabase.com/dashboard/project/YOUR_PROJECT/sql
-- ============================================

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";


-- ────────────────────────────────────────────
-- 1. PROFILES (extends Supabase auth.users)
-- ────────────────────────────────────────────
CREATE TABLE profiles (
    id              UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name       TEXT,
    avatar_url      TEXT,
    role            TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin', 'super_admin')),
    plan            TEXT NOT NULL DEFAULT 'free' CHECK (plan IN ('free', 'pro', 'enterprise')),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Auto-create profile on signup
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, full_name, avatar_url)
    VALUES (
        NEW.id,
        COALESCE(NEW.raw_user_meta_data->>'full_name', ''),
        COALESCE(NEW.raw_user_meta_data->>'avatar_url', '')
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION handle_new_user();


-- ────────────────────────────────────────────
-- 2. TEMPLATES
-- ────────────────────────────────────────────
CREATE TABLE templates (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    slug            TEXT UNIQUE NOT NULL,
    name            TEXT NOT NULL,
    description     TEXT,
    thumbnail_url   TEXT,
    default_config  JSONB NOT NULL DEFAULT '{}',
    is_premium      BOOLEAN NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Seed default templates
INSERT INTO templates (slug, name, description, default_config) VALUES
(
    'minimal',
    'Minimal',
    'Clean, text-focused layout. Perfect for long-form writing.',
    '{
        "colors": { "primary": "#1a1a2e", "background": "#ffffff", "text": "#333333", "accent": "#7c6aff" },
        "fonts": { "heading": "Inter", "body": "Georgia" },
        "layout": { "sidebar": false, "content_width": "720px", "posts_per_page": 10 },
        "header": { "sticky": true, "transparent_on_home": false },
        "post": { "show_author": true, "show_date": true, "show_toc": true, "related_count": 3 },
        "ads": { "placements": ["after-intro", "end-of-content"] }
    }'::jsonb
),
(
    'magazine',
    'Magazine',
    'Grid-based, image-heavy layout. Great for news and reviews.',
    '{
        "colors": { "primary": "#0f172a", "background": "#ffffff", "text": "#334155", "accent": "#3b82f6" },
        "fonts": { "heading": "Inter", "body": "Inter" },
        "layout": { "sidebar": true, "sidebar_position": "right", "content_width": "1200px", "posts_per_page": 12, "grid_columns": 3 },
        "header": { "sticky": true, "transparent_on_home": true },
        "post": { "show_author": true, "show_date": true, "show_toc": false, "related_count": 4 },
        "ads": { "placements": ["after-intro", "mid-content", "sidebar"] }
    }'::jsonb
),
(
    'techy',
    'Techy',
    'Dark mode, code-friendly layout. Built for developer blogs.',
    '{
        "colors": { "primary": "#7c6aff", "background": "#0a0a0f", "text": "#e4e4f0", "accent": "#6affd4" },
        "fonts": { "heading": "Inter", "body": "Inter" },
        "layout": { "sidebar": true, "sidebar_position": "left", "content_width": "900px", "posts_per_page": 10 },
        "header": { "sticky": true, "transparent_on_home": false },
        "post": { "show_author": true, "show_date": true, "show_toc": true, "related_count": 3 },
        "ads": { "placements": ["after-intro", "sidebar"] }
    }'::jsonb
);


-- ────────────────────────────────────────────
-- 3. SITES
-- ────────────────────────────────────────────
CREATE TABLE sites (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id         UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    domain          TEXT UNIQUE NOT NULL,
    name            TEXT NOT NULL,
    niche           TEXT NOT NULL,
    description     TEXT,
    template_id     UUID REFERENCES templates(id) ON DELETE SET NULL,
    status          TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'paused', 'setup', 'deleted')),
    adsense_pub_id  TEXT,
    adsense_slots   JSONB DEFAULT '{}',
    analytics_id    TEXT,
    favicon_url     TEXT,
    logo_url        TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_sites_user_id ON sites(user_id);
CREATE INDEX idx_sites_domain ON sites(domain);
CREATE INDEX idx_sites_status ON sites(status);


-- ────────────────────────────────────────────
-- 4. SITE CUSTOMIZATIONS (WordPress-style)
-- ────────────────────────────────────────────
CREATE TABLE site_customizations (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id         UUID NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    section         TEXT NOT NULL,
    settings        JSONB NOT NULL DEFAULT '{}',
    is_draft        BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(site_id, section)
);

CREATE INDEX idx_site_customizations_site_id ON site_customizations(site_id);


-- ────────────────────────────────────────────
-- 5. CATEGORIES
-- ────────────────────────────────────────────
CREATE TABLE categories (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id         UUID NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    name            TEXT NOT NULL,
    slug            TEXT NOT NULL,
    description     TEXT,
    parent_id       UUID REFERENCES categories(id) ON DELETE SET NULL,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(site_id, slug)
);

CREATE INDEX idx_categories_site_id ON categories(site_id);


-- ────────────────────────────────────────────
-- 6. POSTS (belong to sites)
-- ────────────────────────────────────────────
CREATE TABLE posts (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id         UUID NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    category_id     UUID REFERENCES categories(id) ON DELETE SET NULL,
    title           TEXT NOT NULL,
    slug            TEXT NOT NULL,
    content         TEXT,
    excerpt         TEXT,
    meta_title      TEXT,
    meta_desc       TEXT,
    featured_image  TEXT,
    keywords        TEXT[] DEFAULT '{}',
    status          TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'review', 'scheduled', 'published', 'archived')),
    ai_score        REAL,
    ai_model_used   TEXT,
    word_count      INTEGER DEFAULT 0,
    reading_time    INTEGER DEFAULT 0,
    author_name     TEXT DEFAULT 'AI Writer',
    is_guest_post   BOOLEAN DEFAULT FALSE,
    published_at    TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(site_id, slug)
);

CREATE INDEX idx_posts_site_id ON posts(site_id);
CREATE INDEX idx_posts_status ON posts(status);
CREATE INDEX idx_posts_published_at ON posts(published_at DESC);
CREATE INDEX idx_posts_site_status ON posts(site_id, status);
CREATE INDEX idx_posts_slug ON posts(site_id, slug);


-- ────────────────────────────────────────────
-- 7. CONTENT CALENDAR
-- ────────────────────────────────────────────
CREATE TABLE content_calendar (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id         UUID NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    keyword         TEXT NOT NULL,
    search_volume   INTEGER,
    competition     REAL,
    estimated_rpm   REAL,
    priority_score  REAL,
    status          TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'in_progress', 'completed', 'skipped')),
    post_id         UUID REFERENCES posts(id) ON DELETE SET NULL,
    scheduled_date  DATE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_content_calendar_site_id ON content_calendar(site_id);
CREATE INDEX idx_content_calendar_status ON content_calendar(status);
CREATE INDEX idx_content_calendar_priority ON content_calendar(priority_score DESC);


-- ────────────────────────────────────────────
-- 8. ANALYTICS
-- ────────────────────────────────────────────
CREATE TABLE analytics (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id         UUID NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    post_id         UUID REFERENCES posts(id) ON DELETE CASCADE,
    date            DATE NOT NULL,
    page_views      INTEGER DEFAULT 0,
    unique_visitors INTEGER DEFAULT 0,
    avg_time_on_page REAL DEFAULT 0,
    bounce_rate     REAL DEFAULT 0,
    revenue_adsense REAL DEFAULT 0,
    revenue_affiliate REAL DEFAULT 0,
    revenue_sponsor REAL DEFAULT 0,
    clicks_affiliate INTEGER DEFAULT 0,
    source          TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(site_id, post_id, date)
);

CREATE INDEX idx_analytics_site_date ON analytics(site_id, date DESC);
CREATE INDEX idx_analytics_post_id ON analytics(post_id);


-- ────────────────────────────────────────────
-- 9. SHORTS (video pipeline)
-- ────────────────────────────────────────────
CREATE TABLE shorts (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id         UUID NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    post_id         UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
    title           TEXT NOT NULL,
    script          TEXT,
    audio_url       TEXT,
    video_url       TEXT,
    thumbnail_url   TEXT,
    youtube_id      TEXT,
    tiktok_id       TEXT,
    status          TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'generating', 'ready', 'published', 'failed')),
    views           INTEGER DEFAULT 0,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_shorts_site_id ON shorts(site_id);
CREATE INDEX idx_shorts_post_id ON shorts(post_id);


-- ────────────────────────────────────────────
-- 10. SPONSORS
-- ────────────────────────────────────────────
CREATE TABLE sponsors (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id         UUID NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    company_name    TEXT NOT NULL,
    contact_email   TEXT,
    contact_name    TEXT,
    website         TEXT,
    status          TEXT NOT NULL DEFAULT 'prospect' CHECK (status IN ('prospect', 'pitched', 'negotiating', 'active', 'completed', 'rejected')),
    deal_value      REAL,
    notes           TEXT,
    pitch_sent_at   TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_sponsors_site_id ON sponsors(site_id);
CREATE INDEX idx_sponsors_status ON sponsors(status);


-- ────────────────────────────────────────────
-- 11. GUEST SUBMISSIONS
-- ────────────────────────────────────────────
CREATE TABLE guest_submissions (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id         UUID NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    guest_name      TEXT NOT NULL,
    guest_email     TEXT NOT NULL,
    guest_bio       TEXT,
    title           TEXT NOT NULL,
    content         TEXT NOT NULL,
    status          TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected', 'revision')),
    ai_score        REAL,
    reviewer_notes  TEXT,
    invite_token    TEXT,
    submitted_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    reviewed_at     TIMESTAMPTZ
);

CREATE INDEX idx_guest_submissions_site_id ON guest_submissions(site_id);
CREATE INDEX idx_guest_submissions_status ON guest_submissions(status);


-- ============================================
-- ROW LEVEL SECURITY POLICIES
-- ============================================

-- Enable RLS on all tables
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE sites ENABLE ROW LEVEL SECURITY;
ALTER TABLE site_customizations ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE content_calendar ENABLE ROW LEVEL SECURITY;
ALTER TABLE analytics ENABLE ROW LEVEL SECURITY;
ALTER TABLE shorts ENABLE ROW LEVEL SECURITY;
ALTER TABLE sponsors ENABLE ROW LEVEL SECURITY;
ALTER TABLE guest_submissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE templates ENABLE ROW LEVEL SECURITY;

-- PROFILES: users can read/update their own profile
CREATE POLICY "Users can view own profile"
    ON profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "Users can update own profile"
    ON profiles FOR UPDATE USING (auth.uid() = id);

-- TEMPLATES: everyone can read
CREATE POLICY "Templates are publicly readable"
    ON templates FOR SELECT USING (true);

-- SITES: users can CRUD their own sites
CREATE POLICY "Users can view own sites"
    ON sites FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "Users can create sites"
    ON sites FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update own sites"
    ON sites FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "Users can delete own sites"
    ON sites FOR DELETE USING (auth.uid() = user_id);

-- Public: anyone can read active sites by domain (for blog resolution)
CREATE POLICY "Public can read active sites by domain"
    ON sites FOR SELECT USING (status = 'active');

-- SITE_CUSTOMIZATIONS: site owner only
CREATE POLICY "Site owner can manage customizations"
    ON site_customizations FOR ALL
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = site_customizations.site_id AND sites.user_id = auth.uid()));

-- CATEGORIES: site owner can manage, public can read for active sites
CREATE POLICY "Site owner can manage categories"
    ON categories FOR ALL
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = categories.site_id AND sites.user_id = auth.uid()));
CREATE POLICY "Public can read categories"
    ON categories FOR SELECT
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = categories.site_id AND sites.status = 'active'));

-- POSTS: site owner can manage, public can read published
CREATE POLICY "Site owner can manage posts"
    ON posts FOR ALL
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = posts.site_id AND sites.user_id = auth.uid()));
CREATE POLICY "Public can read published posts"
    ON posts FOR SELECT
    USING (status = 'published' AND EXISTS (SELECT 1 FROM sites WHERE sites.id = posts.site_id AND sites.status = 'active'));

-- CONTENT_CALENDAR: site owner only
CREATE POLICY "Site owner can manage content calendar"
    ON content_calendar FOR ALL
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = content_calendar.site_id AND sites.user_id = auth.uid()));

-- ANALYTICS: site owner only
CREATE POLICY "Site owner can view analytics"
    ON analytics FOR ALL
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = analytics.site_id AND sites.user_id = auth.uid()));

-- SHORTS: site owner only
CREATE POLICY "Site owner can manage shorts"
    ON shorts FOR ALL
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = shorts.site_id AND sites.user_id = auth.uid()));

-- SPONSORS: site owner only
CREATE POLICY "Site owner can manage sponsors"
    ON sponsors FOR ALL
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = sponsors.site_id AND sites.user_id = auth.uid()));

-- GUEST_SUBMISSIONS: site owner can manage, public can insert
CREATE POLICY "Site owner can manage submissions"
    ON guest_submissions FOR ALL
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = guest_submissions.site_id AND sites.user_id = auth.uid()));
CREATE POLICY "Public can submit guest posts"
    ON guest_submissions FOR INSERT WITH CHECK (true);


-- ============================================
-- UPDATED_AT TRIGGER
-- ============================================
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER set_updated_at BEFORE UPDATE ON profiles FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON sites FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON site_customizations FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON posts FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON sponsors FOR EACH ROW EXECUTE FUNCTION update_updated_at();
