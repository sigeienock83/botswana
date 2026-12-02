
/*
# ReapBW Initial Schema

## Overview
Full schema for the ReapBW Botswana savings website.

## New Tables

### profiles
Extends auth.users with extra user data:
- id (uuid, primary key, references auth.users)
- full_name (text)
- phone (text) - Orange Money number
- referral_code (text, unique) - auto-generated code
- referred_by (text) - partial referral code of referrer
- role (text) - 'user' or 'admin'
- created_at (timestamptz)

### packages
The 5 savings plans:
- id (uuid, primary key)
- name (text)
- deposit (numeric) - seed deposit amount
- daily_amount (numeric) - daily saving amount
- duration_days (int) - 30 days
- total_savings (numeric) - deposit + (daily * days)
- referral_bonus (numeric) - bonus paid to referrer

### bookings
Package booking requests (pending/approved/rejected):
- id (uuid, primary key)
- user_id (uuid, references profiles)
- package_id (uuid, references packages)
- status (text) - pending/approved/rejected
- full_name, phone, email (text) - from booking form
- created_at (timestamptz)

### savings_plans
Active/completed savings plans (created when booking approved):
- id (uuid, primary key)
- user_id (uuid, references profiles)
- package_id (uuid, references packages)
- booking_id (uuid, references bookings)
- start_date (date)
- current_day (int) - days completed so far
- total_saved (numeric) - total saved so far
- status (text) - active/completed
- created_at (timestamptz)

### daily_saves
Records each daily save action:
- id (uuid, primary key)
- savings_plan_id (uuid, references savings_plans)
- user_id (uuid, references profiles)
- day_number (int)
- amount (numeric)
- saved_at (timestamptz)

### messages
Real-time messaging between users and admin (customer care):
- id (uuid, primary key)
- sender_id (uuid, references profiles)
- receiver_id (uuid, references profiles) - null means broadcast to admin
- content (text)
- read (boolean)
- created_at (timestamptz)

### referral_bonuses
Tracks referral bonuses:
- id (uuid, primary key)
- referrer_id (uuid, references profiles)
- referred_id (uuid, references profiles)
- booking_id (uuid, references bookings)
- amount (numeric)
- status (text) - pending/paid
- created_at (timestamptz)

### withdrawals
Withdrawal requests:
- id (uuid, primary key)
- user_id (uuid, references profiles)
- amount (numeric)
- status (text) - pending/approved/rejected
- created_at (timestamptz)

## Security
- RLS enabled on all tables
- Users can only access their own data
- Admin can access all data via service role
- Messages visible to both sender and receiver
*/

-- Profiles table
CREATE TABLE IF NOT EXISTS profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name text NOT NULL DEFAULT '',
  phone text NOT NULL DEFAULT '',
  referral_code text UNIQUE NOT NULL DEFAULT '',
  referred_by text DEFAULT NULL,
  role text NOT NULL DEFAULT 'user',
  created_at timestamptz DEFAULT now()
);

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_profile" ON profiles;
CREATE POLICY "select_own_profile" ON profiles FOR SELECT
  TO authenticated USING (auth.uid() = id);

DROP POLICY IF EXISTS "insert_own_profile" ON profiles;
CREATE POLICY "insert_own_profile" ON profiles FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "update_own_profile" ON profiles;
CREATE POLICY "update_own_profile" ON profiles FOR UPDATE
  TO authenticated USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "delete_own_profile" ON profiles;
CREATE POLICY "delete_own_profile" ON profiles FOR DELETE
  TO authenticated USING (auth.uid() = id);

-- Admin can read all profiles
DROP POLICY IF EXISTS "admin_select_profiles" ON profiles;
CREATE POLICY "admin_select_profiles" ON profiles FOR SELECT
  TO authenticated USING (
    EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
  );

-- Packages table (public read, admin write)
CREATE TABLE IF NOT EXISTS packages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  deposit numeric NOT NULL,
  daily_amount numeric NOT NULL,
  duration_days int NOT NULL DEFAULT 30,
  total_savings numeric NOT NULL,
  referral_bonus numeric NOT NULL DEFAULT 0,
  sort_order int NOT NULL DEFAULT 0,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE packages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_packages" ON packages;
