import { supabase } from '../lib/supabase';
import type { Message, ConversationSummary, Profile } from '../types/database.types';

export interface SendMessageParams {
  senderId: string;
  recipientId: string;
  productId?: string | null;
  content: string;
}

export const chatService = {
  /**
   * Retrieves message history between two users (optionally tied to a product)
   */
  async getMessages(
    userId: string,
    otherUserId: string,
    productId?: string | null
  ): Promise<Message[]> {
    try {
      let query = supabase
        .from('messages')
        .select('*')
        .or(
          `and(sender_id.eq.${userId},recipient_id.eq.${otherUserId}),and(sender_id.eq.${otherUserId},recipient_id.eq.${userId})`
        )
        .order('created_at', { ascending: true });

      if (productId) {
        query = query.eq('product_id', productId);
      }

      const { data, error } = await query;
      if (error) throw error;
      return (data as Message[]) || [];
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error('Error in chatService.getMessages:', err);
      return [];
    }
  },

  /**
   * Sends a new chat message
   */
  async sendMessage({
    senderId,
    recipientId,
    productId,
    content,
  }: SendMessageParams): Promise<Message | null> {
    try {
      const { data, error } = await supabase
        .from('messages')
        .insert({
          sender_id: senderId,
          recipient_id: recipientId,
          product_id: productId || null,
          content: content.trim(),
          read: false,
        })
        .select()
        .single();

      if (error) throw error;
      return data as Message;
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error('Error in chatService.sendMessage:', err);
      return null;
    }
  },

  /**
   * Retrieves all active conversation summaries for a user
   */
  async getConversations(userId: string): Promise<ConversationSummary[]> {
    try {
      const { data: messages, error } = await supabase
        .from('messages')
        .select('*')
        .or(`sender_id.eq.${userId},recipient_id.eq.${userId}`)
        .order('created_at', { ascending: false });

      if (error) throw error;
      if (!messages || messages.length === 0) return [];

      const conversationMap = new Map<string, { lastMessage: Message; unreadCount: number }>();

      messages.forEach((msg: Message) => {
        const peerId = msg.sender_id === userId ? msg.recipient_id : msg.sender_id;
        if (!conversationMap.has(peerId)) {
          conversationMap.set(peerId, {
            lastMessage: msg,
            unreadCount: msg.recipient_id === userId && !msg.read ? 1 : 0,
          });
        } else if (msg.recipient_id === userId && !msg.read) {
          const current = conversationMap.get(peerId)!;
          current.unreadCount += 1;
        }
      });

      const peerIds = Array.from(conversationMap.keys());
      if (peerIds.length === 0) return [];

      const { data: profiles, error: profileErr } = await supabase
        .from('profiles')
        .select('*')
        .in('id', peerIds);

      if (profileErr) throw profileErr;

      const profileMap = new Map<string, Profile>();
      profiles?.forEach((p: Profile) => profileMap.set(p.id, p));

      const summaries: ConversationSummary[] = [];
      conversationMap.forEach((conv, peerId) => {
        const peerProfile = profileMap.get(peerId);
        if (peerProfile) {
          summaries.push({
            otherUser: peerProfile,
            lastMessage: conv.lastMessage,
            unreadCount: conv.unreadCount,
          });
        }
      });

      return summaries;
    } catch (err) {
      // eslint-disable-next-line no-console
      console.error('Error in chatService.getConversations:', err);
      return [];
    }
  },

  /**
   * Real-Time Subscription: Listens for incoming messages directed to current user
   */
  subscribeToMessages(
    userId: string,
    onNewMessage: (msg: Message) => void
  ): () => void {
    const channel = supabase
      .channel(`chat-messages-${userId}`)
      .on(
        'postgres_changes',
        {
          event: 'INSERT',
          schema: 'public',
          table: 'messages',
        },
        (payload) => {
          const newMsg = payload.new as Message;
          if (newMsg.recipient_id === userId || newMsg.sender_id === userId) {
            onNewMessage(newMsg);
          }
        }
      )
      .subscribe();

    return () => {
      supabase.removeChannel(channel);
    };
  },
};
