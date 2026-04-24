import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import 'reward_service.dart';

class ClaimService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  /// SUBMIT CLAIM
  static Future<Claim> submitClaim({
    required String itemId,
    required String description,
    String? proofOfOwnership,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final response = await _supabase
        .from('claims')
        .insert({
          'item_id': itemId,
          'claimant_id': userId,
          'description': description,
          'proof_of_ownership': proofOfOwnership,
        })
        .select()
        .single();

    return Claim.fromJson(response);
  }

  /// GET CLAIMS FOR ITEM (OWNER ONLY)
  static Future<List<Claim>> getClaimsForItem(String itemId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final itemCheck = await _supabase
        .from('items')
        .select('id')
        .eq('id', itemId)
        .eq('user_id', userId)
        .maybeSingle();

    if (itemCheck == null) {
      throw Exception('Not authorized');
    }

    final response = await _supabase
        .from('claims')
        .select()
        .eq('item_id', itemId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((e) => Claim.fromJson(e))
        .toList();
  }

  /// GET CLAIMS BY USER
  static Future<List<Claim>> getClaimsByUser() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final response = await _supabase
        .from('claims')
        .select('''
          *,
          items (
            id,
            title,
            category,
            status,
            user_id
          )
        ''')
        .eq('claimant_id', userId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((e) => Claim.fromJson(e))
        .toList();
  }

  /// GET THE CURRENT USER'S CLAIM FOR A SPECIFIC ITEM
  static Future<Claim?> getUserClaimForItem(String itemId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final response = await _supabase
        .from('claims')
        .select()
        .eq('item_id', itemId)
        .eq('claimant_id', userId)
        .maybeSingle();

    if (response == null) return null;
    return Claim.fromJson(response);
  }

  /// UPDATE CLAIM STATUS (ADMIN)
  static Future<Claim> updateClaimStatus({
    required String claimId,
    required ClaimStatus status,
    String? adminNotes,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final adminCheck = await _supabase
        .from('user_profiles')
        .select('role')
        .eq('id', userId)
        .maybeSingle();

    if (adminCheck == null || adminCheck['role'] != 'admin') {
      throw Exception('Not authorized');
    }

    final response = await _supabase
        .from('claims')
        .update({
          'status': status.toString().split('.').last,
          'admin_notes': adminNotes,
          'reviewed_by': userId,
          'reviewed_at': DateTime.now().toIso8601String(),
        })
        .eq('id', claimId)
        .select()
        .single();

    return Claim.fromJson(response);
  }

  /// APPROVE CLAIM AS OWNER
  static Future<Claim> approveClaim({
    required String claimId,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final claimRow = await _supabase
        .from('claims')
        .select()
        .eq('id', claimId)
        .maybeSingle();

    if (claimRow == null) throw Exception('Claim not found');
    final itemId = claimRow['item_id'] as String;

    final itemRow = await _supabase
        .from('items')
        .select('id, user_id')
        .eq('id', itemId)
        .maybeSingle();

    if (itemRow == null || itemRow['user_id'] != userId) {
      throw Exception('Not authorized');
    }

    final response = await _supabase
        .from('claims')
        .update({
          'status': ClaimStatus.approved.toString().split('.').last,
          'reviewed_by': userId,
          'reviewed_at': DateTime.now().toIso8601String(),
        })
        .eq('id', claimId)
        .select()
        .single();

    await _supabase
        .from('items')
        .update({'status': ItemStatus.found.toString().split('.').last})
        .eq('id', itemId);

    return Claim.fromJson(response);
  }

  /// CONFIRM PICKUP AS CLAIMANT
  static Future<Claim> confirmPickup({
    required String claimId,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final existingClaim = await _supabase
        .from('claims')
        .select()
        .eq('id', claimId)
        .maybeSingle();

    if (existingClaim == null) throw Exception('Claim not found');
    if (existingClaim['claimant_id'] != userId) {
      throw Exception('Not authorized');
    }

    final response = await _supabase
        .from('claims')
        .update({
          'status': ClaimStatus.approved.toString().split('.').last,
          'reviewed_at': DateTime.now().toIso8601String(),
        })
        .eq('id', claimId)
        .select()
        .single();

    final itemId = existingClaim['item_id'] as String;
    await _supabase
        .from('items')
        .update({'status': ItemStatus.claimed.toString().split('.').last})
        .eq('id', itemId);

    final itemRow = await _supabase
        .from('items')
        .select('reward_amount')
        .eq('id', itemId)
        .single();

    final rewardAmount = (itemRow['reward_amount'] as num?)?.toDouble();
    if (rewardAmount != null && rewardAmount > 0) {
      final existingReward = await RewardService.getRewardByItemId(itemId);
      if (existingReward == null) {
        await RewardService.createRewardRecord(itemId: itemId, amount: rewardAmount);
      }
    }

    return Claim.fromJson(response);
  }

  /// GET CLAIM BY ID
  static Future<Claim?> getClaimById(String claimId) async {
    final response = await _supabase
        .from('claims')
        .select()
        .eq('id', claimId)
        .maybeSingle();

    if (response == null) return null;

    return Claim.fromJson(response);
  }

  /// GET ALL CLAIMS (ADMIN ONLY)
  static Future<List<Claim>> getAllClaims({
    ClaimStatus? status,
    int limit = 50,
    int offset = 0,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final adminCheck = await _supabase
        .from('user_profiles')
        .select('role')
        .eq('id', userId)
        .maybeSingle();

    if (adminCheck == null || adminCheck['role'] != 'admin') {
      throw Exception('Not authorized');
    }

    PostgrestFilterBuilder query = _supabase
        .from('claims')
        .select('''
          *,
          items (
            id,
            title,
            category,
            user_id
          )
        ''');

    if (status != null) {
      query = query.eq(
        'status',
        status.toString().split('.').last,
      );
    }

    final response = await query.order('created_at', ascending: false).range(offset, offset + limit - 1);

    return (response as List)
        .map((e) => Claim.fromJson(e))
        .toList();
  }

  /// DELETE CLAIM
  static Future<void> deleteClaim(String claimId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final claim = await _supabase
        .from('claims')
        .select('claimant_id')
        .eq('id', claimId)
        .maybeSingle();

    if (claim == null || claim['claimant_id'] != userId) {
      throw Exception('Not authorized');
    }

    await _supabase
        .from('claims')
        .delete()
        .eq('id', claimId);
  }
}