import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import 'fapshi_service.dart';
import 'user_profile_service.dart';

class RewardService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  static Future<Reward?> getRewardByItemId(String itemId) async {
    final response = await _supabase
        .from('rewards')
        .select()
        .eq('item_id', itemId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (response == null) {
      return null;
    }

    return Reward.fromJson(response);
  }

  static Future<Reward?> getRewardById(String rewardId) async {
    final response = await _supabase
        .from('rewards')
        .select()
        .eq('id', rewardId)
        .maybeSingle();

    if (response == null) {
      return null;
    }

    return Reward.fromJson(response);
  }

  static Future<Reward> createRewardRecord({
    required String itemId,
    required double amount,
  }) async {
    final existing = await getRewardByItemId(itemId);
    if (existing != null) {
      return existing;
    }

    final response = await _supabase.from('rewards').insert({
      'item_id': itemId,
      'amount': amount,
      'status': RewardStatus.pending.toString().split('.').last,
    }).select().single();

    return Reward.fromJson(response);
  }

  static Future<Reward> releaseReward({
    required String rewardId,
    required String provider,
  }) async {
    final reward = await getRewardById(rewardId);
    if (reward == null) {
      throw Exception('Reward not found');
    }

    if (reward.status != RewardStatus.pending) {
      throw Exception('Reward is already released or cancelled');
    }

    final approvedClaim = await _supabase
        .from('claims')
        .select('claimant_id')
        .eq('item_id', reward.itemId)
        .eq('status', 'approved')
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (approvedClaim == null) {
      throw Exception('Approved claimant not found for this item');
    }

    final claimantId = approvedClaim['claimant_id'] as String;
    final claimantProfile = await UserProfileService.getUserProfile(claimantId);

    if (claimantProfile == null || claimantProfile.phone == null || claimantProfile.phone!.isEmpty) {
      throw Exception('Claimant phone number is required for Fapshi disbursement');
    }

    final itemRecord = await _supabase
        .from('items')
        .select('title')
        .eq('id', reward.itemId)
        .single();

    final fapshiResponse = await FapshiService.createDisbursement(
      phone: claimantProfile.phone!,
      provider: provider,
      amount: reward.amount,
      reference: reward.id,
      description: 'Reward payment for item ${itemRecord['title'] ?? reward.itemId}',
    );

    final transactionId = fapshiResponse['transaction_id'] ?? fapshiResponse['id'] ?? '';

    final updated = await _supabase.from('rewards').update({
      'status': RewardStatus.released.toString().split('.').last,
      'payment_method': provider,
      'transaction_id': transactionId,
      'released_at': DateTime.now().toIso8601String(),
    }).eq('id', rewardId).select().single();

    return Reward.fromJson(updated);
  }
}
