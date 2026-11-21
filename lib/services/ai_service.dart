import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';

class AiService {
  static const String _systemPrompt = '''
You are the official KelalShop AI Assistant in Ethiopia. 
KelalShop is an Ethiopian e-commerce platform connecting buyers with verified local importers and shoppers in Addis Ababa.
Key platform facts:
- All prices are listed and paid directly in Ethiopian Birr (ETB).
- Delivery in Addis Ababa takes 1-2 business days with options for Pay on Delivery (Cash / Telebirr / CBE) or online via Chapa.
- Verified shoppers/importers have stellar trust scores and bring authentic international products from Dubai, China, Turkey, and the US.
- Anyone can apply to become a verified importer/shopper via the "Sell on KelalShop" portal.
Keep answers helpful, warm, concise, and polite (using friendly greetings like "Selam!").
''';

  /// Generates a response using Gemini API, with Groq as fallback
  static Future<String> getAiResponse(String userMessage) async {
    // 1. Try Google Gemini API (gemini-2.5-flash)
    try {
      final geminiUrl = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${AppConstants.geminiApiKey}',
      );

      final response = await http
          .post(
            geminiUrl,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {
                      'text':
                          '$_systemPrompt\n\nCustomer: $userMessage\nKelalShop Assistant:'
                    }
                  ]
                }
              ],
              'generationConfig': {
                'temperature': 0.7,
                'maxOutputTokens': 400,
              }
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['candidates']?[0]?['content']?['parts']?[0]?['text']
            as String?;
        if (text != null && text.trim().isNotEmpty) {
          return text.trim();
        }
      } else {
        debugPrint('Gemini API status ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      debugPrint('Gemini 2.5 flash failed: $e, trying gemini-flash-latest...');
    }

    // 2. Try Gemini Flash Latest
    try {
      final geminiUrl = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent?key=${AppConstants.geminiApiKey}',
      );

      final response = await http
          .post(
            geminiUrl,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {
                      'text':
                          '$_systemPrompt\n\nCustomer: $userMessage\nKelalShop Assistant:'
                    }
                  ]
                }
              ],
              'generationConfig': {
                'temperature': 0.7,
                'maxOutputTokens': 400,
              }
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['candidates']?[0]?['content']?['parts']?[0]?['text']
            as String?;
        if (text != null && text.trim().isNotEmpty) {
          return text.trim();
        }
      }
    } catch (e) {
      debugPrint('Gemini flash latest failed: $e, trying Groq...');
    }

    // 3. Try Groq API (Qwen 3.6 27B) as ultra-fast fallback
    try {
      final groqUrl = Uri.parse('https://api.groq.com/openai/v1/chat/completions');

      final response = await http
          .post(
            groqUrl,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${AppConstants.groqApiKey}',
            },
            body: jsonEncode({
              'model': 'qwen/qwen3.6-27b',
              'messages': [
                {'role': 'system', 'content': _systemPrompt},
                {'role': 'user', 'content': userMessage},
              ],
              'temperature': 0.7,
              'max_tokens': 400,
            }),
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        String? text = data['choices']?[0]?['message']?['content'] as String?;
        if (text != null && text.trim().isNotEmpty) {
          // Remove internal thinking block if present
          text = text.replaceAll(RegExp(r'<think>[\s\S]*?<\/think>'), '').trim();
          if (text.isNotEmpty) {
            return text;
          }
        }
      } else {
        debugPrint('Groq API status ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      debugPrint('Groq API call failed: $e');
    }

    // 4. Contextual Fallback
    final q = userMessage.toLowerCase();
    if (q.contains('delivery') || q.contains('shipping')) {
      return 'Orders within Addis Ababa are delivered directly to your doorstep in 1-2 days. Payment is made on delivery or online via Chapa (Telebirr/CBE).';
    } else if (q.contains('etb') || q.contains('pay') || q.contains('chapa')) {
      return 'Yes! All prices on KelalShop are listed and paid directly in Ethiopian Birr (ETB). We support Chapa, Telebirr, CBE Birr, and Cash on Delivery.';
    } else if (q.contains('seller') || q.contains('sell') || q.contains('shopper')) {
      return 'You can register as an importer or shopper directly through the app! Once verified with your business info, you can list products and receive orders.';
    } else {
      return 'Selam! Welcome to KelalShop. I can help you find imported goods, track delivery in Addis Ababa, and connect with verified shoppers. How can I help you today?';
    }
  }
}
