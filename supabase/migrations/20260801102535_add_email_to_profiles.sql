-- Add email column to profiles so admin can see user emails
-- (email lives in auth.users which is not queryable by the anon client)
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS email text;

-- Backfill from auth.users
UPDATE profiles p
SET email = au.email
FROM auth.users au
WHERE p.id = au.id AND p.email IS NULL;