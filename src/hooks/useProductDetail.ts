import { useState, useEffect, useCallback } from 'react';
import { productService, isPriceOnCall } from '../services/productService';
import type { ProductWithRelations } from '../types/database.types';

export function useProductDetail(productId?: string | null) {
  const [product, setProduct] = useState<ProductWithRelations | null>(null);
  const [loading, setLoading] = useState<boolean>(true);
  const [error, setError] = useState<string | null>(null);

  const loadProduct = useCallback(async () => {
    if (!productId) {
      setProduct(null);
      setLoading(false);
      return;
    }

    setLoading(true);
    setError(null);
    try {
      const data = await productService.getProductById(productId);
      if (!data) {
        setError('Product not found');
      }
      setProduct(data);
    } catch (err: any) {
      setError(err.message || 'Failed to load product details');
    } finally {
      setLoading(false);
    }
  }, [productId]);

  useEffect(() => {
    loadProduct();
  }, [loadProduct]);

  return {
    product,
    loading,
    error,
    isPriceOnCall: isPriceOnCall(product),
    refresh: loadProduct,
  };
}
