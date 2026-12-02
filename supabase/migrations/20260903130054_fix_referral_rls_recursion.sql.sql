-- Function to check if the current user is the referrer of a given profile
-- SECURITY DEFINER bypasses RLS to avoid recursion in the select_referred_profiles policy
CREATE OR REPLACE FUNCTION public.is_referrer(target_referred_by text)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM profiles p
    WHERE p.id = auth.uid() AND p.referral_code = target_referred_by
  );
$$;

GRANT EXECUTE ON FUNCTION public.is_referrer(text) TO authenticated;

-- Replace the recursive policy with one that uses the SECURITY DEFINER function
DROP POLICY IF EXISTS select_referred_profiles ON public.profiles;
CREATE POLICY select_referred_profiles ON public.profiles
  FOR SELECT TO authenticated
  USING (is_referrer(profiles.referred_by));
