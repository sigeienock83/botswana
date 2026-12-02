/*
# Fix infinite recursion in RLS policies

## Problem
Multiple RLS policies check admin status with:
  EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
On the profiles table itself (admin_select_profiles), this causes infinite recursion:
evaluating the SELECT policy on profiles runs a SELECT on profiles, which re-triggers
the policy, looping forever. The database returns a 500 error
("infinite recursion detected in policy for relation profiles"), which breaks
login, messages, admin panel, and any query that joins to profiles.

## Fix
1. Create a SECURITY DEFINER function is_admin() that reads the caller's role
   from profiles while bypassing RLS (owned by postgres, no policy applies
   inside the function). This breaks the recursion.
2. Replace every admin-check subquery in all policies across all tables with
   a call to is_admin().
3. Recreate the affected policies (drop + create) with the new predicate.

## Security
- is_admin() is SECURITY DEFINER, owned by postgres. It performs a read-only
  lookup of a single row by id = auth.uid() and returns a boolean. It cannot
  be used to read arbitrary profile data and exposes only whether the caller
  is an admin.
- No table structure or column changes. No data is modified or deleted.
*/

-- 1. Helper function: is_admin()
-- SECURITY DEFINER runs with the function owner's (postgres) privileges,
-- so the inner SELECT bypasses RLS and does NOT recurse.
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM profiles
    WHERE id = auth.uid() AND role = 'admin'
  );
$$;

REVOKE ALL ON FUNCTION public.is_admin() FROM public;
GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated;

-- 2. profiles policies (replace recursive admin check)
DROP POLICY IF EXISTS "select_own_profile" ON profiles;
CREATE POLICY "select_own_profile" ON profiles FOR SELECT
  TO authenticated USING (auth.uid() = id OR public.is_admin());

DROP POLICY IF EXISTS "admin_select_profiles" ON profiles;
-- now folded into select_own_profile above; no separate admin policy needed

DROP POLICY IF EXISTS "insert_own_profile" ON profiles;
CREATE POLICY "insert_own_profile" ON profiles FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "update_own_profile" ON profiles;
CREATE POLICY "update_own_profile" ON profiles FOR UPDATE
  TO authenticated USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "delete_own_profile" ON profiles;
CREATE POLICY "delete_own_profile" ON profiles FOR DELETE
  TO authenticated USING (auth.uid() = id);

-- 3. packages policies
DROP POLICY IF EXISTS "select_packages" ON packages;
CREATE POLICY "select_packages" ON packages FOR SELECT
  TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "insert_packages" ON packages;
CREATE POLICY "insert_packages" ON packages FOR INSERT
  TO authenticated WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "update_packages" ON packages;
CREATE POLICY "update_packages" ON packages FOR UPDATE
  TO authenticated USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "delete_packages" ON packages;
CREATE POLICY "delete_packages" ON packages FOR DELETE
  TO authenticated USING (public.is_admin());

-- 4. bookings policies
DROP POLICY IF EXISTS "select_own_bookings" ON bookings;
CREATE POLICY "select_own_bookings" ON bookings FOR SELECT
  TO authenticated USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "insert_own_bookings" ON bookings;
CREATE POLICY "insert_own_bookings" ON bookings FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_bookings" ON bookings;
CREATE POLICY "update_own_bookings" ON bookings FOR UPDATE
  TO authenticated USING (auth.uid() = user_id OR public.is_admin())
  WITH CHECK (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "delete_own_bookings" ON bookings;
CREATE POLICY "delete_own_bookings" ON bookings FOR DELETE
  TO authenticated USING (auth.uid() = user_id);

-- 5. savings_plans policies
DROP POLICY IF EXISTS "select_own_plans" ON savings_plans;
CREATE POLICY "select_own_plans" ON savings_plans FOR SELECT
  TO authenticated USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "insert_own_plans" ON savings_plans;
CREATE POLICY "insert_own_plans" ON savings_plans FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "update_own_plans" ON savings_plans;
CREATE POLICY "update_own_plans" ON savings_plans FOR UPDATE
  TO authenticated USING (auth.uid() = user_id OR public.is_admin())
  WITH CHECK (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "delete_own_plans" ON savings_plans;
CREATE POLICY "delete_own_plans" ON savings_plans FOR DELETE
  TO authenticated USING (auth.uid() = user_id);

-- 6. daily_saves policies
DROP POLICY IF EXISTS "select_own_daily_saves" ON daily_saves;
CREATE POLICY "select_own_daily_saves" ON daily_saves FOR SELECT
  TO authenticated USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "insert_own_daily_saves" ON daily_saves;
CREATE POLICY "insert_own_daily_saves" ON daily_saves FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "update_own_daily_saves" ON daily_saves;
CREATE POLICY "update_own_daily_saves" ON daily_saves FOR UPDATE
  TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_daily_saves" ON daily_saves;
CREATE POLICY "delete_own_daily_saves" ON daily_saves FOR DELETE
  TO authenticated USING (auth.uid() = user_id);

-- 7. messages policies
DROP POLICY IF EXISTS "select_messages" ON messages;
CREATE POLICY "select_messages" ON messages FOR SELECT
  TO authenticated USING (
    auth.uid() = sender_id
    OR auth.uid() = receiver_id
    OR public.is_admin()
  );

DROP POLICY IF EXISTS "insert_messages" ON messages;
CREATE POLICY "insert_messages" ON messages FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = sender_id);

DROP POLICY IF EXISTS "update_messages" ON messages;
CREATE POLICY "update_messages" ON messages FOR UPDATE
  TO authenticated USING (auth.uid() = receiver_id OR public.is_admin())
  WITH CHECK (auth.uid() = receiver_id OR public.is_admin());

DROP POLICY IF EXISTS "delete_messages" ON messages;
CREATE POLICY "delete_messages" ON messages FOR DELETE
  TO authenticated USING (auth.uid() = sender_id);

-- 8. referral_bonuses policies
DROP POLICY IF EXISTS "select_own_referral_bonuses" ON referral_bonuses;
CREATE POLICY "select_own_referral_bonuses" ON referral_bonuses FOR SELECT
  TO authenticated USING (auth.uid() = referrer_id OR public.is_admin());

DROP POLICY IF EXISTS "insert_referral_bonuses" ON referral_bonuses;
CREATE POLICY "insert_referral_bonuses" ON referral_bonuses FOR INSERT
  TO authenticated WITH CHECK (public.is_admin() OR auth.uid() = referrer_id);

DROP POLICY IF EXISTS "update_referral_bonuses" ON referral_bonuses;
CREATE POLICY "update_referral_bonuses" ON referral_bonuses FOR UPDATE
  TO authenticated USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "delete_referral_bonuses" ON referral_bonuses;
CREATE POLICY "delete_referral_bonuses" ON referral_bonuses FOR DELETE
  TO authenticated USING (public.is_admin());

-- 9. withdrawals policies
DROP POLICY IF EXISTS "select_own_withdrawals" ON withdrawals;
CREATE POLICY "select_own_withdrawals" ON withdrawals FOR SELECT
  TO authenticated USING (auth.uid() = user_id OR public.is_admin());

DROP POLICY IF EXISTS "insert_own_withdrawals" ON withdrawals;
CREATE POLICY "insert_own_withdrawals" ON withdrawals FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_withdrawals" ON withdrawals;
CREATE POLICY "update_own_withdrawals" ON withdrawals FOR UPDATE
  TO authenticated USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "delete_own_withdrawals" ON withdrawals;
CREATE POLICY "delete_own_withdrawals" ON withdrawals FOR DELETE
  TO authenticated USING (auth.uid() = user_id);
