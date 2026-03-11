-- Fix directory_listings_public view - add verified column

DROP VIEW IF EXISTS directory_listings_public;

CREATE VIEW directory_listings_public AS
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
    -- Verified column (false for now, can add to listings table later)
    FALSE as verified,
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

-- Grant access to anon role
GRANT SELECT ON directory_listings_public TO anon;
