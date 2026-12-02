/*
# Allow users to read admin profiles for messaging

## Purpose
Regular users need to see the admin's profile (name, avatar) to start
a conversation in the Messages page. The existing `select_own_profile`
policy only allows reading your own row or being an admin, so the
admin-profile lookup query returns empty and the chat UI never shows
a typing section.

## Changes
1. New RLS SELECT policy on `profiles`:
   - Name: `select_admin_profiles`
   - Allows any authenticated user to SELECT rows where `role = 'admin'`
   - This is read-only and scoped to admin rows only — users still
     cannot see other non-admin users' profiles (the existing
     `select_referred_profiles` policy handles referred-user visibility).

## Security
- No new write permissions added.
- Only admin role rows are exposed to all authenticated users.
- Non-admin profiles remain protected by the existing ownership-based policy.
*/

DROP POLICY IF EXISTS "select_admin_profiles" ON profiles;

CREATE POLICY "select_admin_profiles"
ON profiles FOR SELECT
TO authenticated
USING (role = 'admin');
