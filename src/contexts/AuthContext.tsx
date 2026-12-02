import { createContext, useContext, useEffect, useState, ReactNode } from 'react';
import { User, Session } from '@supabase/supabase-js';
import { supabase, Profile } from '@/lib/supabase';

type AuthContextType = {
  user: User | null;
  session: Session | null;
  profile: Profile | null;
  loading: boolean;
  signIn: (email: string, password: string) => Promise<{ error: Error | null; profile: Profile | null }>;
  signUp: (data: SignUpData) => Promise<{ error: Error | null }>;
  signOut: () => void;
  refreshProfile: () => Promise<void>;
};

type SignUpData = {
  email: string;
  password: string;
  full_name: string;
  phone: string;
  referred_by?: string;
};

const AuthContext = createContext<AuthContextType | null>(null);

async function generateUniqueReferralCode(name: string): Promise<string> {
  const prefix = (name.replace(/\s+/g, '').substring(0, 3).toUpperCase()) || 'USR';
  for (let i = 0; i < 10; i++) {
    const suffix = Math.random().toString(36).substring(2, 8).toUpperCase();
    const code = `${prefix}${suffix}`;
    const { data } = await supabase
      .from('profiles')
      .select('id')
      .eq('referral_code', code)
      .maybeSingle();
    if (!data) return code;
  }
  return `${prefix}${Math.random().toString(36).substring(2, 10).toUpperCase()}`;
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<User | null>(null);
  const [session, setSession] = useState<Session | null>(null);
  const [profile, setProfile] = useState<Profile | null>(null);
  const [loading, setLoading] = useState(true);

  async function loadProfile(userId: string) {
    const { data } = await supabase
      .from('profiles')
      .select('*')
      .eq('id', userId)
      .maybeSingle();
    if (data) setProfile(data as Profile);
  }

  useEffect(() => {
    supabase.auth.getSession().then(({ data: { session } }) => {
      setSession(session);
      setUser(session?.user ?? null);
      if (session?.user) {
        (async () => {
          await loadProfile(session.user.id);
          setLoading(false);
        })();
      } else {
        setLoading(false);
      }
    });

    const { data: { subscription } } = supabase.auth.onAuthStateChange((_event, session) => {
      setSession(session);
      setUser(session?.user ?? null);
      if (session?.user) {
        setLoading(true);
        setTimeout(() => {
          loadProfile(session.user.id).then(() => setLoading(false));
        }, 0);
      } else {
        setProfile(null);
        setLoading(false);
      }
    });

    return () => subscription.unsubscribe();
  }, []);

  async function signIn(email: string, password: string): Promise<{ error: Error | null; profile: Profile | null }> {
    const { error } = await supabase.auth.signInWithPassword({ email, password });
    if (error) return { error: error as Error | null, profile: null };
    const { data: { user } } = await supabase.auth.getUser();
    let loadedProfile: Profile | null = null;
    if (user) {
      const { data } = await supabase
        .from('profiles')
        .select('*')
        .eq('id', user.id)
        .maybeSingle();
      loadedProfile = (data as Profile) ?? null;
      if (loadedProfile) setProfile(loadedProfile);
      setUser(user);
      const { data: { session } } = await supabase.auth.getSession();
      setSession(session);
      setLoading(false);
    }
    return { error: null, profile: loadedProfile };
  }

  async function signUp({ email, password, full_name, phone, referred_by }: SignUpData) {
    const { data, error } = await supabase.auth.signUp({ email, password });
    if (error) return { error: error as Error };

    if (data.user) {
      const referral_code = await generateUniqueReferralCode(full_name);
      const { error: profileError } = await supabase.from('profiles').insert({
        id: data.user.id,
        email,
        full_name,
        phone,
        referral_code,
        referred_by: referred_by ? referred_by.trim().toUpperCase() : null,
        role: 'user',
      });
      if (profileError) return { error: profileError as Error };
    }
    return { error: null };
  }

  function signOut() {
    supabase.auth.signOut({ scope: 'local' }).catch(() => {});
    setUser(null);
    setSession(null);
    setProfile(null);
  }

  async function refreshProfile() {
    if (user) await loadProfile(user.id);
  }

  return (
    <AuthContext.Provider value={{ user, session, profile, loading, signIn, signUp, signOut, refreshProfile }}>
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used within AuthProvider');
  return ctx;
}
