import { supabase } from '../lib/supabase';
import type { Wishlist, ProductWithRelations } from '../types/database.types';

export const wishlistService = {
  /**
   * Retrieves wishlist items for a specific user with joined product details
   */
  async getWishlist(userId: string): Promise<{ productIds: string[]; items: ProductWithRelations[] }> {
    try {
      const { data, error } = await supabase
        .from('wishlist')
        .select(
          `
          *,
          products (
            *,
            product_images (*),
            categories (*),
            profiles:shopper_id (
              id,
              full_name,
              avatar_url,
              phone,
              trust_score,
              shopper_profiles (
                business_name,
                store_name,
                verification_status
              )
            )
          )
        `
        )
        .eq('user_id', userId)
        .order('created_at', { ascending: false });

      if (error) throw error;

      const productIds: string[] = [];
      const items: ProductWithRelations[] = [];

      data?.forEach((row: any) => {
        if (row.product_id) {
          productIds.push(row.product_id);
        }
        if (row.products) {
          items.push(row.products as ProductWithRelations);
        }
      });

      return { productIds, items };
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error('Error in wishlistService.getWishlist:', err);
      return { productIds: [], items: [] };
    }
  },

  /**
   * Fast check to see if a product is in a user's wishlist
   */
  async isWishlisted(userId: string, productId: string): Promise<boolean> {
    try {
      const { data, error } = await supabase
        .from('wishlist')
        .select('id')
        .eq('user_id', userId)
        .eq('product_id', productId)
        .maybeSingle();

      if (error) throw error;
      return !!data;
    } catch {
      return false;
    }
  },

  /**
   * Idempotent toggle wishlist entry (adds if missing, removes if present)
   */
  async toggleWishlist(userId: string, productId: string): Promise<{ isWishlisted: boolean }> {
    try {
      const { data: existing, error: checkError } = await supabase
        .from('wishlist')
        .select('id')
        .eq('user_id', userId)
        .eq('product_id', productId)
        .maybeSingle();

      if (checkError) throw checkError;

      if (existing) {
        const { error: deleteError } = await supabase
          .from('wishlist')
          .delete()
          .eq('id', existing.id);

        if (deleteError) throw deleteError;
        return { isWishlisted: false };
      } else {
        const { error: insertError } = await supabase.from('wishlist').insert({
          user_id: userId,
          product_id: productId,
        });

        if (insertError) throw insertError;
        return { isWishlisted: true };
      }
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error('Error in wishlistService.toggleWishlist:', err);
      throw err;
    }
  },
};
