import { supabase } from '../lib/supabase';
import type { Product, ProductWithRelations } from '../types/database.types';

export interface GetProductsParams {
  categoryId?: string | null;
  query?: string | null;
  page?: number;
  limit?: number;
}

/**
 * Checks whether a product has "Price on Call" pricing
 * Returns true if product.price <= 0 or product.attributes.price_type === 'on_call'
 */
export function isPriceOnCall(product: Product | ProductWithRelations | null | undefined): boolean {
  if (!product) return false;
  if (product.price <= 0) return true;
  if (product.attributes && product.attributes.price_type === 'on_call') return true;
  return false;
}

/**
 * Product Feed & Catalog Service
 */
export const productService = {
  /**
   * Retrieves paginated, filtered products with full relational tree
   */
  async getProducts({
    categoryId,
    query,
    page = 0,
    limit = 20,
  }: GetProductsParams = {}): Promise<{ data: ProductWithRelations[]; count: number | null }> {
    try {
      const from = page * limit;
      const to = from + limit - 1;

      let dbQuery = supabase
        .from('products')
        .select(
          `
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
        `,
          { count: 'exact' }
        )
        .eq('approval_status', 'approved')
        .eq('is_available', true)
        .order('created_at', { ascending: false })
        .range(from, to);

      if (categoryId) {
        dbQuery = dbQuery.eq('category_id', categoryId);
      }

      if (query && query.trim().length > 0) {
        dbQuery = dbQuery.ilike('name', `%${query.trim()}%`);
      }

      const { data, error, count } = await dbQuery;

      if (error) {
        throw error;
      }

      return {
        data: (data as unknown as ProductWithRelations[]) || [],
        count,
      };
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error('Error in productService.getProducts:', err);
      return { data: [], count: 0 };
    }
  },

  /**
   * Retrieves single product by ID with complete relations (images, shopper specs, category)
   */
  async getProductById(productId: string): Promise<ProductWithRelations | null> {
    try {
      const { data, error } = await supabase
        .from('products')
        .select(
          `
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
        `
        )
        .eq('id', productId)
        .single();

      if (error) {
        throw error;
      }

      return (data as unknown as ProductWithRelations) || null;
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error(`Error in productService.getProductById(${productId}):`, err);
      return null;
    }
  },

  /**
   * Retrieves featured products for hero carousels & flash sales
   */
  async getFeaturedProducts(limit = 6): Promise<ProductWithRelations[]> {
    try {
      const { data, error } = await supabase
        .from('products')
        .select(
          `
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
        `
        )
        .eq('approval_status', 'approved')
        .eq('is_available', true)
        .eq('is_featured', true)
        .order('created_at', { ascending: false })
        .limit(limit);

      if (error) {
        throw error;
      }

      return (data as unknown as ProductWithRelations[]) || [];
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error('Error in productService.getFeaturedProducts:', err);
      return [];
    }
  },

  isPriceOnCall,
};
