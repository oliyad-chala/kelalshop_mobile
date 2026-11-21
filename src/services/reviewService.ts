import { supabase } from '../lib/supabase';
import type { Review, ReviewWithRelations, ReviewChannel } from '../types/database.types';

export interface SubmitReviewParams {
  reviewerId: string;
  revieweeId: string;
  productId?: string | null;
  orderId?: string | null;
  rating: number; // 1 to 5
  comment: string;
  channel?: ReviewChannel;
  tags?: string[];
}

export const reviewService = {
  /**
   * Submits a direct sale review for a shopper
   */
  async submitReview({
    reviewerId,
    revieweeId,
    productId,
    orderId,
    rating,
    comment,
    channel = 'phone',
    tags = [],
  }: SubmitReviewParams): Promise<Review | null> {
    try {
      const sanitizedRating = Math.max(1, Math.min(5, Math.round(rating)));

      const { data, error } = await supabase
        .from('reviews')
        .insert({
          reviewer_id: reviewerId,
          reviewee_id: revieweeId,
          product_id: productId || null,
          order_id: orderId || null,
          rating: sanitizedRating,
          comment: comment.trim(),
          channel,
          tags,
        })
        .select()
        .single();

      if (error) throw error;

      // Recalculate and update shopper trust_score in profiles
      await this.recalculateShopperTrustScore(revieweeId);

      return data as Review;
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error('Error in reviewService.submitReview:', err);
      return null;
    }
  },

  /**
   * Retrieves all reviews for a specific shopper with reviewer profile info
   */
  async getShopperReviews(shopperId: string): Promise<ReviewWithRelations[]> {
    try {
      const { data, error } = await supabase
        .from('reviews')
        .select(
          `
          *,
          reviewer:reviewer_id (
            id,
            full_name,
            avatar_url
          )
        `
        )
        .eq('reviewee_id', shopperId)
        .order('created_at', { ascending: false });

      if (error) throw error;
      return (data as unknown as ReviewWithRelations[]) || [];
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error('Error in reviewService.getShopperReviews:', err);
      return [];
    }
  },

  /**
   * Helper: Recalculates shopper trust_score (0-100) based on review average
   */
  async recalculateShopperTrustScore(shopperId: string): Promise<number> {
    try {
      const { data, error } = await supabase
        .from('reviews')
        .select('rating')
        .eq('reviewee_id', shopperId);

      if (error || !data || data.length === 0) return 90; // Default new shopper baseline

      const sum = data.reduce((acc, r) => acc + (r.rating || 0), 0);
      const avg = sum / data.length; // e.g., 4.8 out of 5
      const calculatedTrustScore = Math.min(100, Math.round((avg / 5) * 100));

      await supabase
        .from('profiles')
        .update({ trust_score: calculatedTrustScore })
        .eq('id', shopperId);

      return calculatedTrustScore;
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error('Error recalculating trust score:', err);
      return 90;
    }
  },
};
