-- Public views for frontend queries
-- These views expose only the data that should be publicly visible

-- Listings public view (for directory_listings_public query)
CREATE OR REPLACE VIEW directory_listings_public AS
SELECT 
    l.id,
    l.title,
    l.description,
    l.category,
    l.subcategory,
    l.price,
    l.price_type,
    l.city,
    l.neighborhood,
    l.photos,
    l.status,
    l.featured,
    l.urgent,
    l.views,
    l.favorites,
    l.boost_type,
    l.created_at,
    l.expires_at,
    -- Determine tier from boost_type
    CASE 
        WHEN l.boost_type = 'premium' THEN 'premium'
        WHEN l.boost_type = 'featured' THEN 'featured'
        WHEN l.boost_type = 'urgent' THEN 'urgent'
        WHEN l.featured = true THEN 'featured'
        ELSE 'basic'
    END as tier,
    -- Include business info if linked
    b.business_name,
    b.logo_url as business_logo
FROM listings l
LEFT JOIN businesses b ON l.business_id = b.id
WHERE l.status = 'active'
  AND (l.expires_at IS NULL OR l.expires_at > NOW())
ORDER BY 
    l.featured DESC,
    l.boost_type IS NOT NULL DESC,
    l.created_at DESC;

-- Businesses public view
CREATE OR REPLACE VIEW directory_businesses_public AS
SELECT 
    b.id,
    b.business_name,
    b.slug,
    b.tagline,
    b.description,
    b.business_type,
    b.directory_category,
    b.tags,
    b.logo_url,
    b.cover_url,
    b.photos,
    b.city,
    b.neighborhood,
    b.phone,
    b.website,
    b.hours_of_operation,
    b.price_range,
    b.rating,
    b.review_count,
    b.verified_by_admin,
    b.featured,
    b.plan,
    b.created_at
FROM businesses b
WHERE b.is_active = true
ORDER BY 
    b.featured DESC,
    b.verified_by_admin DESC,
    b.rating DESC;

-- Grant access to anon role
GRANT SELECT ON directory_listings_public TO anon;
GRANT SELECT ON directory_businesses_public TO anon;
