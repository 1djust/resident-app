-- Create Streets Table
CREATE TABLE IF NOT EXISTS streets (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name TEXT NOT NULL,
    type TEXT NOT NULL, -- e.g., 'Close', 'Road', 'Street'
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    CONSTRAINT unique_street_name_type UNIQUE (name, type)
);

-- Create Houses Table
CREATE TABLE IF NOT EXISTS houses (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    street_id UUID NOT NULL REFERENCES streets(id) ON DELETE CASCADE,
    house_number TEXT NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    CONSTRAINT unique_house_on_street UNIQUE (street_id, house_number)
);

-- Enable Row Level Security
ALTER TABLE streets ENABLE ROW LEVEL SECURITY;
ALTER TABLE houses ENABLE ROW LEVEL SECURITY;

-- Create Policies (Adjust based on your Auth setup)
-- Allow read access to everyone (public/anon) for active records
CREATE POLICY "Public can view active streets" ON streets FOR SELECT
    USING (is_active = true OR auth.role() = 'authenticated'); -- Or restrict to 'authenticated' if public access is not desired

CREATE POLICY "Public can view active houses" ON houses FOR SELECT
    USING (is_active = true OR auth.role() = 'authenticated');

-- Allow comprehensive access to Admins (assuming proper RLS or service role usage)
-- Example policy for authenticated users (adjust roles as needed)
CREATE POLICY "Admins can manage streets" ON streets FOR ALL
    USING (auth.uid() IN (SELECT id FROM profiles WHERE role IN ('property_manager', 'admin')));

CREATE POLICY "Admins can manage houses" ON houses FOR ALL
    USING (auth.uid() IN (SELECT id FROM profiles WHERE role IN ('property_manager', 'admin')));
