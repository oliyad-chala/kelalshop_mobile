/**
 * KelalShop (ቀላል ሾፕ) - Database TypeScript Definitions
 * Matching Supabase PostgreSQL Schema with full relations & helper attributes.
 */

export type UserRole = 'buyer' | 'shopper' | 'admin';
export type VerificationStatus = 'unverified' | 'pending' | 'verified' | 'rejected';
export type SubscriptionPlan = 'free' | 'pro';
export type ApprovalStatus = 'pending' | 'approved' | 'rejected';
export type OrderStatus = 'pending' | 'confirmed' | 'delivered' | 'cancelled';
export type PaymentMethod = 'cash_on_delivery';
export type ReviewChannel = 'phone' | 'telegram' | 'in_app_chat' | 'order';

export interface Profile {
  id: string;
  full_name: string;
  avatar_url: string | null;
  phone: string | null;
  location: string | null;
  role: UserRole;
  trust_score: number;
  created_at: string;
}

export interface ShopperProfile {
  id: string; // Foreign key to profiles.id
  business_name: string | null;
  store_name: string | null;
  verification_status: VerificationStatus;
  subscription_plan: SubscriptionPlan;
  created_at?: string;
}

export interface Category {
  id: string;
  name: string;
  slug: string;
  icon?: string | null;
  created_at?: string;
}

export interface ProductAttributes {
  price_type?: 'fixed' | 'on_call';
  brand?: string;
  model?: string;
  condition?: string;
  storage?: string;
  color?: string;
  warranty?: string;
  [key: string]: any;
}

export interface Product {
  id: string;
  shopper_id: string;
  category_id: string | null;
  name: string;
  description: string;
  price: number;
  stock: number;
  location: string | null;
  is_available: boolean;
  approval_status: ApprovalStatus;
  is_featured: boolean;
  attributes: ProductAttributes;
  created_at: string;
}

export interface ProductImage {
  id: string;
  product_id: string;
  url: string;
  is_primary: boolean;
  sort_order: number;
  created_at?: string;
}

export interface Order {
  id: string;
  buyer_id: string;
  shopper_id: string;
  product_id: string;
  amount: number;
  quantity: number;
  status: OrderStatus;
  payment_method: PaymentMethod;
  shipping_address: string;
  phone: string;
  created_at: string;
}

export interface Review {
  id: string;
  reviewer_id: string;
  reviewee_id: string; // Shopper ID
  product_id?: string | null;
  order_id?: string | null;
  rating: number; // 1 to 5
  comment: string;
  channel: ReviewChannel;
  tags: string[];
  created_at: string;
}

export interface Message {
  id: string;
  sender_id: string;
  recipient_id: string;
  product_id?: string | null;
  content: string;
  read: boolean;
  created_at: string;
}

export interface Wishlist {
  id: string;
  user_id: string;
  product_id: string;
  created_at: string;
}

/**
 * Composite relational types for queries with foreign key joins
 */
export interface ShopperWithProfile extends Profile {
  shopper_profiles: ShopperProfile | null;
}

export interface ProductWithRelations extends Product {
  product_images: ProductImage[];
  categories: Category | null;
  profiles: ShopperWithProfile | null;
}

export interface OrderWithRelations extends Order {
  products: ProductWithRelations | null;
  shopper: Profile | null;
  buyer: Profile | null;
}

export interface ReviewWithRelations extends Review {
  reviewer: Profile | null;
}

export interface ConversationSummary {
  otherUser: Profile;
  lastMessage: Message;
  unreadCount: number;
  product?: Product | null;
}

/**
 * Helper to calculate rating stars (0.0 to 5.0) from trust_score (0 to 100)
 */
export function calculateRatingStars(trustScore: number | null | undefined): number {
  if (!trustScore || trustScore <= 0) return 0;
  const stars = trustScore / 20;
  return Math.min(5, Math.max(0, Math.round(stars * 10) / 10));
}

/**
 * Supabase Database Generic Type mapping for client creation
 */
export interface Database {
  public: {
    Tables: {
      profiles: {
        Row: Profile;
        Insert: Partial<Profile> & { id: string; full_name: string };
        Update: Partial<Profile>;
      };
      shopper_profiles: {
        Row: ShopperProfile;
        Insert: Partial<ShopperProfile> & { id: string };
        Update: Partial<ShopperProfile>;
      };
      categories: {
        Row: Category;
        Insert: Omit<Category, 'id'> & { id?: string };
        Update: Partial<Category>;
      };
      products: {
        Row: Product;
        Insert: Omit<Product, 'id' | 'created_at'> & { id?: string; created_at?: string };
        Update: Partial<Product>;
      };
      product_images: {
        Row: ProductImage;
        Insert: Omit<ProductImage, 'id'> & { id?: string };
        Update: Partial<ProductImage>;
      };
      orders: {
        Row: Order;
        Insert: Omit<Order, 'id' | 'created_at'> & { id?: string; created_at?: string };
        Update: Partial<Order>;
      };
      reviews: {
        Row: Review;
        Insert: Omit<Review, 'id' | 'created_at'> & { id?: string; created_at?: string };
        Update: Partial<Review>;
      };
      messages: {
        Row: Message;
        Insert: Omit<Message, 'id' | 'created_at' | 'read'> & { id?: string; created_at?: string; read?: boolean };
        Update: Partial<Message>;
      };
      wishlist: {
        Row: Wishlist;
        Insert: Omit<Wishlist, 'id' | 'created_at'> & { id?: string; created_at?: string };
        Update: Partial<Wishlist>;
      };
    };
  };
}
