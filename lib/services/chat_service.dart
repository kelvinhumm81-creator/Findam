import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as path;
import 'package:pointycastle/export.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:findamn/models/models.dart';

class AttachmentUploadResult {
  final String publicUrl;
  final String encryptionIv;
  final String mimeType;

  AttachmentUploadResult({
    required this.publicUrl,
    required this.encryptionIv,
    required this.mimeType,
  });
}

class ChatThread {
  final String itemId;
  final String otherUserId;
  final String otherUserName;
  final String otherUserAvatarUrl;
  final String itemTitle;
  final String lastMessage;
  final DateTime lastActivity;
  final int unreadCount;
  final bool isPinned;

  ChatThread({
    required this.itemId,
    required this.otherUserId,
    required this.otherUserName,
    required this.otherUserAvatarUrl,
    required this.itemTitle,
    required this.lastMessage,
    required this.lastActivity,
    required this.unreadCount,
    this.isPinned = false,
  });

  bool get hasUnread => unreadCount > 0;
}

class ChatService {
  static final SupabaseClient _supabase = Supabase.instance.client;
  static const String _bucketName = 'chat-attachments';
  static const String _chatKeySalt = 'findam-e2ee-v1';

  /// SEND MESSAGE
  static Future<ChatMessage> sendMessage({
    required String itemId,
    required String receiverId,
    required String message,
    ChatMessageType messageType = ChatMessageType.text,
    String? attachmentUrl,
    String? mimeType,
    bool encryptMessage = true,
    String? encryptionIv,
  }) async {
    final senderId = _supabase.auth.currentUser?.id;
    if (senderId == null) {
      throw Exception('User not authenticated');
    }

    final isInvolved = await _verifyUserInvolvement(itemId, senderId);
    if (!isInvolved) {
      throw Exception('Not authorized');
    }

    String finalMessage = message;
    String? ivValue;
    bool isEncrypted = false;

    if (encryptMessage &&
        messageType == ChatMessageType.text &&
        message.isNotEmpty) {
      final key = _deriveChatKey(itemId, senderId, receiverId);
      final iv = _generateIv();
      finalMessage = _encryptText(message, key, iv);
      ivValue = base64.encode(iv);
      isEncrypted = true;
    }

    if (encryptionIv != null) {
      isEncrypted = true;
      ivValue = encryptionIv;
    }

    final response = await _supabase
        .from('chat_messages')
        .insert({
          'item_id': itemId,
          'sender_id': senderId,
          'receiver_id': receiverId,
          'message': finalMessage,
          'message_type': messageType.toString().split('.').last,
          'attachment_url': attachmentUrl,
          'mime_type': mimeType,
          'is_encrypted': isEncrypted,
          'encryption_iv': ivValue,
        })
        .select()
        .single();

    return ChatMessage.fromJson(response);
  }

  /// UPLOAD AND ENCRYPT CHAT ATTACHMENT
  static Future<AttachmentUploadResult> uploadChatAttachment(
    String itemId,
    String receiverId,
    Uint8List fileBytes,
    String fileName,
    String? extension,
  ) async {
    final senderId = _supabase.auth.currentUser?.id;
    if (senderId == null) {
      throw Exception('User not authenticated');
    }

    final safeFileName =
        '${DateTime.now().millisecondsSinceEpoch}_${path.basename(fileName)}';
    final filePath = 'chat/$itemId/$safeFileName';
    final mimeType = _getMimeType(extension ?? '');

    final key = _deriveChatKey(itemId, senderId, receiverId);
    final iv = _generateIv();
    final encryptedBytes = _encryptBytes(fileBytes, key, iv);

    await _ensureStorageBucketExists();
    await _supabase.storage
        .from(_bucketName)
        .uploadBinary(
          filePath,
          encryptedBytes,
          fileOptions: FileOptions(
            cacheControl: '3600',
            upsert: false,
            contentType: mimeType,
          ),
        );

    return AttachmentUploadResult(
      publicUrl: _supabase.storage.from(_bucketName).getPublicUrl(filePath),
      encryptionIv: base64.encode(iv),
      mimeType: mimeType,
    );
  }

  static Future<Uint8List> downloadEncryptedAttachment(
    String attachmentUrl,
    String encryptionIv,
    String itemId,
    String senderId,
    String receiverId,
  ) async {
    final uri = Uri.parse(attachmentUrl);
    final pathSegments = uri.pathSegments;
    final bucketIndex = pathSegments.indexOf(_bucketName);
    if (bucketIndex < 0 || bucketIndex + 1 >= pathSegments.length) {
      throw Exception('Invalid attachment URL.');
    }
    final filePath = pathSegments.sublist(bucketIndex + 1).join('/');
    final encryptedBytes = await _supabase.storage
        .from(_bucketName)
        .download(filePath);
    final key = _deriveChatKey(itemId, senderId, receiverId);
    final iv = Uint8List.fromList(base64.decode(encryptionIv));
    return _decryptBytes(Uint8List.fromList(encryptedBytes), key, iv);
  }

