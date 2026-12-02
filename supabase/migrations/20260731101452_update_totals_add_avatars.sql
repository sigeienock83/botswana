/*
# Update package totals, add profile photos

## Changes

### 1. Package total_savings corrected
- total_savings now = daily_amount * duration_days (the deposit is NOT included)
- The "30-day total" shown to users is the sum of their daily saves only
- The seed deposit is a separate one-time payment, not part of the monthly total

### 2. Profile photos (avatars)
- Added avatar_url column to profiles (text, nullable)
- Created public 'avatars' storage bucket
- Storage policies: anyone can read avatars, users can upload/update/delete only their own

### 3. Referral codes
- No schema change; uniqueness enforced by existing UNIQUE constraint on profiles.referral_code
*/

-- Add avatar_url to profiles
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS avatar_url text;

-- Update total_savings to daily_amount * duration_days (deposit excluded)
UPDATE packages SET total_savings = daily_amount * duration_days;

-- Create avatars storage bucket (public read)
INSERT INTO storage.buckets (id, name, public)
VALUES ('avatars', 'avatars', true)
ON CONFLICT DO NOTHING;

-- Storage policies for avatars bucket
DROP POLICY IF EXISTS "avatar_public_read" ON storage.objects;
CREATE POLICY "avatar_public_read"
ON storage.objects FOR SELECT
TO public
USING (bucket_id = 'avatars');

DROP POLICY IF EXISTS "avatar_upload_own" ON storage.objects;
CREATE POLICY "avatar_upload_own"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'avatars' AND name LIKE auth.uid()::text || '/%');

DROP POLICY IF EXISTS "avatar_update_own" ON storage.objects;
CREATE POLICY "avatar_update_own"
ON storage.objects FOR UPDATE
TO authenticated
USING (bucket_id = 'avatars' AND name LIKE auth.uid()::text || '/%')
WITH CHECK (bucket_id = 'avatars' AND name LIKE auth.uid()::text || '/%');

DROP POLICY IF EXISTS "avatar_delete_own" ON storage.objects;
CREATE POLICY "avatar_delete_own"
ON storage.objects FOR DELETE
TO authenticated
USING (bucket_id = 'avatars' AND name LIKE auth.uid()::text || '/%');
