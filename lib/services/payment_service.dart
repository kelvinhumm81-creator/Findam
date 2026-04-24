import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';

class PaymentException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  PaymentException(
    this.message, {
    this.code,
    this.originalError,
  });

  @override
  String toString() => 'PaymentException: $message${code != null ? ' (Code: $code)' : ''}';
}

class PaymentRetryConfig {
  final int maxRetries;
  final Duration initialDelay;
  final double backoffMultiplier;
  final Duration maxDelay;

  const PaymentRetryConfig({
    this.maxRetries = 3,
    this.initialDelay = const Duration(milliseconds: 500),
    this.backoffMultiplier = 2.0,
    this.maxDelay = const Duration(seconds: 10),
  });
}

class PaymentService {
  static final SupabaseClient _supabase = Supabase.instance.client;
  static const PaymentRetryConfig _defaultRetryConfig = PaymentRetryConfig();

  static String _getAccessToken() {
    final session = _supabase.auth.currentSession;
    final accessToken = session?.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw PaymentException(
        'User is not signed in or session has expired.',
        code: 'AUTH_REQUIRED',
      );
    }

    final expiresAt = session?.expiresAt;
    if (expiresAt != null) {
      final expiryDate = DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);
      if (expiryDate.isBefore(DateTime.now())) {
        throw PaymentException(
          'Auth session has expired. Please sign in again.',
          code: 'SESSION_EXPIRED',
        );
      }
    }

    return accessToken;
  }

  static void _debugAuthToken(String accessToken) {
    final session = _supabase.auth.currentSession;
    final userId = session?.user.id;
    final expiresAt = session?.expiresAt;
    print(
      'PaymentService: invoking edge function with userId=$userId, tokenLength=${accessToken.length}, expiresAt=$expiresAt',
    );
  }

  static Map<String, dynamic> _parseFunctionResponse(dynamic response) {
    if (response == null) {
      throw PaymentException(
        'Payment function returned no response.',
        code: 'NO_RESPONSE',
      );
    }

    if (response is Map<String, dynamic>) {
      return response;
    }

    final dynamic status =
        (response as dynamic).status ?? (response as dynamic).statusCode;
    if (status != null && status is int && status >= 400) {
      final dynamic errorBody =
          (response as dynamic).error ?? (response as dynamic).body;
      throw PaymentException(
        'Payment function failed: ${errorBody ?? 'status $status'}',
        code: 'FUNCTION_ERROR',
        originalError: errorBody,
      );
    }

    final dynamic data = (response as dynamic).data ?? response;
    if (data == null) {
      throw PaymentException(
        'Payment function returned no response body.',
        code: 'EMPTY_RESPONSE',
      );
    }

    return Map<String, dynamic>.from(data as Map<String, dynamic>);
  }

  static Future<T> _executeWithRetry<T>(
    Future<T> Function() operation, {
    PaymentRetryConfig config = _defaultRetryConfig,
  }) async {
    int attempt = 0;
    Duration delay = config.initialDelay;

    while (true) {
      try {
        return await operation();
      } catch (e) {
        attempt++;
        if (attempt >= config.maxRetries) {
          rethrow;
        }

        print('PaymentService: Retry attempt $attempt/$config.maxRetries after ${delay.inMilliseconds}ms');
        await Future.delayed(delay);

        delay = Duration(
          milliseconds: (delay.inMilliseconds * config.backoffMultiplier).toInt(),
        );
        if (delay > config.maxDelay) {
          delay = config.maxDelay;
        }
      }
    }
  }

  static Future<Map<String, dynamic>> initiateRewardPayment({
    required String itemId,
    required double amount,
    String paymentMethod = 'mtn_momo',
  }) async {
    return _executeWithRetry(() async {
      final accessToken = _getAccessToken();
      _debugAuthToken(accessToken);
      _supabase.functions.setAuth(accessToken);

      final response = await _supabase.functions.invoke(
        'initiate-payment',
        body: jsonEncode({
          'item_id': itemId,
          'amount': amount,
          'payment_method': paymentMethod,
        }),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      return _parseFunctionResponse(response);
    });
  }

  static Future<Map<String, dynamic>> confirmPickup({
    required String transactionId,
  }) async {
    return _executeWithRetry(() async {
      final accessToken = _getAccessToken();
      _debugAuthToken(accessToken);
      _supabase.functions.setAuth(accessToken);

      final response = await _supabase.functions.invoke(
        'confirm-pickup',
        body: jsonEncode({'transaction_id': transactionId}),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      return _parseFunctionResponse(response);
    });
  }

  static Future<Map<String, dynamic>> requestRefund({
    required String transactionId,
    required String reason,
  }) async {
    return _executeWithRetry(() async {
      final accessToken = _getAccessToken();
      _debugAuthToken(accessToken);
      _supabase.functions.setAuth(accessToken);

      final response = await _supabase.functions.invoke(
        'request-refund',
        body: jsonEncode({
          'transaction_id': transactionId,
          'reason': reason,
        }),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      return _parseFunctionResponse(response);
    });
  }

  static Future<Map<String, dynamic>> cancelPayment({
    required String transactionId,
  }) async {
    return _executeWithRetry(() async {
      final accessToken = _getAccessToken();
      _debugAuthToken(accessToken);
      _supabase.functions.setAuth(accessToken);

      final response = await _supabase.functions.invoke(
        'cancel-payment',
        body: jsonEncode({'transaction_id': transactionId}),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      );

      return _parseFunctionResponse(response);
    });
  }

  static Future<PaymentTransaction?> getTransactionByRewardId(
    String rewardId,
  ) async {
    try {
      final response = await _supabase
          .from('transactions')
          .select()
          .eq('reward_id', rewardId)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response == null) return null;
      return PaymentTransaction.fromJson(response as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST205' ||
          e.message.contains('Could not find the table')) {
        return null;
      }
      rethrow;
    }
  }

  static Future<PaymentTransaction?> getTransactionById(
    String transactionId,
  ) async {
    try {
      final response = await _supabase
          .from('transactions')
          .select()
          .eq('id', transactionId)
          .maybeSingle();

      if (response == null) return null;
      return PaymentTransaction.fromJson(response as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST205' ||
          e.message.contains('Could not find the table')) {
        return null;
      }
      rethrow;
    }
  }

  static Future<List<PaymentTransaction>> getTransactionHistory({
    String? userId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final query = _supabase.from('transactions').select();

      if (userId != null) {
        query.eq('payer_id', userId);
      }

      final response = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      if (response == null || response is! List) {
        return [];
      }

      return (response as List).map((item) {
        return PaymentTransaction.fromJson(item as Map<String, dynamic>);
      }).toList();
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST205' ||
          e.message.contains('Could not find the table')) {
        return [];
      }
      rethrow;
    }
  }

  static Future<List<PaymentTransaction>> getReceivedPayments({
    String? userId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final query = _supabase.from('transactions').select();

      if (userId != null) {
        query.eq('receiver_id', userId);
      }

      final response = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      if (response == null || response is! List) {
        return [];
      }

      return (response as List).map((item) {
        return PaymentTransaction.fromJson(item as Map<String, dynamic>);
      }).toList();
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST205' ||
          e.message.contains('Could not find the table')) {
        return [];
      }
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> getPaymentStats({
    String? userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      var query = _supabase.from('transactions').select();

      if (userId != null) {
        query.eq('payer_id', userId);
      }

      if (startDate != null) {
        query.gte('created_at', startDate.toIso8601String());
      }

      if (endDate != null) {
        query.lte('created_at', endDate.toIso8601String());
      }

      final response = await query;

      if (response == null || response is! List) {
        return {
          'total_transactions': 0,
          'total_amount': 0.0,
          'released_amount': 0.0,
          'pending_amount': 0.0,
          'cancelled_amount': 0.0,
        };
      }

      double totalAmount = 0;
      double releasedAmount = 0;
      double pendingAmount = 0;
      double cancelledAmount = 0;

      for (final tx in response) {
        final amount = (tx['amount'] as num).toDouble();
        totalAmount += amount;

        final status = tx['status'] as String?;
        if (status == 'released') {
          releasedAmount += amount;
        } else if (status == 'pending' || status == 'held') {
          pendingAmount += amount;
        } else if (status == 'cancelled') {
          cancelledAmount += amount;
        }
      }

      return {
        'total_transactions': response.length,
        'total_amount': totalAmount,
        'released_amount': releasedAmount,
        'pending_amount': pendingAmount,
        'cancelled_amount': cancelledAmount,
      };
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST205' ||
          e.message.contains('Could not find the table')) {
        return {
          'total_transactions': 0,
          'total_amount': 0.0,
          'released_amount': 0.0,
          'pending_amount': 0.0,
          'cancelled_amount': 0.0,
        };
      }
      rethrow;
    }
  }
}
