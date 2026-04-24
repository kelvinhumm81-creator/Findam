import 'package:supabase_flutter/supabase_flutter.dart';

class FindamUser {
  final String id;
  final String? displayName;
  final String? email;
  final String? phone;
  final String? avatarUrl;
  final String? bio;
  final String? location;
  final String availabilityStatus;
  final List<String> skills;
  final bool notificationPush;
  final bool notificationEmail;
  final bool notificationSms;
  final bool isVerified;
  final int trustScore;
  final int totalItemsFound;
  final int totalItemsLost;
  final bool isActive;
  final DateTime? lastActiveAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  FindamUser({
    required this.id,
    this.displayName,
    this.email,
    this.phone,
    this.avatarUrl,
    this.bio,
    this.location,
    this.availabilityStatus = 'available',
    this.skills = const [],
    this.notificationPush = true,
    this.notificationEmail = true,
    this.notificationSms = false,
    this.isVerified = false,
    this.trustScore = 100,
    this.totalItemsFound = 0,
    this.totalItemsLost = 0,
    this.isActive = false,
    this.lastActiveAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory FindamUser.fromJson(Map<String, dynamic> json) {
    return FindamUser(
      id: json['id'],
      displayName: json['display_name'],
      email: json['email'],
      phone: json['phone'],
      avatarUrl: json['avatar_url'],
      bio: json['bio'],
      location: json['location'],
      availabilityStatus: json['availability_status'] ?? 'available',
      skills: List<String>.from(json['skills'] ?? []),
      notificationPush: json['notification_push'] ?? true,
      notificationEmail: json['notification_email'] ?? true,
      notificationSms: json['notification_sms'] ?? false,
      isVerified: json['is_verified'] ?? false,
      trustScore: json['trust_score'] ?? 100,
      totalItemsFound: json['total_items_found'] ?? 0,
      totalItemsLost: json['total_items_lost'] ?? 0,
      isActive: json['is_active'] ?? false,
      lastActiveAt: json['last_active_at'] != null ? DateTime.parse(json['last_active_at']) : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'display_name': displayName,
      'email': email,
      'phone': phone,
      'avatar_url': avatarUrl,
      'bio': bio,
      'location': location,
      'availability_status': availabilityStatus,
      'skills': skills,
      'notification_push': notificationPush,
      'notification_email': notificationEmail,
      'notification_sms': notificationSms,
      'is_verified': isVerified,
      'trust_score': trustScore,
      'total_items_found': totalItemsFound,
      'total_items_lost': totalItemsLost,
      'is_active': isActive,
      'last_active_at': lastActiveAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

enum ItemStatus { lost, found, claimed, returned }

class Item {
  final String id;
  final String userId;
  final String title;
  final String? description;
  final String category;
  final ItemStatus status;
  final String? location;
  final double? latitude;
  final double? longitude;
  final DateTime? dateFound;
  final DateTime? dateLost;
  final double? rewardAmount;
  final String? contactInfo;
  final List<String> imageUrls;
  final DateTime createdAt;
  final DateTime updatedAt;

  Item({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    required this.category,
    this.status = ItemStatus.lost,
    this.location,
    this.latitude,
    this.longitude,
    this.dateFound,
    this.dateLost,
    this.rewardAmount,
    this.contactInfo,
    this.imageUrls = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  factory Item.fromJson(Map<String, dynamic> json) {
    return Item(
      id: json['id'],
      userId: json['user_id'],
      title: json['title'],
      description: json['description'],
      category: json['category'],
      status: ItemStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status'],
        orElse: () => ItemStatus.lost,
      ),
      location: json['location'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      dateFound: json['date_found'] != null ? DateTime.parse(json['date_found']) : null,
      dateLost: json['date_lost'] != null ? DateTime.parse(json['date_lost']) : null,
      rewardAmount: json['reward_amount']?.toDouble(),
      contactInfo: json['contact_info'],
      imageUrls: List<String>.from(json['image_urls'] ?? []),
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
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
      'image_urls': imageUrls,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

enum ClaimStatus { pending, approved, rejected, disputed }

class Claim {
  final String id;
  final String itemId;
  final String claimantId;
  final String description;
  final String? proofOfOwnership;
  final ClaimStatus status;
  final String? adminNotes;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Claim({
    required this.id,
    required this.itemId,
    required this.claimantId,
    required this.description,
    this.proofOfOwnership,
    this.status = ClaimStatus.pending,
    this.adminNotes,
    this.reviewedBy,
    this.reviewedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Claim.fromJson(Map<String, dynamic> json) {
    return Claim(
      id: json['id'],
      itemId: json['item_id'],
      claimantId: json['claimant_id'],
      description: json['description'],
      proofOfOwnership: json['proof_of_ownership'],
      status: ClaimStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status'],
        orElse: () => ClaimStatus.pending,
      ),
      adminNotes: json['admin_notes'],
      reviewedBy: json['reviewed_by'],
      reviewedAt: json['reviewed_at'] != null ? DateTime.parse(json['reviewed_at']) : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'item_id': itemId,
      'claimant_id': claimantId,
      'description': description,
      'proof_of_ownership': proofOfOwnership,
      'status': status.toString().split('.').last,
      'admin_notes': adminNotes,
      'reviewed_by': reviewedBy,
      'reviewed_at': reviewedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

enum ChatMessageType { text, image, video, audio, file }

class ChatMessage {
  final String id;
  final String itemId;
  final String senderId;
  final String receiverId;
  final String message;
  final ChatMessageType messageType;
  final String? attachmentUrl;
  final String? mimeType;
  final bool isEncrypted;
  final String? encryptionIv;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;

  ChatMessage({
    required this.id,
    required this.itemId,
    required this.senderId,
    required this.receiverId,
    required this.message,
    this.messageType = ChatMessageType.text,
    this.attachmentUrl,
    this.mimeType,
    this.isEncrypted = false,
    this.encryptionIv,
    this.isRead = false,
    this.readAt,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'],
      itemId: json['item_id'],
      senderId: json['sender_id'],
      receiverId: json['receiver_id'],
      message: json['message'],
      messageType: ChatMessageType.values.firstWhere(
        (e) => e.toString().split('.').last == (json['message_type'] ?? 'text'),
        orElse: () => ChatMessageType.text,
      ),
      attachmentUrl: json['attachment_url'],
      mimeType: json['mime_type'],
      isEncrypted: json['is_encrypted'] ?? false,
      encryptionIv: json['encryption_iv'],
      isRead: json['is_read'] ?? false,
      readAt: json['read_at'] != null ? DateTime.parse(json['read_at']) : null,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'item_id': itemId,
      'sender_id': senderId,
      'receiver_id': receiverId,
      'message': message,
      'message_type': messageType.toString().split('.').last,
      'attachment_url': attachmentUrl,
      'mime_type': mimeType,
      'is_encrypted': isEncrypted,
      'encryption_iv': encryptionIv,
      'is_read': isRead,
      'read_at': readAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}

enum RewardStatus { pending, released, cancelled }

class Reward {
  final String id;
  final String itemId;
  final double amount;
  final RewardStatus status;
  final String? paymentMethod;
  final String? transactionId;
  final DateTime? releasedAt;
  final DateTime createdAt;

  Reward({
    required this.id,
    required this.itemId,
    required this.amount,
    this.status = RewardStatus.pending,
    this.paymentMethod,
    this.transactionId,
    this.releasedAt,
    required this.createdAt,
  });

  factory Reward.fromJson(Map<String, dynamic> json) {
    return Reward(
      id: json['id'],
      itemId: json['item_id'],
      amount: json['amount'].toDouble(),
      status: RewardStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status'],
        orElse: () => RewardStatus.pending,
      ),
      paymentMethod: json['payment_method'],
      transactionId: json['transaction_id'],
      releasedAt: json['released_at'] != null ? DateTime.parse(json['released_at']) : null,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'item_id': itemId,
      'amount': amount,
      'status': status.toString().split('.').last,
      'payment_method': paymentMethod,
      'transaction_id': transactionId,
      'released_at': releasedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }
}

enum TransactionStatus { pending, held, released, cancelled, disputed, failed }

enum TransactionType { reward_payment, payout, refund }

class PaymentTransaction {
  final String id;
  final String rewardId;
  final String itemId;
  final String payerId;
  final String? receiverId;
  final double amount;
  final double commission;
  final TransactionType type;
  final TransactionStatus status;
  final String? fapshiReference;
  final String? payoutReference;
  final DateTime? heldAt;
  final DateTime? releasedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  PaymentTransaction({
    required this.id,
    required this.rewardId,
    required this.itemId,
    required this.payerId,
    required this.receiverId,
    required this.amount,
    this.commission = 0,
    this.type = TransactionType.reward_payment,
    this.status = TransactionStatus.pending,
    this.fapshiReference,
    this.payoutReference,
    this.heldAt,
    this.releasedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PaymentTransaction.fromJson(Map<String, dynamic> json) {
    return PaymentTransaction(
      id: json['id'],
      rewardId: json['reward_id'],
      itemId: json['item_id'],
      payerId: json['payer_id'],
      receiverId: json['receiver_id'] as String?,
      amount: (json['amount'] as num).toDouble(),
      commission: (json['commission'] as num?)?.toDouble() ?? 0,
      type: TransactionType.values.firstWhere(
        (e) => e.toString().split('.').last == json['type'],
        orElse: () => TransactionType.reward_payment,
      ),
      status: TransactionStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status'],
        orElse: () => TransactionStatus.pending,
      ),
      fapshiReference: json['fapshi_reference'],
      payoutReference: json['payout_reference'],
      heldAt: json['held_at'] != null ? DateTime.parse(json['held_at']) : null,
      releasedAt: json['released_at'] != null ? DateTime.parse(json['released_at']) : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  PaymentTransaction copyWith({
    String? id,
    String? rewardId,
    String? itemId,
    String? payerId,
    String? receiverId,
    double? amount,
    double? commission,
    TransactionType? type,
    TransactionStatus? status,
    String? fapshiReference,
    String? payoutReference,
    DateTime? heldAt,
    DateTime? releasedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PaymentTransaction(
      id: id ?? this.id,
      rewardId: rewardId ?? this.rewardId,
      itemId: itemId ?? this.itemId,
      payerId: payerId ?? this.payerId,
      receiverId: receiverId ?? this.receiverId,
      amount: amount ?? this.amount,
      commission: commission ?? this.commission,
      type: type ?? this.type,
      status: status ?? this.status,
      fapshiReference: fapshiReference ?? this.fapshiReference,
      payoutReference: payoutReference ?? this.payoutReference,
      heldAt: heldAt ?? this.heldAt,
      releasedAt: releasedAt ?? this.releasedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reward_id': rewardId,
      'item_id': itemId,
      'payer_id': payerId,
      'receiver_id': receiverId,
      'amount': amount,
      'commission': commission,
      'type': type.toString().split('.').last,
      'status': status.toString().split('.').last,
      'fapshi_reference': fapshiReference,
      'payout_reference': payoutReference,
      'held_at': heldAt?.toIso8601String(),
      'released_at': releasedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

class Category {
  final String id;
  final String name;
  final String? icon;
  final String? color;
  final bool isActive;
  final DateTime createdAt;

  Category({
    required this.id,
    required this.name,
    this.icon,
    this.color,
    this.isActive = true,
    required this.createdAt,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'],
      name: json['name'],
      icon: json['icon'],
      color: json['color'],
      isActive: json['is_active'] ?? true,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'color': color,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class Notification {
  final String id;
  final String userId;
  final String title;
  final String message;
  final String type;
  final String? relatedItemId;
  final bool isRead;
  final DateTime createdAt;

  Notification({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    this.relatedItemId,
    this.isRead = false,
    required this.createdAt,
  });

  factory Notification.fromJson(Map<String, dynamic> json) {
    return Notification(
      id: json['id'],
      userId: json['user_id'],
      title: json['title'],
      message: json['message'],
      type: json['type'],
      relatedItemId: json['related_item_id'],
      isRead: json['is_read'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'message': message,
      'type': type,
      'related_item_id': relatedItemId,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }
}