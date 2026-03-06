-- ============================================
-- BlogNet AI — 004 Public Site Customizations Read
-- ============================================
-- Allows public website rendering to read site customizations
-- for active sites only.
-- ============================================

CREATE POLICY "Public can read active site customizations"
    ON site_customizations FOR SELECT
    USING (
        EXISTS (
            SELECT 1
            FROM sites
            WHERE sites.id = site_customizations.site_id
              AND sites.status = 'active'
        )
    );
