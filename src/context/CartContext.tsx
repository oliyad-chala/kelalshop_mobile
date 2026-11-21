import React, { createContext, useContext, useState, useMemo } from 'react';
import type { ProductWithRelations, Order } from '../types/database.types';
import { isPriceOnCall } from '../services/productService';
import { orderService } from '../services/orderService';
import { useAuthContext } from './AuthContext';

export interface CartItem {
  product: ProductWithRelations;
  quantity: number;
}

export interface CartContextType {
  items: CartItem[];
  addItem: (product: ProductWithRelations, quantity?: number) => void;
  removeItem: (productId: string) => void;
  updateQuantity: (productId: string, quantity: number) => void;
  clearCart: () => void;
  subtotal: number;
  totalCount: number;
  hasPriceOnCallItems: boolean;
  placeOrder: (params: {
    deliveryAddress: string;
    phone: string;
    notes?: string;
  }) => Promise<{ success: boolean; orders: Order[]; error?: string }>;
}

const CartContext = createContext<CartContextType | undefined>(undefined);

export const CartProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [items, setItems] = useState<CartItem[]>([]);
  const { user } = useAuthContext();

  const addItem = (product: ProductWithRelations, quantity = 1) => {
    setItems((prev) => {
      const existing = prev.find((i) => i.product.id === product.id);
      if (existing) {
        return prev.map((i) =>
          i.product.id === product.id ? { ...i, quantity: i.quantity + quantity } : i
        );
      }
      return [...prev, { product, quantity: Math.max(1, quantity) }];
    });
  };

  const removeItem = (productId: string) => {
    setItems((prev) => prev.filter((i) => i.product.id !== productId));
  };

  const updateQuantity = (productId: string, quantity: number) => {
    if (quantity <= 0) {
      removeItem(productId);
      return;
    }
    setItems((prev) =>
      prev.map((i) => (i.product.id === productId ? { ...i, quantity } : i))
    );
  };

  const clearCart = () => {
    setItems([]);
  };

  const subtotal = useMemo(() => {
    return items.reduce((acc, item) => {
      const price = isPriceOnCall(item.product) ? 0 : item.product.price;
      return acc + price * item.quantity;
    }, 0);
  }, [items]);

  const totalCount = useMemo(() => {
    return items.reduce((acc, item) => acc + item.quantity, 0);
  }, [items]);

  const hasPriceOnCallItems = useMemo(() => {
    return items.some((item) => isPriceOnCall(item.product));
  }, [items]);

  const placeOrder = async ({
    deliveryAddress,
    phone,
    notes,
  }: {
    deliveryAddress: string;
    phone: string;
    notes?: string;
  }) => {
    if (!user) {
      return { success: false, orders: [], error: 'You must be signed in to place an order' };
    }
    if (items.length === 0) {
      return { success: false, orders: [], error: 'Your cart is empty' };
    }

    const orderItems = items.map((i) => ({
      productId: i.product.id,
      shopperId: i.product.shopper_id,
      amount: isPriceOnCall(i.product) ? 0 : i.product.price * i.quantity,
      quantity: i.quantity,
    }));

    const result = await orderService.placeOrder({
      buyerId: user.id,
      items: orderItems,
      deliveryAddress,
      phone,
      notes,
    });

    if (result.success) {
      clearCart();
    }

    return result;
  };

  const value = useMemo(
    () => ({
      items,
      addItem,
      removeItem,
      updateQuantity,
      clearCart,
      subtotal,
      totalCount,
      hasPriceOnCallItems,
      placeOrder,
    }),
    [items, subtotal, totalCount, hasPriceOnCallItems, user]
  );

  return <CartContext.Provider value={value}>{children}</CartContext.Provider>;
};

export const useCartContext = (): CartContextType => {
  const context = useContext(CartContext);
  if (!context) {
    throw new Error('useCartContext must be used within a CartProvider');
  }
  return context;
};
