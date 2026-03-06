# Site Settings & Configuration Reference

This document outlines every configuration and setting available when managing a specific Site, based on the comprehensive settings reference.

## 01. Site Identity
*   **Custom Domain:** `sites.domain` (e.g., yourdomain.com)
*   **Site Name:** `sites.name` (Display name of the site)
*   **Site Language & Locale:** `sites.language` / `sites.locale` (e.g., en, es)
*   **Timezone:** `sites.timezone` (e.g., Asia/Karachi, America/New_York)
*   **Contact Email & Address:** `sites.contact_email`, `sites.address` (Legally required)
*   **Social Media Handles:** `sites.social_handles` (JSONB for Twitter, YouTube, etc.)
*   **Logo, Favicon & OG Image:** Image URLs for branding & sharing.

## 02. SEO Foundation
*   **Robots.txt & Indexing:** `sites.robots_index`, `sites.robots_follow`
*   **XML Sitemap Configuration:** `sites.sitemap_settings` (JSONB for ping settings)
*   **GSC Verification:** `sites.gsc_verification_code`
*   **Default Title Format:** `sites.title_format` (e.g., `{Title} | {SiteName}`)
*   **Default Meta DescriptionFallback:** `sites.default_meta_description`
*   **WWW Redirect Preference:** `sites.www_redirect`, `sites.canonical_domain`

## 03. Monetization Setup
*   **AdSense Publisher ID:** `sites.adsense_pub_id` (e.g., pub-xxxxxxxx)
*   **Ad Placement Config:** `sites.ad_placements` (JSONB for positioning)
*   **Monetization Status & Network:** `sites.monetization_status`, `sites.ad_network`
*   **Monthly Revenue Target:** `sites.revenue_target_monthly`

## 04. Legal & Compliance
*   **Privacy Policy:** `legal_pages.privacy_policy` (Auto-generated HTML)
*   **Affiliate Disclosure:** `sites.affiliate_disclosure_text`
*   **Cookie Consent Banner:** `sites.cookie_consent` (JSONB policy)
*   **AI Content Disclosure:** `sites.ai_disclosure_enabled`, `sites.ai_disclosure_text`
*   **Terms of Service & DMCA:** `legal_pages.terms_of_service`, `legal_pages.dmca_contact`

## 05. AI Content Configuration
*   **Niche & Topic Focus:** `sites.niche`, `sites.topic_focus` (JSONB arrays)
*   **Writing Tone & Style:** `sites.writing_tone`, `sites.writing_style` (JSONB configs)
*   **Publishing Schedule:** `sites.publish_schedule` (JSONB days/times)
*   **Competitor URLs:** `sites.competitor_urls` (Array for monitoring)
*   **Restricted Keywords:** `sites.restricted_keywords` (Array of banned terms)
*   **Image Source:** `sites.image_source` (Unsplash, AI generated, or manual)

## 06. Template & Visual Settings
*   **Template Selection:** `sites.template_id`
*   **Color Scheme:** `sites.theme_config.colors` (JSONB)
*   **Typography:** `sites.theme_config.fonts` (JSONB)
*   **Layout Options:** `sites.theme_config.layout` (JSONB header/sidebar styles)

## 07. Navigation & Structure
*   **Navigation Menu Links:** `site_nav` table (Header links)
*   **Categories / Tags:** `categories` table
*   **Author Profiles:** `authors` table (E-E-A-T personas)

## 08. Scripts & Tracking
*   **GA4 Measurement ID:** `sites.ga4_measurement_id` (G-XXXXXXXXXX)
*   **Custom Head/Body Scripts:** `sites.custom_head_scripts`, `sites.custom_body_scripts`
*   **Heatmap Tool:** `sites.heatmap_tool`, `sites.heatmap_id` (Clarity/Hotjar)

## 09. Email & Newsletter
*   **Newsletter Status:** `sites.newsletter_enabled`, `sites.newsletter_name`
*   **Send Schedule & Config:** `sites.newsletter_config` (JSONB)
*   **Paid Newsletter Tier:** `sites.paid_newsletter_config` (JSONB Stripe setup)

## 10. Distribution & Social
*   **Social Autopost:** `sites.social_autopost` (JSONB mapping)
*   **Shorts Auto-Generation:** `sites.shorts_config` (JSONB platform sync)
*   **Web Push Notifications:** `sites.push_config` (JSONB OneSignal)

## 11. Affiliate & Products
*   **Affiliate Programs:** `sites.affiliate_config` (JSONB Amazon, ShareASale, etc.)
*   **Digital Products:** `sites.products_config` (Gumroad integration)

## 12. Advanced SEO
*   **Schema.org Organization:** `sites.schema_org` (JSON-LD)
*   **Content Refresh:** `sites.refresh_config` (JSONB update cadence)
*   **A/B Title Testing:** `sites.ab_testing_config` (JSONB split testing)

## 13. Danger Zone (Admin)
*   **Pause Site:** Safely suspend AI operations.
*   **Export/Duplicate/Delete Site:** Hard administrative actions.
