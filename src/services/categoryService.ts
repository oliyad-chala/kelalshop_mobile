import { supabase } from '../lib/supabase';
import type { Category } from '../types/database.types';

export const categoryService = {
  /**
   * Retrieves all product categories ordered alphabetically by name
   */
  async getCategories(): Promise<Category[]> {
    try {
      const { data, error } = await supabase
        .from('categories')
        .select('*')
        .order('name', { ascending: true });

      if (error) {
        throw error;
      }

      return (data as Category[]) || [];
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error('Error in categoryService.getCategories:', err);
      return [];
    }
  },
};
