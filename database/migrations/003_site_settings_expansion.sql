-- ============================================
-- BlogNet AI — 003 Site Settings Expansion
-- ============================================
-- Run this in Supabase SQL Editor manually.
-- Expands the 'sites' table to accommodate all settings
-- defined in the site-settings-reference.html file.
-- ============================================

ALTER TABLE sites
  -- 01. Site Identity
  ADD COLUMN IF NOT EXISTS language TEXT DEFAULT 'en',
  ADD COLUMN IF NOT EXISTS locale TEXT DEFAULT 'en_US',
  ADD COLUMN IF NOT EXISTS timezone TEXT DEFAULT 'UTC',
  ADD COLUMN IF NOT EXISTS contact_email TEXT,
  ADD COLUMN IF NOT EXISTS address TEXT,
  ADD COLUMN IF NOT EXISTS social_handles JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS og_image_url TEXT,

  -- 02. SEO Foundation
  ADD COLUMN IF NOT EXISTS robots_index BOOLEAN DEFAULT TRUE,
  ADD COLUMN IF NOT EXISTS robots_follow BOOLEAN DEFAULT TRUE,
  ADD COLUMN IF NOT EXISTS sitemap_settings JSONB DEFAULT '{"ping_google": true}',
  ADD COLUMN IF NOT EXISTS gsc_verification_code TEXT,
  ADD COLUMN IF NOT EXISTS title_format TEXT DEFAULT '{Title} - {SiteName}',
  ADD COLUMN IF NOT EXISTS default_meta_description TEXT,
  ADD COLUMN IF NOT EXISTS www_redirect BOOLEAN DEFAULT TRUE,
  ADD COLUMN IF NOT EXISTS canonical_domain TEXT,

  -- 03. Monetization Setup
  ADD COLUMN IF NOT EXISTS ad_placements JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS monetization_status TEXT DEFAULT 'inactive',
  ADD COLUMN IF NOT EXISTS ad_network TEXT,
  ADD COLUMN IF NOT EXISTS revenue_target_monthly REAL,

  -- 04. Legal & Compliance
  ADD COLUMN IF NOT EXISTS affiliate_disclosure_text TEXT,
  ADD COLUMN IF NOT EXISTS cookie_consent JSONB DEFAULT '{"enabled": false}',
  ADD COLUMN IF NOT EXISTS ai_disclosure_enabled BOOLEAN DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS ai_disclosure_text TEXT,

  -- 05. AI Content Configuration
  ADD COLUMN IF NOT EXISTS topic_focus JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS writing_tone JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS writing_style JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS publish_schedule JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS competitor_urls TEXT[] DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS restricted_keywords TEXT[] DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS image_source TEXT DEFAULT 'unsplash',

  -- 06. Template & Visual Settings
  ADD COLUMN IF NOT EXISTS theme_config JSONB DEFAULT '{}',

  -- 08. Scripts & Tracking
  ADD COLUMN IF NOT EXISTS ga4_measurement_id TEXT,
  ADD COLUMN IF NOT EXISTS custom_head_scripts TEXT,
  ADD COLUMN IF NOT EXISTS custom_body_scripts TEXT,
  ADD COLUMN IF NOT EXISTS heatmap_tool TEXT,
  ADD COLUMN IF NOT EXISTS heatmap_id TEXT,

  -- 09. Email & Newsletter
  ADD COLUMN IF NOT EXISTS newsletter_enabled BOOLEAN DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS newsletter_name TEXT,
  ADD COLUMN IF NOT EXISTS newsletter_config JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS paid_newsletter_config JSONB DEFAULT '{}',

  -- 10. Distribution & Social
  ADD COLUMN IF NOT EXISTS social_autopost JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS shorts_config JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS push_config JSONB DEFAULT '{}',

  -- 11. Affiliate & Products
  ADD COLUMN IF NOT EXISTS affiliate_config JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS products_config JSONB DEFAULT '{}',

  -- 12. Advanced SEO
  ADD COLUMN IF NOT EXISTS schema_org JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS refresh_config JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS ab_testing_config JSONB DEFAULT '{}';


-- ============================================
-- Create Legal Pages table
-- ============================================
CREATE TABLE IF NOT EXISTS legal_pages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id UUID NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    privacy_policy TEXT,
    terms_of_service TEXT,
    dmca_contact TEXT,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(site_id)
);

-- ============================================
-- Create Site Navigation table 
-- ============================================
CREATE TABLE IF NOT EXISTS site_nav (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id UUID NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    label TEXT NOT NULL,
    url TEXT NOT NULL,
    order_index INTEGER DEFAULT 0,
    open_in_new_tab BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================
-- Create Authors table
-- ============================================
CREATE TABLE IF NOT EXISTS authors (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    site_id UUID NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    bio TEXT,
    avatar_url TEXT,
    expertise_tags TEXT[] DEFAULT '{}',
    social_links JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================
-- Enable RLS and Policies
-- ============================================
ALTER TABLE legal_pages ENABLE ROW LEVEL SECURITY;
ALTER TABLE site_nav ENABLE ROW LEVEL SECURITY;
ALTER TABLE authors ENABLE ROW LEVEL SECURITY;

-- legal_pages Policies
CREATE POLICY "Site owner can manage legal pages" 
    ON legal_pages FOR ALL 
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = legal_pages.site_id AND sites.user_id = auth.uid()));

CREATE POLICY "Public can read legal pages" 
    ON legal_pages FOR SELECT 
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = legal_pages.site_id AND sites.status = 'active'));

-- site_nav Policies
CREATE POLICY "Site owner can manage nav" 
    ON site_nav FOR ALL 
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = site_nav.site_id AND sites.user_id = auth.uid()));

CREATE POLICY "Public can read nav" 
    ON site_nav FOR SELECT 
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = site_nav.site_id AND sites.status = 'active'));

-- authors Policies
CREATE POLICY "Site owner can manage authors" 
    ON authors FOR ALL 
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = authors.site_id AND sites.user_id = auth.uid()));

CREATE POLICY "Public can read authors" 
    ON authors FOR SELECT 
    USING (EXISTS (SELECT 1 FROM sites WHERE sites.id = authors.site_id AND sites.status = 'active'));

-- ============================================
-- Auto-update timestamps
-- ============================================
CREATE TRIGGER set_updated_at BEFORE UPDATE ON legal_pages FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER set_updated_at BEFORE UPDATE ON authors FOR EACH ROW EXECUTE FUNCTION update_updated_at();