CREATE POLICY "select_packages" ON packages FOR SELECT
  TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "insert_packages" ON packages;
CREATE POLICY "insert_packages" ON packages FOR INSERT
  TO authenticated WITH CHECK (
    EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
  );

DROP POLICY IF EXISTS "update_packages" ON packages;
CREATE POLICY "update_packages" ON packages FOR UPDATE
  TO authenticated USING (
    EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
  ) WITH CHECK (
    EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
  );

DROP POLICY IF EXISTS "delete_packages" ON packages;
CREATE POLICY "delete_packages" ON packages FOR DELETE
  TO authenticated USING (
    EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
  );

-- Bookings table
CREATE TABLE IF NOT EXISTS bookings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
  package_id uuid NOT NULL REFERENCES packages(id),
  status text NOT NULL DEFAULT 'pending',
  full_name text NOT NULL DEFAULT '',
  phone text NOT NULL DEFAULT '',
  email text NOT NULL DEFAULT '',
  payment_mode text NOT NULL DEFAULT 'orange_money',
  created_at timestamptz DEFAULT now()
);

ALTER TABLE bookings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_bookings" ON bookings;
CREATE POLICY "select_own_bookings" ON bookings FOR SELECT
  TO authenticated USING (auth.uid() = user_id OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'));

DROP POLICY IF EXISTS "insert_own_bookings" ON bookings;
CREATE POLICY "insert_own_bookings" ON bookings FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_bookings" ON bookings;
CREATE POLICY "update_own_bookings" ON bookings FOR UPDATE
  TO authenticated USING (auth.uid() = user_id OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'))
  WITH CHECK (auth.uid() = user_id OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'));

DROP POLICY IF EXISTS "delete_own_bookings" ON bookings;
CREATE POLICY "delete_own_bookings" ON bookings FOR DELETE
  TO authenticated USING (auth.uid() = user_id);

-- Savings Plans table
CREATE TABLE IF NOT EXISTS savings_plans (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
  package_id uuid NOT NULL REFERENCES packages(id),
  booking_id uuid NOT NULL REFERENCES bookings(id),
  start_date date NOT NULL DEFAULT CURRENT_DATE,
  current_day int NOT NULL DEFAULT 0,
  total_saved numeric NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'active',
  created_at timestamptz DEFAULT now()
);

ALTER TABLE savings_plans ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_plans" ON savings_plans;
CREATE POLICY "select_own_plans" ON savings_plans FOR SELECT
  TO authenticated USING (auth.uid() = user_id OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'));

DROP POLICY IF EXISTS "insert_own_plans" ON savings_plans;
CREATE POLICY "insert_own_plans" ON savings_plans FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'));

DROP POLICY IF EXISTS "update_own_plans" ON savings_plans;
CREATE POLICY "update_own_plans" ON savings_plans FOR UPDATE
  TO authenticated USING (auth.uid() = user_id OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'))
  WITH CHECK (auth.uid() = user_id OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'));

DROP POLICY IF EXISTS "delete_own_plans" ON savings_plans;
CREATE POLICY "delete_own_plans" ON savings_plans FOR DELETE
  TO authenticated USING (auth.uid() = user_id);

-- Daily Saves table
CREATE TABLE IF NOT EXISTS daily_saves (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  savings_plan_id uuid NOT NULL REFERENCES savings_plans(id) ON DELETE CASCADE,
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
  day_number int NOT NULL,
  amount numeric NOT NULL,
  saved_at timestamptz DEFAULT now()
);

ALTER TABLE daily_saves ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_daily_saves" ON daily_saves;
CREATE POLICY "select_own_daily_saves" ON daily_saves FOR SELECT
  TO authenticated USING (auth.uid() = user_id OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'));

DROP POLICY IF EXISTS "insert_own_daily_saves" ON daily_saves;
CREATE POLICY "insert_own_daily_saves" ON daily_saves FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'));

DROP POLICY IF EXISTS "update_own_daily_saves" ON daily_saves;
CREATE POLICY "update_own_daily_saves" ON daily_saves FOR UPDATE
  TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_daily_saves" ON daily_saves;
CREATE POLICY "delete_own_daily_saves" ON daily_saves FOR DELETE
  TO authenticated USING (auth.uid() = user_id);

-- Messages table
CREATE TABLE IF NOT EXISTS messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  sender_id uuid NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
  receiver_id uuid REFERENCES profiles(id) ON DELETE SET NULL,
  content text NOT NULL,
  read boolean NOT NULL DEFAULT false,
  created_at timestamptz DEFAULT now()
);

ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_messages" ON messages;
CREATE POLICY "select_messages" ON messages FOR SELECT
  TO authenticated USING (
    auth.uid() = sender_id
    OR auth.uid() = receiver_id
    OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
  );

DROP POLICY IF EXISTS "insert_messages" ON messages;
CREATE POLICY "insert_messages" ON messages FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = sender_id);

DROP POLICY IF EXISTS "update_messages" ON messages;
CREATE POLICY "update_messages" ON messages FOR UPDATE
  TO authenticated USING (
    auth.uid() = receiver_id
    OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
  ) WITH CHECK (
    auth.uid() = receiver_id
    OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
  );

DROP POLICY IF EXISTS "delete_messages" ON messages;
CREATE POLICY "delete_messages" ON messages FOR DELETE
  TO authenticated USING (auth.uid() = sender_id);

-- Referral Bonuses table
CREATE TABLE IF NOT EXISTS referral_bonuses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  referrer_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  referred_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  booking_id uuid NOT NULL REFERENCES bookings(id),
  amount numeric NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  created_at timestamptz DEFAULT now()
);

ALTER TABLE referral_bonuses ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_referral_bonuses" ON referral_bonuses;
CREATE POLICY "select_own_referral_bonuses" ON referral_bonuses FOR SELECT
  TO authenticated USING (auth.uid() = referrer_id OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'));

DROP POLICY IF EXISTS "insert_referral_bonuses" ON referral_bonuses;
CREATE POLICY "insert_referral_bonuses" ON referral_bonuses FOR INSERT
  TO authenticated WITH CHECK (EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin') OR auth.uid() = referrer_id);

DROP POLICY IF EXISTS "update_referral_bonuses" ON referral_bonuses;
CREATE POLICY "update_referral_bonuses" ON referral_bonuses FOR UPDATE
  TO authenticated USING (EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'))
  WITH CHECK (EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'));

DROP POLICY IF EXISTS "delete_referral_bonuses" ON referral_bonuses;
CREATE POLICY "delete_referral_bonuses" ON referral_bonuses FOR DELETE
  TO authenticated USING (EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'));

-- Withdrawals table
CREATE TABLE IF NOT EXISTS withdrawals (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
  amount numeric NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  created_at timestamptz DEFAULT now()
);

ALTER TABLE withdrawals ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_withdrawals" ON withdrawals;
CREATE POLICY "select_own_withdrawals" ON withdrawals FOR SELECT
  TO authenticated USING (auth.uid() = user_id OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'));

DROP POLICY IF EXISTS "insert_own_withdrawals" ON withdrawals;
CREATE POLICY "insert_own_withdrawals" ON withdrawals FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_withdrawals" ON withdrawals;
CREATE POLICY "update_own_withdrawals" ON withdrawals FOR UPDATE
  TO authenticated USING (EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'))
  WITH CHECK (EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role = 'admin'));

DROP POLICY IF EXISTS "delete_own_withdrawals" ON withdrawals;
CREATE POLICY "delete_own_withdrawals" ON withdrawals FOR DELETE
  TO authenticated USING (auth.uid() = user_id);

-- Insert the 5 packages
INSERT INTO packages (name, deposit, daily_amount, duration_days, total_savings, referral_bonus, sort_order)
VALUES
  ('P15 Daily Saver', 300, 15, 30, 750, 7, 1),
  ('P21 Daily Saver', 450, 21, 30, 1080, 8, 2),
  ('P28 Daily Saver', 650, 28, 30, 1490, 9, 3),
  ('P34 Daily Saver', 800, 34, 30, 1820, 11, 4),
  ('P42 Daily Saver', 1000, 42, 30, 2260, 15, 5)
ON CONFLICT DO NOTHING;

-- Enable realtime for messages
ALTER PUBLICATION supabase_realtime ADD TABLE messages;
ALTER PUBLICATION supabase_realtime ADD TABLE savings_plans;
ALTER PUBLICATION supabase_realtime ADD TABLE bookings;
