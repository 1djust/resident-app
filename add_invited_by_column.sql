-- Add 'invited_by' column to profiles table if it doesn't exist
ALTER TABLE public.profiles 
ADD COLUMN IF NOT EXISTS invited_by UUID REFERENCES auth.users(id);

-- Add email column if it doesn't exist (useful for displaying invitee email)
ALTER TABLE public.profiles
ADD COLUMN IF NOT EXISTS email TEXT;
