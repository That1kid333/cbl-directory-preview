-- CBL Directory Schema
-- Reference ID: kcmygfvxjncjyopvblhx

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";

-- =============================================================================
-- BUSINESSES TABLE
-- =============================================================================
CREATE TABLE businesses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID REFERENCES auth.users(id),
    
    -- Basic Info
    business_name TEXT NOT NULL,
    slug TEXT UNIQUE,
    tagline TEXT,
    description TEXT,
    about_text TEXT,
    
    -- Contact
    phone TEXT,
    email TEXT,
    website TEXT,
    
    -- Location
    address TEXT,
    city TEXT DEFAULT 'Atlanta',
    state TEXT DEFAULT 'GA',
    zip TEXT,
    location GEOGRAPHY(POINT, 4326),
    neighborhood TEXT,
    
    -- Categorization
    business_type TEXT, -- eats, hotel, auto_store, gas_station, retail, services, etc.
    directory_category TEXT, -- subcategory
    tags TEXT[], -- searchable tags array
    
    -- Media
    logo_url TEXT,
    cover_url TEXT,
    photos TEXT[], -- array of photo URLs
    
    -- Social
    instagram TEXT,
    facebook TEXT,
    twitter TEXT,
    tiktok TEXT,
    
    -- Operations
    hours_of_operation JSONB, -- { mon: "9-5", tue: "9-5", ... }
    price_range INTEGER CHECK (price_range BETWEEN 1 AND 4), -- $, $$, $$$, $$$$
    
    -- Status
    rating DECIMAL(2,1) DEFAULT 0 CHECK (rating >= 0 AND rating <= 5),
    review_count INTEGER DEFAULT 0,
    verified_by_admin BOOLEAN DEFAULT FALSE,
    featured BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    
    -- Subscription
    plan TEXT DEFAULT 'free' CHECK (plan IN ('free', 'basic', 'pro', 'premium')),
    plan_expires_at TIMESTAMPTZ,
    stripe_customer_id TEXT,
    
    -- Timestamps
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_businesses_location ON businesses USING GIST(location);
CREATE INDEX idx_businesses_type ON businesses(business_type);
CREATE INDEX idx_businesses_city ON businesses(city);
CREATE INDEX idx_businesses_active ON businesses(is_active) WHERE is_active = TRUE;
CREATE INDEX idx_businesses_featured ON businesses(featured) WHERE featured = TRUE;

-- =============================================================================
-- LISTINGS TABLE (Classifieds - like Craigslist)
-- =============================================================================
CREATE TABLE listings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id),
    business_id UUID REFERENCES businesses(id), -- optional: if posted by a business
    
    -- Basic Info
    title TEXT NOT NULL,
    description TEXT,
    category TEXT NOT NULL, -- vehicles, electronics, furniture, services, jobs, housing, tickets, free, general
    subcategory TEXT,
    
    -- Pricing
    price DECIMAL(12,2),
    price_type TEXT DEFAULT 'fixed' CHECK (price_type IN ('fixed', 'negotiable', 'free', 'contact', 'auction')),
    
    -- Location
    city TEXT DEFAULT 'Atlanta',
    state TEXT DEFAULT 'GA',
    zip TEXT,
    neighborhood TEXT,
    location GEOGRAPHY(POINT, 4326),
    hide_exact_location BOOLEAN DEFAULT FALSE,
    
    -- Media
    photos TEXT[], -- up to 12 photos
    
    -- Contact
    contact_email TEXT,
    contact_phone TEXT,
    contact_preference TEXT DEFAULT 'email' CHECK (contact_preference IN ('email', 'phone', 'both', 'app')),
    
    -- Status
    status TEXT DEFAULT 'active' CHECK (status IN ('draft', 'active', 'sold', 'expired', 'removed')),
    featured BOOLEAN DEFAULT FALSE,
    urgent BOOLEAN DEFAULT FALSE,
    
    -- Engagement
    views INTEGER DEFAULT 0,
    favorites INTEGER DEFAULT 0,
    
    -- Boost/Promotion
    boost_type TEXT CHECK (boost_type IN ('basic', 'featured', 'urgent', 'premium')),
    boost_expires_at TIMESTAMPTZ,
    
    -- Timestamps
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    expires_at TIMESTAMPTZ DEFAULT NOW() + INTERVAL '30 days'
);

