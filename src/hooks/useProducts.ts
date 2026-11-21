import { useState, useEffect, useCallback, useRef } from 'react';
import { productService, type GetProductsParams } from '../services/productService';
import type { ProductWithRelations } from '../types/database.types';

export interface UseProductsOptions extends GetProductsParams {}

export function useProducts({ categoryId, query, limit = 20 }: UseProductsOptions = {}) {
  const [products, setProducts] = useState<ProductWithRelations[]>([]);
  const [loading, setLoading] = useState<boolean>(true);
  const [error, setError] = useState<string | null>(null);
  const [page, setPage] = useState<number>(0);
  const [hasMore, setHasMore] = useState<boolean>(true);

  const isFetchingRef = useRef<boolean>(false);

  const fetchPage = useCallback(
    async (pageIndex: number, isReset: boolean) => {
      if (isFetchingRef.current) return;
      isFetchingRef.current = true;
      setLoading(true);
      setError(null);

      try {
        const { data, count } = await productService.getProducts({
          categoryId,
          query,
          page: pageIndex,
          limit,
        });

        if (isReset) {
          setProducts(data);
        } else {
          setProducts((prev) => [...prev, ...data]);
        }

        const currentTotal = isReset ? data.length : products.length + data.length;
        setHasMore(count !== null ? currentTotal < count : data.length === limit);
      } catch (err: any) {
        setError(err.message || 'Failed to load products');
      } finally {
        setLoading(false);
        isFetchingRef.current = false;
      }
    },
    [categoryId, query, limit, products.length]
  );

  // Trigger reset when category or search query changes
  useEffect(() => {
    setPage(0);
    fetchPage(0, true);
  }, [categoryId, query]);

  const loadMore = useCallback(() => {
    if (!loading && hasMore && !isFetchingRef.current) {
      const nextPage = page + 1;
      setPage(nextPage);
      fetchPage(nextPage, false);
    }
  }, [loading, hasMore, page, fetchPage]);

  const refresh = useCallback(() => {
    setPage(0);
    return fetchPage(0, true);
  }, [fetchPage]);

  return {
    products,
    loading,
    error,
    hasMore,
    loadMore,
    refresh,
  };
}
