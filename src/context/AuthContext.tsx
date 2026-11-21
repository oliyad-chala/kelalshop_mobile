import React, { createContext, useContext, useEffect, useState, useMemo } from 'react';
import type { User, Session } from '@supabase/supabase-js';
import { supabase } from '../lib/supabase';
import type { Profile, ShopperProfile, UserRole } from '../types/database.types';

export interface AuthContextType {
  user: User | null;
  session: Session | null;
  profile: Profile | null;
  shopperProfile: ShopperProfile | null;
  isLoading: boolean;
  isAuthenticated: boolean;
  isShopper: boolean;
  isVerifiedShopper: boolean;
  signIn: (email: string, password: string) => Promise<{ error: Error | null }>;
  signUp: (
    email: string,
    password: string,
    fullName: string,
    phone?: string,
    role?: UserRole
  ) => Promise<{ error: Error | null }>;
  signOut: () => Promise<void>;
  updateProfile: (updates: Partial<Profile>) => Promise<{ error: Error | null }>;
  refreshProfile: () => Promise<void>;
}

const AuthContext = createContext<AuthContextType | undefined>(undefined);

export const AuthProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [user, setUser] = useState<User | null>(null);
  const [session, setSession] = useState<Session | null>(null);
  const [profile, setProfile] = useState<Profile | null>(null);
  const [shopperProfile, setShopperProfile] = useState<ShopperProfile | null>(null);
  const [isLoading, setIsLoading] = useState<boolean>(true);

  // Fetch complete profile and shopper details for user
  const fetchProfile = async (userId: string) => {
    try {
      const { data: profileData, error: pError } = await supabase
        .from('profiles')
        .select('*')
        .eq('id', userId)
        .maybeSingle();

      if (pError) throw pError;
      setProfile((profileData as Profile) || null);

      if (profileData && profileData.role === 'shopper') {
        const { data: sData } = await supabase
          .from('shopper_profiles')
          .select('*')
          .eq('id', userId)
          .maybeSingle();

        setShopperProfile((sData as ShopperProfile) || null);
      } else {
        setShopperProfile(null);
      }
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error('Error loading user profile:', err);
      setProfile(null);
      setShopperProfile(null);
    }
  };

  useEffect(() => {
    let isMounted = true;

    // 1. Initial session load
    supabase.auth.getSession().then(({ data: { session: currentSession } }) => {
      if (!isMounted) return;
      setSession(currentSession);
      setUser(currentSession?.user ?? null);
      if (currentSession?.user) {
        fetchProfile(currentSession.user.id).finally(() => {
          if (isMounted) setIsLoading(false);
        });
      } else {
        setIsLoading(false);
      }
    });

    // 2. Real-time auth state listener
    const {
      data: { subscription },
    } = supabase.auth.onAuthStateChange(async (_event, newSession) => {
      if (!isMounted) return;
      setSession(newSession);
      setUser(newSession?.user ?? null);

      if (newSession?.user) {
        await fetchProfile(newSession.user.id);
      } else {
        setProfile(null);
        setShopperProfile(null);
      }
      setIsLoading(false);
    });

    return () => {
      isMounted = false;
      subscription.unsubscribe();
    };
  }, []);

  const signIn = async (email: string, password: string) => {
    setIsLoading(true);
    try {
      const { error } = await supabase.auth.signInWithPassword({
        email: email.trim(),
        password,
      });
      return { error: error ? new Error(error.message) : null };
    } finally {
      setIsLoading(false);
    }
  };

  const signUp = async (
    email: string,
    password: string,
    fullName: string,
    phone?: string,
    role: UserRole = 'buyer'
  ) => {
    setIsLoading(true);
    try {
      const { data, error } = await supabase.auth.signUp({
        email: email.trim(),
        password,
        options: {
          data: {
            full_name: fullName.trim(),
            phone: phone?.trim() || null,
            role,
          },
        },
      });

      if (error) return { error: new Error(error.message) };

      if (data.user) {
        // Upsert into public.profiles
        const newProfile: Partial<Profile> & { id: string; full_name: string } = {
          id: data.user.id,
          full_name: fullName.trim(),
          phone: phone?.trim() || null,
          role,
          trust_score: 95,
        };

        await supabase.from('profiles').upsert(newProfile);

        if (role === 'shopper') {
          await supabase.from('shopper_profiles').upsert({
            id: data.user.id,
            verification_status: 'unverified',
            subscription_plan: 'free',
          });
        }

        await fetchProfile(data.user.id);
      }

      return { error: null };
    } catch (err: any) {
      return { error: err };
    } finally {
      setIsLoading(false);
    }
  };

  const signOut = async () => {
    setIsLoading(true);
    try {
      await supabase.auth.signOut();
      setUser(null);
      setSession(null);
      setProfile(null);
      setShopperProfile(null);
    } finally {
      setIsLoading(false);
    }
  };

  const updateProfile = async (updates: Partial<Profile>) => {
    if (!user) return { error: new Error('User not logged in') };
    try {
      const { error } = await supabase
        .from('profiles')
        .update(updates)
        .eq('id', user.id);

      if (error) throw error;
      await fetchProfile(user.id);
      return { error: null };
    } catch (err: any) {
      return { error: err };
    }
  };

  const refreshProfile = async () => {
    if (user) {
      await fetchProfile(user.id);
    }
  };

  const isAuthenticated = !!user;
  const isShopper = profile?.role === 'shopper';
  const isVerifiedShopper =
    isShopper && shopperProfile?.verification_status === 'verified';

  const value = useMemo(
    () => ({
      user,
      session,
      profile,
      shopperProfile,
      isLoading,
      isAuthenticated,
      isShopper,
      isVerifiedShopper,
      signIn,
      signUp,
      signOut,
      updateProfile,
      refreshProfile,
    }),
    [user, session, profile, shopperProfile, isLoading, isAuthenticated, isShopper, isVerifiedShopper]
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
};

export const useAuthContext = (): AuthContextType => {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error('useAuthContext must be used within an AuthProvider');
  }
  return context;
};