-- Indexes
CREATE INDEX idx_listings_category ON listings(category);
CREATE INDEX idx_listings_city ON listings(city);
CREATE INDEX idx_listings_status ON listings(status) WHERE status = 'active';
CREATE INDEX idx_listings_location ON listings USING GIST(location);
CREATE INDEX idx_listings_created ON listings(created_at DESC);
CREATE INDEX idx_listings_price ON listings(price);

-- =============================================================================
-- REVIEWS TABLE
-- =============================================================================
CREATE TABLE reviews (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID REFERENCES businesses(id) ON DELETE CASCADE,
    user_id UUID REFERENCES auth.users(id),
    
    rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
    title TEXT,
    body TEXT,
    photos TEXT[],
    
    -- Review Metadata
    verified_purchase BOOLEAN DEFAULT FALSE,
    helpful_count INTEGER DEFAULT 0,
    
    -- Status
    is_visible BOOLEAN DEFAULT TRUE,
    flagged BOOLEAN DEFAULT FALSE,
    
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_reviews_business ON reviews(business_id);
CREATE INDEX idx_reviews_rating ON reviews(rating);

-- =============================================================================
-- FAVORITES TABLE
-- =============================================================================
CREATE TABLE favorites (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    
    -- Can favorite either businesses or listings
    business_id UUID REFERENCES businesses(id) ON DELETE CASCADE,
    listing_id UUID REFERENCES listings(id) ON DELETE CASCADE,
    
    created_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Each user can only favorite once
    CONSTRAINT unique_user_business UNIQUE (user_id, business_id),
    CONSTRAINT unique_user_listing UNIQUE (user_id, listing_id),
    CONSTRAINT one_target CHECK (
        (business_id IS NOT NULL AND listing_id IS NULL) OR
        (business_id IS NULL AND listing_id IS NOT NULL)
    )
);

-- =============================================================================
-- MESSAGES TABLE (for listings)
-- =============================================================================
CREATE TABLE messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    listing_id UUID REFERENCES listings(id) ON DELETE CASCADE,
    
    sender_id UUID REFERENCES auth.users(id),
    recipient_id UUID REFERENCES auth.users(id),
    
    body TEXT NOT NULL,
    is_read BOOLEAN DEFAULT FALSE,
    
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_messages_listing ON messages(listing_id);
CREATE INDEX idx_messages_recipient ON messages(recipient_id);

-- =============================================================================
-- USER PROFILES (extend auth.users)
-- =============================================================================
CREATE TABLE profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    display_name TEXT,
    avatar_url TEXT,
    phone TEXT,
    
    -- Directory-specific
    is_business_owner BOOLEAN DEFAULT FALSE,
    notification_prefs JSONB DEFAULT '{"email": true, "push": false}'::jsonb,
    
    -- Reputation
    listing_count INTEGER DEFAULT 0,
    review_count INTEGER DEFAULT 0,
    member_since TIMESTAMPTZ DEFAULT NOW(),
    
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================================================
-- CATEGORIES TABLE (for admin management)
-- =============================================================================
CREATE TABLE categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL UNIQUE,
    slug TEXT NOT NULL UNIQUE,
    icon TEXT, -- emoji or icon class
    parent_id UUID REFERENCES categories(id),
    sort_order INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    
    -- For listings vs businesses
    applies_to TEXT DEFAULT 'both' CHECK (applies_to IN ('listings', 'businesses', 'both'))
);

