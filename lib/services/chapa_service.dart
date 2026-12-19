import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';

class ChapaPaymentResult {
  final bool success;
  final String? checkoutUrl;
  final String? txRef;
  final String? errorMessage;

  ChapaPaymentResult({
    required this.success,
    this.checkoutUrl,
    this.txRef,
    this.errorMessage,
  });
}

class ChapaService {
  /// Initializes a Chapa transaction for Ethiopian Birr payments (Telebirr, CBE, Cards)
  static Future<ChapaPaymentResult> initializePayment({
    required double amount,
    required String email,
    required String firstName,
    required String lastName,
    required String phoneNumber,
    String? title,
  }) async {
    final txRef = 'kelal-${DateTime.now().millisecondsSinceEpoch}';

    if (!AppConstants.isConfiguredSecret(AppConstants.chapaSecretKey)) {
      return ChapaPaymentResult(
        success: false,
        errorMessage:
            'Online payments are not configured. Use pay-on-delivery or contact support.',
      );
    }

    try {
      final url = Uri.parse('${AppConstants.chapaBaseUrl}/transaction/initialize');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${AppConstants.chapaSecretKey}',
        },
        body: jsonEncode({
          'amount': amount.toStringAsFixed(2),
          'currency': 'ETB',
          'email': email,
          'first_name': firstName,
          'last_name': lastName,
          'phone_number': phoneNumber,
          'tx_ref': txRef,
          'callback_url': '${AppConstants.siteUrl}/api/payments/verify-chapa',
          'return_url': '${AppConstants.siteUrl}/orders',
          'customization': {
            'title': title ?? 'KelalShop Checkout',
            'description': 'Payment for items on KelalShop in ETB',
          }
        }),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['status'] == 'success') {
        final checkoutUrl = data['data']?['checkout_url'] as String?;
        return ChapaPaymentResult(
          success: true,
          checkoutUrl: checkoutUrl,
          txRef: txRef,
        );
      } else {
        final msg = data['message']?.toString() ?? 'Chapa initialization failed';
        return ChapaPaymentResult(success: false, errorMessage: msg);
      }
    } catch (e) {
      debugPrint('Chapa payment initialization error: $e');
      return ChapaPaymentResult(
        success: false,
        errorMessage: 'Network error connecting to Chapa payment gateway',
      );
    }
  }

  /// Verify a transaction with Chapa
  static Future<bool> verifyPayment(String txRef) async {
    try {
      final url =
          Uri.parse('${AppConstants.chapaBaseUrl}/transaction/verify/$txRef');
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer ${AppConstants.chapaSecretKey}',
        },
      );

      final data = jsonDecode(response.body);
      return response.statusCode == 200 && data['status'] == 'success';
    } catch (e) {
      debugPrint('Chapa verification error: $e');
      return false;
    }
  }
}
