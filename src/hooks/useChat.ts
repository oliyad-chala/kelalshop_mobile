import { useState, useEffect, useCallback, useRef } from 'react';
import { chatService } from '../services/chatService';
import { useAuthContext } from '../context/AuthContext';
import type { Message } from '../types/database.types';

export function useChat(otherUserId: string, productId?: string | null) {
  const { user } = useAuthContext();
  const [messages, setMessages] = useState<Message[]>([]);
  const [loading, setLoading] = useState<boolean>(true);
  const [sending, setSending] = useState<boolean>(false);
  const [error, setError] = useState<string | null>(null);

  const currentUserId = user?.id;

  const loadMessages = useCallback(async () => {
    if (!currentUserId || !otherUserId) {
      setMessages([]);
      setLoading(false);
      return;
    }

    setLoading(true);
    setError(null);
    try {
      const history = await chatService.getMessages(currentUserId, otherUserId, productId);
      setMessages(history);
    } catch (err: any) {
      setError(err.message || 'Failed to load messages');
    } finally {
      setLoading(false);
    }
  }, [currentUserId, otherUserId, productId]);

  useEffect(() => {
    loadMessages();
  }, [loadMessages]);

  // Real-time listener for incoming messages
  useEffect(() => {
    if (!currentUserId) return;

    const unsubscribe = chatService.subscribeToMessages(currentUserId, (newMsg) => {
      // Check if message belongs to this active conversation
      const isRelevant =
        (newMsg.sender_id === otherUserId && newMsg.recipient_id === currentUserId) ||
        (newMsg.sender_id === currentUserId && newMsg.recipient_id === otherUserId);

      if (isRelevant) {
        setMessages((prev) => {
          if (prev.some((m) => m.id === newMsg.id)) return prev;
          return [...prev, newMsg];
        });
      }
    });

    return () => {
      unsubscribe();
    };
  }, [currentUserId, otherUserId]);

  const sendMessage = async (content: string): Promise<boolean> => {
    if (!currentUserId || !content.trim()) return false;

    setSending(true);
    try {
      const sent = await chatService.sendMessage({
        senderId: currentUserId,
        recipientId: otherUserId,
        productId,
        content,
      });

      if (sent) {
        setMessages((prev) => {
          if (prev.some((m) => m.id === sent.id)) return prev;
          return [...prev, sent];
        });
        return true;
      }
      return false;
    } catch (err: any) {
      setError(err.message || 'Failed to send message');
      return false;
    } finally {
      setSending(false);
    }
  };

  return {
    messages,
    loading,
    sending,
    error,
    sendMessage,
    refresh: loadMessages,
  };
}
