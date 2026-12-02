import { createClient } from '@supabase/supabase-js';

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL as string;
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_ANON_KEY as string;

export const supabase = createClient(supabaseUrl, supabaseAnonKey);

export type Profile = {
  id: string;
  full_name: string;
  phone: string;
  email: string | null;
  avatar_url: string | null;
  referral_code: string;
  referred_by: string | null;
  role: 'user' | 'admin';
  created_at: string;
};

export type Package = {
  id: string;
  name: string;
  deposit: number;
  daily_amount: number;
  duration_days: number;
  total_savings: number;
  referral_bonus: number;
  sort_order: number;
};

export type Booking = {
  id: string;
  user_id: string;
  package_id: string;
  status: 'pending' | 'approved' | 'rejected';
  full_name: string;
  phone: string;
  email: string;
  payment_mode: string;
  created_at: string;
  packages?: Package;
  profiles?: Profile;
};

export type SavingsPlan = {
  id: string;
  user_id: string;
  package_id: string;
  booking_id: string;
  start_date: string;
  current_day: number;
  total_saved: number;
  status: 'active' | 'completed';
  created_at: string;
  packages?: Package;
};

export type DailySave = {
  id: string;
  savings_plan_id: string;
  user_id: string;
  day_number: number;
  amount: number;
  saved_at: string;
};

export type Message = {
  id: string;
  sender_id: string;
  receiver_id: string | null;
  content: string;
  read: boolean;
  created_at: string;
  sender?: Profile;
  receiver?: Profile;
};

export type ReferralBonus = {
  id: string;
  referrer_id: string;
  referred_id: string;
  booking_id: string;
  amount: number;
  status: 'pending' | 'paid';
  created_at: string;
  referred?: Profile;
};

export type Deposit = {
  id: string;
  user_id: string;
  amount: number;
  reference: string | null;
  status: 'pending' | 'approved' | 'rejected';
  created_at: string;
};

export type Withdrawal = {
  id: string;
  user_id: string;
  amount: number;
  status: 'pending' | 'approved' | 'rejected';
  created_at: string;
};
