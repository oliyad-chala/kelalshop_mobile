class AppConstants {
  // ── 1. Supabase Configuration ──
  static const String supabaseUrl = 'https://ovsfbaqpvpizriuezjcv.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im92c2ZiYXFwdnBpenJpdWV6amN2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzU2NDI0NjUsImV4cCI6MjA5MTIxODQ2NX0.TIsZJZYhRLJwEcngCUWuYOqcWY6_g0bK-ORQHGiv2-o';
  // Service-role keys must NEVER ship in the mobile client. Use Edge Functions.

  // ── 2. Storage ──
  static const String productStorageUrl =
      '$supabaseUrl/storage/v1/object/public/products/';
  static const String avatarStorageUrl =
      '$supabaseUrl/storage/v1/object/public/avatars/';

  // ── 3. App Identity & Site ──
  static const String appName = 'KelalShop';
  static const String siteUrl = 'http://localhost:3000';
  static const String heroTagline = 'GLOBAL IMPORT MADE EASY';
  static const String heroTitleStart = 'Shop the world. ';
  static const String heroTitleHighlight = 'Pay locally.';

  // ── 4. AI APIs ──
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: 'YOUR_GEMINI_API_KEY',
  );
  static const String openRouterApiKey = String.fromEnvironment(
    'OPENROUTER_API_KEY',
    defaultValue: 'YOUR_OPENROUTER_API_KEY',
  );
  static const String groqApiKey = String.fromEnvironment(
    'GROQ_API_KEY',
    defaultValue: 'YOUR_GROQ_API_KEY',
  );

  // ── 5. Payment APIs (Chapa) ──
  static const String chapaSecretKey = String.fromEnvironment(
    'CHAPA_SECRET_KEY',
    defaultValue: 'YOUR_CHAPA_SECRET_KEY',
  );
  static const String chapaBaseUrl = 'https://api.chapa.co/v1';

  // ── 6. Telegram Bot & Webhooks ──
  static const String telegramBotToken = String.fromEnvironment(
    'TELEGRAM_BOT_TOKEN',
    defaultValue: 'YOUR_TELEGRAM_BOT_TOKEN',
  );
  static const String telegramCustomerBotToken = String.fromEnvironment(
    'TELEGRAM_CUSTOMER_BOT_TOKEN',
    defaultValue: 'YOUR_TELEGRAM_CUSTOMER_BOT_TOKEN',
  );
  static const String telegramWebhookSecret = String.fromEnvironment(
    'TELEGRAM_WEBHOOK_SECRET',
    defaultValue: '',
  );
  static const String internalApiKey = String.fromEnvironment(
    'INTERNAL_API_KEY',
    defaultValue: '',
  );

  /// True when a dart-define secret looks configured (not a placeholder).
  static bool isConfiguredSecret(String value) {
    if (value.isEmpty) return false;
    final upper = value.toUpperCase();
    return !upper.startsWith('YOUR_') && !upper.contains('PLACEHOLDER');
  }
  static const String adminChatId = String.fromEnvironment(
    'ADMIN_CHAT_ID',
    defaultValue: 'YOUR_ADMIN_CHAT_ID',
  );

  // ── 7. Resend Email ──
  static const String resendApiKey = String.fromEnvironment(
    'RESEND_API_KEY',
    defaultValue: 'YOUR_RESEND_API_KEY',
  );
  static const String emailFrom = 'KelalShop <noreply@kelalshop.com>';

  // Default Categories
  static const List<Map<String, dynamic>> defaultCategories = [
    {
      'name': 'Home &\nLiving',
      'slug': 'home-living',
      'icon': 'home_outlined',
    },
    {
      'name': 'Baby &\nKids',
      'slug': 'baby-kids',
      'icon': 'child_care_outlined',
    },
    {
      'name': 'Electronics',
      'slug': 'electronics',
      'icon': 'desktop_windows_outlined',
    },
    {
      'name': 'Office &\nTech',
      'slug': 'office-tech',
      'icon': 'work_outline_rounded',
    },
    {
      'name': 'Fashion',
      'slug': 'fashion',
      'icon': 'shirt',
    },
    {
      'name': 'Vehicles',
      'slug': 'vehicles',
      'icon': 'directions_car_outlined',
    },
  ];
}