-- Seed default categories
INSERT INTO categories (name, slug, icon, applies_to, sort_order) VALUES
('Vehicles', 'vehicles', '🚗', 'listings', 1),
('Electronics', 'electronics', '📱', 'listings', 2),
('Furniture', 'furniture', '🛋️', 'listings', 3),
('Services', 'services', '🔧', 'both', 4),
('Jobs', 'jobs', '💼', 'listings', 5),
('Housing', 'housing', '🏠', 'listings', 6),
('Tickets & Events', 'tickets', '🎟️', 'listings', 7),
('Free Stuff', 'free', '🎁', 'listings', 8),
('Restaurants', 'eats', '🍽️', 'businesses', 10),
('Hotels', 'hotels', '🏨', 'businesses', 11),
('Auto & Gas', 'auto', '⛽', 'businesses', 12),
('Shopping', 'retail', '🛍️', 'businesses', 13);

-- =============================================================================
-- RLS POLICIES
-- =============================================================================

-- Enable RLS
ALTER TABLE businesses ENABLE ROW LEVEL SECURITY;
ALTER TABLE listings ENABLE ROW LEVEL SECURITY;
ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE favorites ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- Businesses: anyone can read active, owners can update their own
CREATE POLICY "Public businesses are viewable" ON businesses
    FOR SELECT USING (is_active = TRUE);

CREATE POLICY "Users can insert their own businesses" ON businesses
    FOR INSERT WITH CHECK (auth.uid() = owner_id);

CREATE POLICY "Users can update their own businesses" ON businesses
    FOR UPDATE USING (auth.uid() = owner_id);

-- Listings: anyone can read active, owners can CRUD
CREATE POLICY "Active listings are viewable" ON listings
    FOR SELECT USING (status = 'active' OR auth.uid() = user_id);

CREATE POLICY "Users can insert their own listings" ON listings
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own listings" ON listings
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own listings" ON listings
    FOR DELETE USING (auth.uid() = user_id);

-- Reviews: anyone can read visible, authors can CRUD
CREATE POLICY "Visible reviews are viewable" ON reviews
    FOR SELECT USING (is_visible = TRUE);

CREATE POLICY "Users can insert reviews" ON reviews
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own reviews" ON reviews
    FOR UPDATE USING (auth.uid() = user_id);

-- Favorites: users see their own
CREATE POLICY "Users can manage their favorites" ON favorites
    FOR ALL USING (auth.uid() = user_id);

-- Messages: participants only
CREATE POLICY "Users can read their messages" ON messages
    FOR SELECT USING (auth.uid() = sender_id OR auth.uid() = recipient_id);

CREATE POLICY "Users can send messages" ON messages
    FOR INSERT WITH CHECK (auth.uid() = sender_id);

-- Profiles: anyone can read, users can update own
CREATE POLICY "Profiles are viewable" ON profiles
    FOR SELECT USING (TRUE);

CREATE POLICY "Users can update own profile" ON profiles
    FOR UPDATE USING (auth.uid() = id);

-- =============================================================================
-- FUNCTIONS
-- =============================================================================

-- Auto-update timestamps
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER businesses_updated_at
    BEFORE UPDATE ON businesses
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER listings_updated_at
    BEFORE UPDATE ON listings
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER reviews_updated_at
    BEFORE UPDATE ON reviews
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Update business rating when reviews change
CREATE OR REPLACE FUNCTION update_business_rating()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE businesses
    SET rating = (
        SELECT COALESCE(AVG(rating), 0)
        FROM reviews
        WHERE business_id = COALESCE(NEW.business_id, OLD.business_id)
        AND is_visible = TRUE
    ),
    review_count = (
        SELECT COUNT(*)
        FROM reviews
        WHERE business_id = COALESCE(NEW.business_id, OLD.business_id)
        AND is_visible = TRUE
    )
    WHERE id = COALESCE(NEW.business_id, OLD.business_id);
    
    RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER reviews_update_rating
    AFTER INSERT OR UPDATE OR DELETE ON reviews
    FOR EACH ROW EXECUTE FUNCTION update_business_rating();

