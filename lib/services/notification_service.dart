import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';

class NotificationService {
  /// Sends instant order notification to Admin Telegram Channel/Bot.
  /// No-ops when bot token / chat id are not configured via dart-define.
  static Future<bool> sendTelegramOrderAlert({
    required String orderId,
    required double totalAmount,
    required String customerName,
    required String phone,
    required String address,
  }) async {
    if (!AppConstants.isConfiguredSecret(AppConstants.telegramBotToken) ||
        !AppConstants.isConfiguredSecret(AppConstants.adminChatId)) {
      debugPrint('Telegram alert skipped: credentials not configured.');
      return false;
    }

    try {
      final message = '''
🛍️ *New KelalShop Order Placed!*

🆔 *Order Ref:* `$orderId`
👤 *Customer:* $customerName
📞 *Phone:* $phone
📍 *Address:* $address
💰 *Total:* Br ${totalAmount.toStringAsFixed(0)} ETB

_Processed via KelalShop Mobile_
''';

      final url = Uri.parse(
        'https://api.telegram.org/bot${AppConstants.telegramBotToken}/sendMessage',
      );

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'chat_id': AppConstants.adminChatId,
          'text': message,
          'parse_mode': 'Markdown',
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error sending Telegram alert: $e');
      return false;
    }
  }

  /// Sends transactional confirmation email via Resend API.
  /// Prefer moving this to a Supabase Edge Function for production.
  static Future<bool> sendEmail({
    required String to,
    required String subject,
    required String htmlContent,
  }) async {
    if (!AppConstants.isConfiguredSecret(AppConstants.resendApiKey)) {
      debugPrint('Resend email skipped: API key not configured.');
      return false;
    }

    try {
      final url = Uri.parse('https://api.resend.com/emails');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${AppConstants.resendApiKey}',
        },
        body: jsonEncode({
          'from': AppConstants.emailFrom,
          'to': [to],
          'subject': subject,
          'html': htmlContent,
        }),
      );

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('Error sending email via Resend: $e');
      return false;
    }
  }
}
