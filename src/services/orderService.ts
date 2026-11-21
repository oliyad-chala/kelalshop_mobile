import { supabase } from '../lib/supabase';
import type { Order, OrderWithRelations } from '../types/database.types';

export interface PlaceOrderItemInput {
  productId: string;
  shopperId: string;
  amount: number;
  quantity: number;
}

export interface PlaceOrderParams {
  buyerId: string;
  items: PlaceOrderItemInput[];
  deliveryAddress: string;
  phone: string;
  notes?: string;
}

export const orderService = {
  /**
   * Places an order for cart items with Cash on Delivery payment
   */
  async placeOrder({
    buyerId,
    items,
    deliveryAddress,
    phone,
    notes,
  }: PlaceOrderParams): Promise<{ success: boolean; orders: Order[]; error?: string }> {
    try {
      if (!items || items.length === 0) {
        return { success: false, orders: [], error: 'No items in order' };
      }

      const orderPayloads = items.map((item) => ({
        buyer_id: buyerId,
        shopper_id: item.shopperId,
        product_id: item.productId,
        amount: item.amount,
        quantity: item.quantity,
        status: 'pending' as const,
        payment_method: 'cash_on_delivery' as const,
        shipping_address: deliveryAddress,
        phone,
      }));

      const { data, error } = await supabase
        .from('orders')
        .insert(orderPayloads)
        .select();

      if (error) {
        throw error;
      }

      return {
        success: true,
        orders: (data as Order[]) || [],
      };
    } catch (err: any) {
      // eslint-disable-next-line no-console
      console.error('Error in orderService.placeOrder:', err);
      return {
        success: false,
        orders: [],
        error: err.message || 'Failed to place order',
      };
    }
  },

  /**
   * Retrieves order history for a specific buyer
   */
  async getBuyerOrders(buyerId: string): Promise<OrderWithRelations[]> {
    try {
      const { data, error } = await supabase
        .from('orders')
        .select(
          `
          *,
          products (
            *,
            product_images (*),
            categories (*)
          ),
          shopper:shopper_id (
            id,
            full_name,
            phone,
            avatar_url
          )
        `
        )
        .eq('buyer_id', buyerId)
        .order('created_at', { ascending: false });

      if (error) throw error;
      return (data as unknown as OrderWithRelations[]) || [];
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error('Error in orderService.getBuyerOrders:', err);
      return [];
    }
  },
};
