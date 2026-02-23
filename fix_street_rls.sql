-- Drop existing policies for streets and houses
DROP POLICY IF EXISTS "Admins can manage streets" ON streets;
DROP POLICY IF EXISTS "Admins can manage houses" ON houses;
DROP POLICY IF EXISTS "Public can view active streets" ON streets;
DROP POLICY IF EXISTS "Public can view active houses" ON houses;

-- Re-create Public Read Policies (Allow everyone to read)
CREATE POLICY "Public can view streets" ON streets FOR SELECT
USING (true);

CREATE POLICY "Public can view houses" ON houses FOR SELECT
USING (true);

-- Re-create Admin Write Policies using is_admin() function
-- This avoids recursion and ensures we use the safe check
CREATE POLICY "Admins can insert streets" ON streets FOR INSERT
WITH CHECK (is_admin());

CREATE POLICY "Admins can update streets" ON streets FOR UPDATE
USING (is_admin());

CREATE POLICY "Admins can delete streets" ON streets FOR DELETE
USING (is_admin());

-- Same for Houses
CREATE POLICY "Admins can insert houses" ON houses FOR INSERT
WITH CHECK (is_admin());

CREATE POLICY "Admins can update houses" ON houses FOR UPDATE
USING (is_admin());

CREATE POLICY "Admins can delete houses" ON houses FOR DELETE
USING (is_admin());
