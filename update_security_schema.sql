-- 1. Create Checkpoints Table
CREATE TABLE IF NOT EXISTS checkpoints (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name TEXT NOT NULL,
    location TEXT NOT NULL,
    status TEXT DEFAULT 'secure', -- 'secure', 'alert', 'patrol_needed'
    last_check TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Create Patrols Table (for tracking active/completed patrols)
CREATE TABLE IF NOT EXISTS patrols (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    guard_id UUID REFERENCES auth.users(id), -- Link to user if available
    status TEXT DEFAULT 'in_progress', -- 'in_progress', 'completed'
    started_at TIMESTAMPTZ DEFAULT NOW(),
    ended_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Enable RLS
ALTER TABLE checkpoints ENABLE ROW LEVEL SECURITY;
ALTER TABLE patrols ENABLE ROW LEVEL SECURITY;

-- 4. Create Policies (Drop first to avoid conflicts)
-- Checkpoints: Public read (or authenticated), Admin/Guard write
DROP POLICY IF EXISTS "Everyone can view checkpoints" ON checkpoints;
CREATE POLICY "Everyone can view checkpoints" ON checkpoints FOR SELECT
    USING (true);

DROP POLICY IF EXISTS "Admins and Guards can manage checkpoints" ON checkpoints;
CREATE POLICY "Admins and Guards can manage checkpoints" ON checkpoints FOR ALL
    USING (auth.role() = 'authenticated'); -- Simplified for now, can be restricted by role later

-- Patrols: Public read (or authenticated), Admin/Guard write
DROP POLICY IF EXISTS "Everyone can view patrols" ON patrols;
CREATE POLICY "Everyone can view patrols" ON patrols FOR SELECT
    USING (true);

DROP POLICY IF EXISTS "Admins and Guards can manage patrols" ON patrols;
CREATE POLICY "Admins and Guards can manage patrols" ON patrols FOR ALL
    USING (auth.role() = 'authenticated');

-- 5. Seed Data (Optional - Insert only if empty)
INSERT INTO checkpoints (name, location, status, last_check)
SELECT 'Main Gate', 'Entrance A', 'secure', NOW() - INTERVAL '30 minutes'
WHERE NOT EXISTS (SELECT 1 FROM checkpoints);

INSERT INTO checkpoints (name, location, status, last_check)
SELECT 'Perimeter West', 'West Fence', 'secure', NOW() - INTERVAL '1 hour'
WHERE NOT EXISTS (SELECT 1 FROM checkpoints);

INSERT INTO checkpoints (name, location, status, last_check)
SELECT 'Pool Area', 'Recreation Center', 'patrol_needed', NOW() - INTERVAL '4 hours'
WHERE NOT EXISTS (SELECT 1 FROM checkpoints);

INSERT INTO patrols (status, started_at)
SELECT 'in_progress', NOW() - INTERVAL '2 hours'
WHERE NOT EXISTS (SELECT 1 FROM patrols);

-- Refresh schema cache
NOTIFY pgrst, 'reload config';
