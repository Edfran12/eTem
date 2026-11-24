import 'package:cloud_firestore/cloud_firestore.dart';

class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.participants,
    required this.customerUid,
    required this.customerName,
    required this.storeOwnerUid,
    required this.storeName,
    this.storeLogoUrl = '',
    this.lastMessageText = '',
    this.lastSenderUid = '',
    this.lastProductId = '',
    this.lastProductName = '',
    this.unreadCounts = const {},
    this.lastMessageAt,
  });

  final String id;
  final List<String> participants;
  final String customerUid;
  final String customerName;
  final String storeOwnerUid;
  final String storeName;
  final String storeLogoUrl;
  final String lastMessageText;
  final String lastSenderUid;
  final String lastProductId;
  final String lastProductName;
  final Map<String, int> unreadCounts;
  final DateTime? lastMessageAt;

  static String buildConversationId(String customerUid, String storeOwnerUid) =>
      '${customerUid.trim()}_${storeOwnerUid.trim()}';

  int unreadCountFor(String uid) => unreadCounts[uid] ?? 0;

  String counterpartyNameFor(String currentUid) {
    if (currentUid == storeOwnerUid) {
      return customerName.trim().isNotEmpty ? customerName : 'Cliente eTem';
    }
    return storeName.trim().isNotEmpty ? storeName : 'Loja';
  }

  String counterpartyRoleLabelFor(String currentUid) =>
      currentUid == storeOwnerUid ? 'Cliente' : 'Loja';

  static DateTime? _parseDate(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  factory ChatConversation.fromMap(String id, Map<String, dynamic> data) {
    final rawCounts = data['unreadCounts'];
    final parsedCounts = <String, int>{};
    if (rawCounts is Map) {
      for (final entry in rawCounts.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        if (value is num) {
          parsedCounts[key] = value.toInt();
        }
      }
    }

    return ChatConversation(
      id: id,
      participants: List<String>.from(data['participants'] as List? ?? const []),
      customerUid: data['customerUid'] as String? ?? '',
      customerName: data['customerName'] as String? ?? '',
      storeOwnerUid: data['storeOwnerUid'] as String? ?? '',
      storeName: data['storeName'] as String? ?? '',
      storeLogoUrl: data['storeLogoUrl'] as String? ?? '',
      lastMessageText: data['lastMessageText'] as String? ?? '',
      lastSenderUid: data['lastSenderUid'] as String? ?? '',
      lastProductId: data['lastProductId'] as String? ?? '',
      lastProductName: data['lastProductName'] as String? ?? '',
      unreadCounts: parsedCounts,
      lastMessageAt: _parseDate(data['lastMessageAt']),
    );
  }
}
