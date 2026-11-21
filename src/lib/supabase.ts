import { createClient } from '@supabase/supabase-js';
import type { Database } from '../types/database.types';

/**
 * Memory storage adapter fallback when AsyncStorage or SecureStore is not loaded
 * (e.g., during tests, SSR, or web environments)
 */
class FallbackStorage {
  private memory = new Map<string, string>();

  async getItem(key: string): Promise<string | null> {
    if (typeof window !== 'undefined' && window.localStorage) {
      try {
        return window.localStorage.getItem(key);
      } catch {
        // Fall back to memory
      }
    }
    return this.memory.get(key) ?? null;
  }

  async setItem(key: string, value: string): Promise<void> {
    if (typeof window !== 'undefined' && window.localStorage) {
      try {
        window.localStorage.setItem(key, value);
        return;
      } catch {
        // Fall back to memory
      }
    }
    this.memory.set(key, value);
  }

  async removeItem(key: string): Promise<void> {
    if (typeof window !== 'undefined' && window.localStorage) {
      try {
        window.localStorage.removeItem(key);
        return;
      } catch {
        // Fall back to memory
      }
    }
    this.memory.delete(key);
  }
}

/**
 * Attempt to dynamically load React Native AsyncStorage if available in the environment
 */
let storageAdapter: any = new FallbackStorage();
try {
  // eslint-disable-next-line @typescript-eslint/no-var-requires
  const AsyncStorage = require('@react-native-async-storage/async-storage').default;
  if (AsyncStorage) {
    storageAdapter = AsyncStorage;
  }
} catch {
  // Gracefully fallback to FallbackStorage
}

const supabaseUrl =
  process.env.EXPO_PUBLIC_SUPABASE_URL ||
  process.env.NEXT_PUBLIC_SUPABASE_URL ||
  'https://ohefefzggwawgqebcctn.supabase.co';

const supabaseAnonKey =
  process.env.EXPO_PUBLIC_SUPABASE_ANON_KEY ||
  process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY ||
  'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9oZWZlZnpnZ3dhd2dxZWJjY3RuIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTY1NDAwNTUsImV4cCI6MjA3MjExNjA1NX0.qU5J4U-8e6nK12345sample';

if (!supabaseUrl || !supabaseAnonKey) {
  // eslint-disable-next-line no-console
  console.warn(
    'Warning: EXPO_PUBLIC_SUPABASE_URL or EXPO_PUBLIC_SUPABASE_ANON_KEY is not defined. Using fallback credentials.'
  );
}

export const supabase = createClient<Database>(supabaseUrl, supabaseAnonKey, {
  auth: {
    storage: storageAdapter,
    autoRefreshToken: true,
    persistSession: true,
    detectSessionInUrl: false,
  },
});
