import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';

class UserProfileService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Get current user profile
  static Future<FindamUser?> getCurrentUserProfile() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;

      final response = await _supabase
          .from('user_profiles')
          .select()
          .eq('id', userId)
          .single();

      // Add email from auth user since it's not stored in user_profiles
      final authUser = _supabase.auth.currentUser;
      final profileWithEmail = {
        ...response,
        'email': authUser?.email,
      };

      return FindamUser.fromJson(profileWithEmail);
    } catch (e) {
      // If profile doesn't exist, return null
      if (e.toString().contains('No rows found')) {
        return null;
      }
      throw Exception('Failed to get user profile: $e');
    }
  }

  // Create or update user profile
  static Future<FindamUser> createOrUpdateProfile({
    String? displayName,
    String? phone,
    String? avatarUrl,
    String? bio,
    String? location,
    String? availabilityStatus,
    List<String>? skills,
    bool? notificationPush,
    bool? notificationEmail,
    bool? notificationSms,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final user = _supabase.auth.currentUser!;
      final updates = {
        'id': userId,
        'display_name': displayName ?? user.userMetadata?['display_name'] ?? user.email?.split('@')[0],
        'phone': phone,
        'avatar_url': avatarUrl,
        if (location != null) 'location': location,
        if (bio != null) 'bio': bio,
        if (availabilityStatus != null) 'availability_status': availabilityStatus,
        if (skills != null) 'skills': skills,
        if (notificationPush != null) 'notification_push': notificationPush,
        if (notificationEmail != null) 'notification_email': notificationEmail,
        if (notificationSms != null) 'notification_sms': notificationSms,
      };

      final response = await _supabase
          .from('user_profiles')
          .upsert(updates, onConflict: 'id')
          .select()
          .single();

      return FindamUser.fromJson(response);
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  // Update user profile
  static Future<FindamUser> updateProfile({
    String? displayName,
    String? phone,
    String? avatarUrl,
    String? bio,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final updates = <String, dynamic>{};
      if (displayName != null) updates['display_name'] = displayName;
      if (phone != null) updates['phone'] = phone;
      if (avatarUrl != null) updates['avatar_url'] = avatarUrl;
      if (bio != null) updates['bio'] = bio;

      if (updates.isEmpty) {
        throw Exception('No fields to update');
      }

      final response = await _supabase
          .from('user_profiles')
          .update(updates)
          .eq('id', userId)
          .select()
          .single();

      return FindamUser.fromJson(response);
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  // Listen to a user profile in real time
  static Stream<FindamUser?> listenToUserProfile(String userId) {
    return _supabase
        .from('user_profiles:id=eq.$userId')
        .stream(primaryKey: ['id'])
        .map((data) {
          if (data.isEmpty) return null;
          return FindamUser.fromJson(data.first);
        });
  }

  // Update active presence for the current user
  static Future<void> updateActiveStatus(bool isActive) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    await _supabase
        .from('user_profiles')
        .update({
          'is_active': isActive,
          'last_active_at': DateTime.now().toIso8601String(),
        })
        .eq('id', userId);
  }

  // Get user profile by ID
  static Future<FindamUser?> getUserProfile(String userId) async {
    try {
      final response = await _supabase
          .from('user_profiles')
          .select()
          .eq('id', userId)
          .single();

      return FindamUser.fromJson(response);
    } catch (e) {
      if (e.toString().contains('No rows found')) {
        return null;
      }
      throw Exception('Failed to get user profile: $e');
    }
  }

  // Update user statistics
  static Future<void> updateUserStats({
    required String userId,
    int? itemsFound,
    int? itemsLost,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (itemsFound != null) updates['total_items_found'] = itemsFound;
      if (itemsLost != null) updates['total_items_lost'] = itemsLost;

      if (updates.isEmpty) return;

      await _supabase
          .from('user_profiles')
          .update(updates)
          .eq('id', userId);
    } catch (e) {
      throw Exception('Failed to update user stats: $e');
    }
  }

  // Increment items found count
  static Future<void> incrementItemsFound(String userId) async {
    try {
      await _supabase.rpc('increment_user_items_found', params: {'user_id': userId});
    } catch (e) {
      // Fallback: get current count and increment manually
      try {
        final profile = await getUserProfile(userId);
        if (profile != null) {
          await updateUserStats(
            userId: userId,
            itemsFound: profile.totalItemsFound + 1,
          );
        }
      } catch (fallbackError) {
        throw Exception('Failed to increment items found: $e');
      }
    }
  }

  // Increment items lost count
  static Future<void> incrementItemsLost(String userId) async {
    try {
      await _supabase.rpc('increment_user_items_lost', params: {'user_id': userId});
    } catch (e) {
      // Fallback: get current count and increment manually
      try {
        final profile = await getUserProfile(userId);
        if (profile != null) {
          await updateUserStats(
            userId: userId,
            itemsLost: profile.totalItemsLost + 1,
          );
        }
      } catch (fallbackError) {
        throw Exception('Failed to increment items lost: $e');
      }
    }
  }

  // Verify user email
  static Future<void> verifyUserEmail() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      await _supabase
          .from('user_profiles')
          .update({'is_verified': true})
          .eq('id', userId);
    } catch (e) {
      throw Exception('Failed to verify user: $e');
    }
  }

  // Update trust score
  static Future<void> updateTrustScore(String userId, int newScore) async {
    try {
      await _supabase
          .from('user_profiles')
          .update({'trust_score': newScore})
          .eq('id', userId);
    } catch (e) {
      throw Exception('Failed to update trust score: $e');
    }
  }

  // Search users by name or email
  static Future<List<FindamUser>> searchUsers(String query, {int limit = 20}) async {
    try {
      final response = await _supabase
          .from('user_profiles')
          .select()
          .or('display_name.ilike.%$query%,email.ilike.%$query%')
          .limit(limit);

      return response.map((json) => FindamUser.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to search users: $e');
    }
  }

  // Get user statistics
  static Future<Map<String, dynamic>> getUserStats(String userId) async {
    try {
      final profile = await getUserProfile(userId);
      if (profile == null) {
        return {
          'total_items_found': 0,
          'total_items_lost': 0,
          'trust_score': 100,
          'is_verified': false,
        };
      }

      // Get additional stats from items and claims
      final itemsQuery = await _supabase
          .from('items')
          .select('status')
          .eq('user_id', userId);

      final claimsQuery = await _supabase
          .from('claims')
          .select('status')
          .eq('claimant_id', userId);

      final itemsByStatus = <String, int>{};
      for (final item in itemsQuery) {
        final status = item['status'] as String;
        itemsByStatus[status] = (itemsByStatus[status] ?? 0) + 1;
      }

      final claimsByStatus = <String, int>{};
      for (final claim in claimsQuery) {
        final status = claim['status'] as String;
        claimsByStatus[status] = (claimsByStatus[status] ?? 0) + 1;
      }

      return {
        'total_items_found': profile.totalItemsFound,
        'total_items_lost': profile.totalItemsLost,
        'trust_score': profile.trustScore,
        'is_verified': profile.isVerified,
        'items_by_status': itemsByStatus,
        'claims_by_status': claimsByStatus,
      };
    } catch (e) {
      throw Exception('Failed to get user stats: $e');
    }
  }
}