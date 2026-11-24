import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderUid,
    required this.senderName,
    required this.text,
    required this.createdAt,
    this.productId = '',
    this.productName = '',
    this.productPrice = '',
    this.productImageUrl = '',
    this.readBy = const [],
  });

  final String id;
  final String senderUid;
  final String senderName;
  final String text;
  final DateTime createdAt;
  final String productId;
  final String productName;
  final String productPrice;
  final String productImageUrl;
  final List<String> readBy;

  bool get hasProductReference =>
      productId.trim().isNotEmpty || productName.trim().isNotEmpty;

  static DateTime _parseDate(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw) ?? DateTime.now();
    return DateTime.now();
  }

  factory ChatMessage.fromMap(String id, Map<String, dynamic> data) {
    return ChatMessage(
      id: id,
      senderUid: data['senderUid'] as String? ?? '',
      senderName: data['senderName'] as String? ?? '',
      text: data['text'] as String? ?? '',
      createdAt: _parseDate(data['createdAt']),
      productId: data['productId'] as String? ?? '',
      productName: data['productName'] as String? ?? '',
      productPrice: data['productPrice'] as String? ?? '',
      productImageUrl: data['productImageUrl'] as String? ?? '',
      readBy: List<String>.from(data['readBy'] as List? ?? const []),
    );
  }

  Map<String, dynamic> toMap() => {
    'senderUid': senderUid,
    'senderName': senderName,
    'text': text,
    'productId': productId,
    'productName': productName,
    'productPrice': productPrice,
    'productImageUrl': productImageUrl,
    'readBy': readBy,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}