  /// RESOLVE MIME TYPE FOR SIMPLE FILE EXTENSIONS
  static String _getMimeType(String extension) {
    switch (extension.toLowerCase()) {
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'gif':
        return 'image/gif';
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'mp3':
        return 'audio/mpeg';
      case 'wav':
        return 'audio/wav';
      case 'm4a':
        return 'audio/mp4';
      case 'pdf':
        return 'application/pdf';
      default:
        return 'application/octet-stream';
    }
  }

  static Future<void> _ensureStorageBucketExists() async {
    try {
      final bucketList = await _supabase.storage.listBuckets();
      final exists = bucketList.any((bucket) => bucket.id == _bucketName);
      if (!exists) {
        await _supabase.storage.createBucket(
          _bucketName,
          const BucketOptions(public: true),
        );
      }
    } catch (_) {
      // Ignore bucket creation failure; storage may already be configured.
    }
  }

  static Uint8List _generateIv() {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(12, (_) => random.nextInt(256)),
    );
  }

  static Uint8List _processAesGcm(
    Uint8List input,
    Uint8List key,
    Uint8List iv,
    bool forEncryption,
  ) {
    final params = AEADParameters(KeyParameter(key), 128, iv, Uint8List(0));
    final cipher = GCMBlockCipher(AESEngine())..init(forEncryption, params);
    return cipher.process(input);
  }

  static String _encryptText(String plaintext, Uint8List key, Uint8List iv) {
    final plaintextBytes = Uint8List.fromList(utf8.encode(plaintext));
    return base64.encode(_processAesGcm(plaintextBytes, key, iv, true));
  }

  static String _decryptText(String ciphertext, Uint8List key, Uint8List iv) {
    final encryptedBytes = base64.decode(ciphertext);
    return utf8.decode(
      _processAesGcm(Uint8List.fromList(encryptedBytes), key, iv, false),
    );
  }

  static Uint8List _encryptBytes(Uint8List bytes, Uint8List key, Uint8List iv) {
    return _processAesGcm(bytes, key, iv, true);
  }

  static Uint8List _decryptBytes(Uint8List bytes, Uint8List key, Uint8List iv) {
    return _processAesGcm(bytes, key, iv, false);
  }

  static Uint8List _deriveChatKey(String itemId, String userA, String userB) {
    final participants = [userA, userB]..sort();
    final payload = utf8.encode(
      '$itemId|${participants[0]}|${participants[1]}|$_chatKeySalt',
    );
    final digest = sha256.convert(payload).bytes;
    return Uint8List.fromList(digest);
  }

  static Future<String> decryptChatMessage(ChatMessage chatMessage) async {
    if (!chatMessage.isEncrypted ||
        chatMessage.message.isEmpty ||
        chatMessage.encryptionIv == null) {
      return chatMessage.message;
    }

    final key = _deriveChatKey(
      chatMessage.itemId,
      chatMessage.senderId,
      chatMessage.receiverId,
    );
    final iv = Uint8List.fromList(base64.decode(chatMessage.encryptionIv!));
    return _decryptText(chatMessage.message, key, iv);
  }

  static Stream<List<ChatMessage>> listenToConversation(
    String itemId,
    String userA,
    String userB,
  ) {
    final query = _supabase
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('item_id', itemId)
        .order('created_at', ascending: true);

    return query.map(
      (data) => (data as List)
          .map((e) => ChatMessage.fromJson(e))
          .where(
            (message) =>
                (message.senderId == userA && message.receiverId == userB) ||
                (message.senderId == userB && message.receiverId == userA),
          )
          .toList(),
    );
  }

  static Future<List<ChatThread>> getConversationThreads() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final response = await _supabase
        .from('chat_messages')
        .select('item_id, sender_id, receiver_id, message, created_at, is_read')
        .or('sender_id.eq.$userId,receiver_id.eq.$userId')
        .order('created_at', ascending: false);

    final rows = (response as List).cast<Map<String, dynamic>>();
    final threadMap = <String, ChatThread>{};
    final unreadCounts = <String, int>{};

    final otherUserIds = <String>{};
    final itemIds = <String>{};

    for (final row in rows) {
      final itemId = row['item_id'] as String;
      final senderId = row['sender_id'] as String;
      final receiverId = row['receiver_id'] as String;
      final otherUserId = senderId == userId ? receiverId : senderId;
      final key = '$itemId|$otherUserId';

      itemIds.add(itemId);
      otherUserIds.add(otherUserId);

      final isReadValue = row['is_read'];
      final messageIsRead = isReadValue == true || isReadValue == 1;
      if (!messageIsRead && receiverId == userId) {
        unreadCounts[key] = (unreadCounts[key] ?? 0) + 1;
      }

      if (threadMap.containsKey(key)) {
        continue;
      }

      final createdAtValue = row['created_at'];
      final lastActivity = createdAtValue is DateTime
          ? createdAtValue
          : DateTime.parse(createdAtValue.toString());

      threadMap[key] = ChatThread(
        itemId: itemId,
        otherUserId: otherUserId,
        otherUserName: otherUserId,
        otherUserAvatarUrl: '',
        itemTitle: '',
        lastMessage: row['message']?.toString() ?? '',
        lastActivity: lastActivity,
        unreadCount: unreadCounts[key] ?? 0,
      );
    }

    if (otherUserIds.isNotEmpty) {
      final profiles = await _supabase
          .from('user_profiles')
          .select('id, display_name, avatar_url')
          .inFilter('id', otherUserIds.toList());

      final userNames = <String, String>{};
      final userAvatars = <String, String>{};
      for (final profile in (profiles as List).cast<Map<String, dynamic>>()) {
        final id = profile['id'] as String;
        final displayName = profile['display_name'] as String?;
        final avatarUrl = profile['avatar_url'] as String?;
        userNames[id] = displayName?.isNotEmpty == true ? displayName! : id;
        userAvatars[id] = avatarUrl?.isNotEmpty == true ? avatarUrl! : '';
      }

      for (final entry in threadMap.entries) {
        final thread = entry.value;
        final name = userNames[thread.otherUserId] ?? thread.otherUserId;
        final avatar = userAvatars[thread.otherUserId] ?? '';
        threadMap[entry.key] = ChatThread(
          itemId: thread.itemId,
          otherUserId: thread.otherUserId,
          otherUserName: name,
          otherUserAvatarUrl: avatar,
          itemTitle: thread.itemTitle,
          lastMessage: thread.lastMessage,
          lastActivity: thread.lastActivity,
          unreadCount: thread.unreadCount,
          isPinned: false,
        );
      }
    }

    if (itemIds.isNotEmpty) {
      final items = await _supabase
          .from('items')
          .select('id, title')
          .inFilter('id', itemIds.toList());

      final itemTitles = <String, String>{};
      for (final item in (items as List).cast<Map<String, dynamic>>()) {
        final id = item['id'] as String;
        final title = item['title'] as String?;
        itemTitles[id] = title?.isNotEmpty == true ? title! : 'Untitled item';
      }

      for (final entry in threadMap.entries) {
        final thread = entry.value;
        final title = itemTitles[thread.itemId] ?? 'Item conversation';
        threadMap[entry.key] = ChatThread(
          itemId: thread.itemId,
          otherUserId: thread.otherUserId,
          otherUserName: thread.otherUserName,
          otherUserAvatarUrl: thread.otherUserAvatarUrl,
          itemTitle: title,
          lastMessage: thread.lastMessage,
          lastActivity: thread.lastActivity,
          unreadCount: thread.unreadCount,
          isPinned: false,
        );
      }
    }

    final pinnedKeys = await getPinnedThreadKeys();
    for (final entry in threadMap.entries) {
      final key = '${entry.value.itemId}|${entry.value.otherUserId}';
      final isPinned = pinnedKeys.contains(key);
      threadMap[entry.key] = ChatThread(
        itemId: entry.value.itemId,
        otherUserId: entry.value.otherUserId,
        otherUserName: entry.value.otherUserName,
        otherUserAvatarUrl: entry.value.otherUserAvatarUrl,
        itemTitle: entry.value.itemTitle,
        lastMessage: entry.value.lastMessage,
        lastActivity: entry.value.lastActivity,
        unreadCount: entry.value.unreadCount,
        isPinned: isPinned,
      );
    }

    final threads = threadMap.values.toList();
    threads.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      final unreadDiff = b.unreadCount.compareTo(a.unreadCount);
      if (unreadDiff != 0) return unreadDiff;
      return b.lastActivity.compareTo(a.lastActivity);
    });

    return threads;
  }

  /// GET MESSAGES FOR ITEM

  /// GET MESSAGES FOR ITEM
  static Future<List<ChatMessage>> getMessagesForItem(String itemId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final isInvolved = await _verifyUserInvolvement(itemId, userId);
    if (!isInvolved) {
      throw Exception('Not authorized');
    }

    final response = await _supabase
        .from('chat_messages')
        .select()
        .match({'item_id': itemId})
        .order('created_at', ascending: true);

    return (response as List).map((e) => ChatMessage.fromJson(e)).toList();
  }

  /// GET CONVERSATION BETWEEN TWO USERS
  static Future<List<ChatMessage>> getConversation({
    required String itemId,
    required String otherUserId,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final response = await _supabase
        .from('chat_messages')
        .select()
        .match({'item_id': itemId})
        .or(
          'and(sender_id.eq.$userId,receiver_id.eq.$otherUserId),'
          'and(sender_id.eq.$otherUserId,receiver_id.eq.$userId)',
        )
        .order('created_at', ascending: true);

    return (response as List).map((e) => ChatMessage.fromJson(e)).toList();
  }

  /// MARK MESSAGES AS READ
  static Future<void> markMessagesAsRead({
    required String itemId,
    required String senderId,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    await _supabase.from('chat_messages').update({'is_read': true}).match({
      'item_id': itemId,
      'sender_id': senderId,
      'receiver_id': userId,
      'is_read': false,
    });
  }

  /// GET UNREAD MESSAGE COUNT
  static Future<int> getUnreadMessageCount() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final response = await _supabase.from('chat_messages').select('id').match({
      'receiver_id': userId,
      'is_read': false,
    });

    return (response as List).length;
  }

  /// GET CHAT PARTICIPANTS
  static Future<List<String>> getChatParticipants(String itemId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final isInvolved = await _verifyUserInvolvement(itemId, userId);
    if (!isInvolved) {
      throw Exception('Not authorized');
    }

    final response = await _supabase
        .from('chat_messages')
        .select('sender_id, receiver_id')
        .match({'item_id': itemId});

    final participants = <String>{};

    for (final row in (response as List)) {
      participants.add(row['sender_id']);
      participants.add(row['receiver_id']);
    }

    return participants.where((id) => id != userId).toList();
  }

  /// DELETE MESSAGE
  static Future<void> deleteMessage(String messageId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    await _supabase.from('chat_messages').delete().match({
      'id': messageId,
      'sender_id': userId,
    });
  }

  /// VERIFY USER INVOLVEMENT
  static Future<bool> _verifyUserInvolvement(
    String itemId,
    String userId,
  ) async {
    try {
      final item = await _supabase
          .from('items')
          .select('user_id, status')
          .eq('id', itemId)
          .maybeSingle();

      if (item == null) return false;
      if (item['user_id'] == userId) return true;
      if ((item['status'] as String?) == 'lost') return true;

      final claimCheck = await _supabase
          .from('claims')
          .select('id')
          .match({'item_id': itemId, 'claimant_id': userId})
          .limit(1);

      return (claimCheck as List).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// REAL-TIME MESSAGES
  static Stream<List<ChatMessage>> listenToMessages(String itemId) {
    return _supabase
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('item_id', itemId) // stream supports eq safely
        .order('created_at', ascending: true)
        .map((data) => data.map((e) => ChatMessage.fromJson(e)).toList());
  }

  /// PIN/UNPIN THREAD
  static Future<void> pinThread(String itemId, String otherUserId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    await _supabase.from('pinned_threads').upsert({
      'user_id': userId,
      'item_id': itemId,
      'other_user_id': otherUserId,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  static Future<void> unpinThread(String itemId, String otherUserId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    await _supabase
        .from('pinned_threads')
        .delete()
        .match({'user_id': userId, 'item_id': itemId, 'other_user_id': otherUserId});
  }

  static Future<Set<String>> getPinnedThreadKeys() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return {};

    final response = await _supabase
        .from('pinned_threads')
        .select('item_id, other_user_id')
        .eq('user_id', userId);

    final keys = <String>{};
    for (final row in (response as List).cast<Map<String, dynamic>>()) {
      final itemId = row['item_id'] as String;
      final otherUserId = row['other_user_id'] as String;
      keys.add('$itemId|$otherUserId');
    }
    return keys;
  }

  /// TYPING INDICATORS
  static Future<void> setTypingStatus(String itemId, String otherUserId, bool isTyping) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    await _supabase.from('typing_status').upsert({
      'user_id': userId,
      'item_id': itemId,
      'other_user_id': otherUserId,
      'is_typing': isTyping,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  static Stream<bool> listenToTypingStatus(String itemId, String otherUserId) {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return Stream.value(false);

    final typingStream = _supabase
        .from('typing_status')
        .stream(primaryKey: ['user_id', 'item_id', 'other_user_id']);

    return typingStream.map(
      (data) {
        final relevant = (data as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .where((row) {
              return row['user_id'] == otherUserId &&
                  row['item_id'] == itemId &&
                  row['other_user_id'] == userId;
            })
            .toList();
        if (relevant.isEmpty) return false;
        final row = relevant.first;
        final isTyping = row['is_typing'] as bool? ?? false;
        final updatedAt = DateTime.parse(row['updated_at']);
        // Consider typing expired if older than 10 seconds
        if (DateTime.now().difference(updatedAt).inSeconds > 10) return false;
        return isTyping;
      },
    );
  }
}



