import { useCartContext, type CartContextType, type CartItem } from '../context/CartContext';

export function useCart(): CartContextType {
  return useCartContext();
}

export type { CartItem };
