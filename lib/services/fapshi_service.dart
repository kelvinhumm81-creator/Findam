import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class FapshiService {
  static const String _baseUrl = 'https://api.fapshi.com/v1';
  static const String _apiKey = fapshiApiKey;

  /// Creates a mobile money disbursement using the Fapshi API.
  ///
  /// Replace `_apiKey` with your actual Fapshi API key or wire this in from
  /// secure configuration once the integration is ready.
  static Future<Map<String, dynamic>> createDisbursement({
    required String phone,
    required String provider,
    required double amount,
    required String reference,
    required String description,
  }) async {
    final url = Uri.parse('$_baseUrl/disbursements');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'amount': amount.toStringAsFixed(2),
        'currency': 'XAF',
        'recipient': {
          'phone': phone,
          'provider': provider,
        },
        'reference': reference,
        'description': description,
      }),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Fapshi disbursement failed: ${response.statusCode} ${response.body}');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> getTransactionStatus(String transactionId) async {
    final url = Uri.parse('$_baseUrl/transactions/$transactionId');
    final response = await http.get(
      url,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Fapshi transaction status failed: ${response.statusCode} ${response.body}');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
