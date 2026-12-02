/*
# Add deposits table

1. New Tables
- `deposits`
  - `id` (uuid, primary key)
  - `user_id` (uuid, not null, references auth.users, defaults to the authenticated user)
  - `amount` (numeric, not null) - amount the user paid or intends to pay
  - `reference` (text, nullable) - Orange Money transaction reference entered by the user
  - `status` (text, not null, default 'pending') - pending | approved | rejected
  - `created_at` (timestamp)

2. Security
- Enable RLS on `deposits`.
- Grant SELECT, INSERT on `deposits` to `authenticated` (users only ever create and view their own deposits; only admins, via service role or the admin panel, change status).
- Owner-scoped policies: users can read and insert only their own deposit rows. No update/delete for users, so status can only be changed server-side/admin side.
- Realtime is enabled separately via alter publication if needed.

3. Notes
- Mirrors the existing `withdrawals` table pattern: user submits a pending record, admin reviews it in the Admin Panel.
- `user_id` defaults to auth.uid() so frontend inserts can omit it.
*/

CREATE TABLE IF NOT EXISTS deposits (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  amount numeric NOT NULL,
  reference text,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE deposits ENABLE ROW LEVEL SECURITY;

GRANT SELECT, INSERT ON deposits TO authenticated;

DROP POLICY IF EXISTS "select_own_deposits" ON deposits;
CREATE POLICY "select_own_deposits" ON deposits
FOR SELECT TO authenticated
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "insert_own_deposits" ON deposits;
CREATE POLICY "insert_own_deposits" ON deposits
FOR INSERT TO authenticated
WITH CHECK (auth.uid() = user_id);