-- Increment listing views (RPC function)
CREATE OR REPLACE FUNCTION increment_listing_views(listing_uuid UUID)
RETURNS VOID AS $$
BEGIN
    UPDATE listings SET views = views + 1 WHERE id = listing_uuid;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Search nearby businesses (PostGIS)
CREATE OR REPLACE FUNCTION nearby_businesses(
    lat DOUBLE PRECISION,
    lng DOUBLE PRECISION,
    radius_miles DOUBLE PRECISION DEFAULT 10,
    category TEXT DEFAULT NULL
)
RETURNS SETOF businesses AS $$
BEGIN
    RETURN QUERY
    SELECT b.*
    FROM businesses b
    WHERE b.is_active = TRUE
    AND (category IS NULL OR b.business_type = category)
    AND ST_DWithin(
        b.location,
        ST_SetSRID(ST_MakePoint(lng, lat), 4326)::geography,
        radius_miles * 1609.34 -- Convert miles to meters
    )
    ORDER BY b.location <-> ST_SetSRID(ST_MakePoint(lng, lat), 4326)::geography;
END;
$$ LANGUAGE plpgsql;

-- Search nearby listings
CREATE OR REPLACE FUNCTION nearby_listings(
    lat DOUBLE PRECISION,
    lng DOUBLE PRECISION,
    radius_miles DOUBLE PRECISION DEFAULT 10,
    category TEXT DEFAULT NULL
)
RETURNS SETOF listings AS $$
BEGIN
    RETURN QUERY
    SELECT l.*
    FROM listings l
    WHERE l.status = 'active'
    AND (category IS NULL OR l.category = category)
    AND ST_DWithin(
        l.location,
        ST_SetSRID(ST_MakePoint(lng, lat), 4326)::geography,
        radius_miles * 1609.34
    )
    ORDER BY l.location <-> ST_SetSRID(ST_MakePoint(lng, lat), 4326)::geography;
END;
$$ LANGUAGE plpgsql;

-- Auto-create profile on signup
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id)
    VALUES (NEW.id);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- =============================================================================
-- SEED DATA: Sample Business (Schmieddy's BBQ from preview)
-- =============================================================================
INSERT INTO businesses (
    business_name,
    slug,
    tagline,
    description,
    business_type,
    directory_category,
    city,
    state,
    neighborhood,
    phone,
    hours_of_operation,
    price_range,
    rating,
    review_count,
    verified_by_admin,
    featured,
    tags
) VALUES (
    'Schmieddy''s BBQ',
    'schmieddys-bbq',
    'Award-winning BBQ in the heart of Atlanta',
    'Slow-smoked brisket, ribs, and all the fixings. Family-owned since 2019.',
    'eats',
    'bbq',
    'Atlanta',
    'GA',
    'Midtown',
    '(404) 555-0123',
    '{"mon": "11am-9pm", "tue": "11am-9pm", "wed": "11am-9pm", "thu": "11am-9pm", "fri": "11am-10pm", "sat": "11am-10pm", "sun": "12pm-8pm"}'::jsonb,
    2,
    4.8,
    127,
    TRUE,
    TRUE,
    ARRAY['bbq', 'southern', 'brisket', 'ribs', 'family-friendly']
);

-- Sample listings
INSERT INTO listings (title, description, category, price, price_type, city, neighborhood) VALUES
('2019 Honda Civic - Low Miles', 'Clean title, one owner, 45k miles. Fully loaded EX trim with sunroof and leather.', 'vehicles', 18500, 'negotiable', 'Atlanta', 'Buckhead'),
('iPhone 14 Pro Max 256GB', 'Space Black, AppleCare+ until 2025. Includes original box and charger.', 'electronics', 850, 'fixed', 'Atlanta', 'Midtown'),
('Mid-Century Modern Sofa', 'Genuine walnut frame, new cushions. Perfect condition.', 'furniture', 1200, 'negotiable', 'Atlanta', 'Virginia Highland'),
('FREE Moving Boxes', 'About 20 boxes, various sizes. Must pick up today.', 'free', NULL, 'free', 'Atlanta', 'Decatur');
