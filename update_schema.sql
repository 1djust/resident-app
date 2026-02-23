-- Add house_id to profiles table
ALTER TABLE profiles 
ADD COLUMN IF NOT EXISTS house_id UUID REFERENCES houses(id) ON DELETE SET NULL;

-- Enable RLS for this column if needed (usually covered by existing policies)
-- But we might need to update policies if we want to restrict based on house.
-- For now, existing policies on 'profiles' should cover it.
