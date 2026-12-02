/*
# Allow users to view profiles they referred

## Problem
The RLS policy on `profiles` only allowed users to SELECT their own profile.
When the dashboard queried for referred users (`referred_by = my_referral_code`),
RLS blocked all other users' profiles and returned 0 rows — the referral count
always showed 0 even though referrals existed in the database.

## Changes
- Adds a new SELECT policy on `profiles` that allows an authenticated user to
  read any profile whose `referred_by` matches the user's own `referral_code`.
- The user's `referral_code` is system-generated (not user-editable), so this
  only exposes profiles of people the user actually referred.
- Existing policies (own profile, admin all-access) are unchanged.

## Security
- New policy: "select_referred_profiles" — SELECT to authenticated, scoped to
  profiles where referred_by = the requesting user's own referral_code.
- No INSERT/UPDATE/DELETE changes.
*/

DROP POLICY IF EXISTS "select_referred_profiles" ON profiles;

CREATE POLICY "select_referred_profiles"
ON profiles FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM profiles p
    WHERE p.id = auth.uid()
    AND p.referral_code = profiles.referred_by
  )
);
