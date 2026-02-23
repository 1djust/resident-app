-- Add email and phone columns to profiles table
ALTER TABLE public.profiles 
ADD COLUMN IF NOT EXISTS email TEXT,
ADD COLUMN IF NOT EXISTS phone TEXT;

-- Refresh the schema cache (optional, mostly automatic but good to know)
NOTIFY pgrst, 'reload config';
