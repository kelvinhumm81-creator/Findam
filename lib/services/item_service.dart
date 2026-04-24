import 'package:supabase_flutter/supabase_flutter.dart';
import 'reward_service.dart';
import '../models/models.dart';

class ItemService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Create a new item
  static Future<Item> createItem({
    required String title,
    required String category,
    required ItemStatus status,
    required String location,
    String? description,
    double? latitude,
    double? longitude,
    DateTime? dateFound,
    DateTime? dateLost,
    double? rewardAmount,
    String? contactInfo,
    List<String>? imageUrls,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase.from('items').insert({
        'user_id': userId,
        'title': title,
        'description': description,
        'category': category,
        'status': status.toString().split('.').last,
        'location': location,
        'latitude': latitude,
        'longitude': longitude,
        'date_found': dateFound?.toIso8601String(),
        'date_lost': dateLost?.toIso8601String(),
        'reward_amount': rewardAmount,
        'contact_info': contactInfo,
      }).select().single();

      final item = Item.fromJson(response);

      // Add images if provided
      if (imageUrls != null && imageUrls.isNotEmpty) {
        await _addItemImages(item.id, imageUrls);
      }

      if (rewardAmount != null && rewardAmount > 0) {
        await RewardService.createRewardRecord(itemId: item.id, amount: rewardAmount);
      }

      if (imageUrls != null && imageUrls.isNotEmpty) {
        final refreshedItem = await getItemById(item.id);
        if (refreshedItem != null) {
          return refreshedItem;
        }
      }

      return item;
    } catch (e) {
      throw Exception('Failed to create item: $e');
    }
  }

  // Update item status
  static Future<Item> updateItemStatus(String itemId, ItemStatus status) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('items')
          .update({'status': status.toString().split('.').last})
          .eq('id', itemId)
          .eq('user_id', userId)
          .select()
          .single();

      return Item.fromJson(response);
    } catch (e) {
      throw Exception('Failed to update item status: $e');
    }
  }

  // Get all items with optional filtering
  static Future<List<Item>> getItems({
    ItemStatus? status,
    String? category,
    String? searchQuery,
    double? latitude,
    double? longitude,
    double? radiusKm,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      var query = _supabase.from('items').select('*, item_images(image_url, is_primary)');

      if (status != null) {
        query = query.eq('status', status.toString().split('.').last);
      }

      if (category != null) {
        query = query.eq('category', category);
      }

      if (searchQuery != null && searchQuery.isNotEmpty) {
        query = query.ilike('title', '%$searchQuery%');
      }

      // Note: Location-based filtering would require PostGIS functions
      // For now, we'll implement basic filtering

      final response = await query.order('created_at', ascending: false).range(offset, offset + limit - 1);
      final rows = (response as List<dynamic>).cast<Map<String, dynamic>>();
      return rows.map((json) => Item.fromJson(_transformItemJson(json))).toList();
    } catch (e) {
      throw Exception('Failed to get items: $e');
    }
  }

  // Get item by ID
  static Future<Item?> getItemById(String itemId) async {
    try {
      final response = await _supabase.from('items').select('*, item_images(image_url, is_primary)').eq('id', itemId).single();
      return Item.fromJson(_transformItemJson(response));
    } catch (e) {
      if (e.toString().contains('No rows found')) {
        return null;
      }
      throw Exception('Failed to get item: $e');
    }
  }

  // Get items by user
  static Future<List<Item>> getItemsByUser(String userId) async {
    try {
      final response = await _supabase.from('items').select('*, item_images(image_url, is_primary)').eq('user_id', userId).order('created_at', ascending: false);
      final rows = (response as List<dynamic>).cast<Map<String, dynamic>>();
      return rows.map((json) => Item.fromJson(_transformItemJson(json))).toList();
    } catch (e) {
      throw Exception('Failed to get user items: $e');
    }
  }

  // Update item
  static Future<Item> updateItem(String itemId, Map<String, dynamic> updates) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('items')
          .update(updates)
          .eq('id', itemId)
          .eq('user_id', userId)
          .select()
          .single();

      return Item.fromJson(response);
    } catch (e) {
      throw Exception('Failed to update item: $e');
    }
  }

  // Delete item
  static Future<void> deleteItem(String itemId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      await _supabase
          .from('items')
          .delete()
          .eq('id', itemId)
          .eq('user_id', userId);
    } catch (e) {
      throw Exception('Failed to delete item: $e');
    }
  }

  // Add images to item
  static Future<void> _addItemImages(String itemId, List<String> imageUrls) async {
    try {
      final images = imageUrls.map((url) => {
        'item_id': itemId,
        'image_url': url,
        'is_primary': imageUrls.indexOf(url) == 0, // First image is primary
      }).toList();

      await _supabase.from('item_images').insert(images);
    } catch (e) {
      throw Exception('Failed to add item images: $e');
    }
  }

  static Map<String, dynamic> _transformItemJson(Map<String, dynamic> json) {
    final images = (json['item_images'] as List<dynamic>?) ?? [];
    final imageUrls = images
        .where((img) => img['image_url'] != null)
        .map((img) => img['image_url'] as String)
        .toList();

    final transformed = Map<String, dynamic>.from(json);
    if (imageUrls.isNotEmpty) {
      transformed['image_urls'] = imageUrls;
    }
    return transformed;
  }

  // Update item images
  static Future<void> updateItemImages(String itemId, List<String> imageUrls) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // Verify item ownership
      final item = await _supabase
          .from('items')
          .select('id')
          .eq('id', itemId)
          .eq('user_id', userId)
          .maybeSingle();

      if (item == null) {
        throw Exception('Not authorized');
      }

      // Delete existing images
      await _supabase.from('item_images').delete().eq('item_id', itemId);

      // Add new images
      if (imageUrls.isNotEmpty) {
        await _addItemImages(itemId, imageUrls);
      }
    } catch (e) {
      throw Exception('Failed to update item images: $e');
    }
  }

  // Get categories
  static Future<List<Category>> getCategories() async {
    try {
      final response = await _supabase
          .from('categories')
          .select()
          .eq('is_active', true)
          .order('name');

      return response.map((json) => Category.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to get categories: $e');
    }
  }

  // Search items
  static Future<List<Item>> searchItems(String query, {
    String? category,
    ItemStatus? status,
    int limit = 20,
  }) async {
    try {
      var searchQuery = _supabase.from('items').select('''
            *,
            item_images (
              image_url,
              is_primary
            )
          ''').ilike('title', '%$query%');

      if (category != null) {
        searchQuery = searchQuery.eq('category', category);
      }

      if (status != null) {
        searchQuery = searchQuery.eq('status', status.toString().split('.').last);
      }

      final response = await searchQuery
          .order('created_at', ascending: false)
          .limit(limit);

      final rows = (response as List<dynamic>).cast<Map<String, dynamic>>();
      return rows.map((json) {
        final images = (json['item_images'] as List<dynamic>?) ?? [];
        final imageUrls = images
            .where((img) => img['image_url'] != null)
            .map((img) => img['image_url'] as String)
            .toList();

        final itemJson = Map<String, dynamic>.from(json);
        itemJson['image_urls'] = imageUrls;

        return Item.fromJson(itemJson);
      }).toList();
    } catch (e) {
      throw Exception('Failed to search items: $e');
    }
  }
}