import 'package:cloud_firestore/cloud_firestore.dart';

class MediaAsset {
  const MediaAsset({
    required this.id,
    required this.imageUrl,
    required this.publicId,
    required this.userId,
    this.productId,
    required this.type,
    required this.createdAt,
    this.fileName,
  });

  final String id;
  final String imageUrl;
  final String publicId;
  final String userId;
  final String? productId;
  final String type; // 'banner', 'produto', 'perfil', 'categoria'
  final DateTime createdAt;
  final String? fileName;

  Map<String, dynamic> toMap() {
    return {
      'imageUrl': imageUrl,
      'publicId': publicId,
      'userId': userId,
      if (productId != null) 'productId': productId,
      'type': type,
      'createdAt': Timestamp.fromDate(createdAt),
      if (fileName != null) 'fileName': fileName,
    };
  }

  factory MediaAsset.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final rawDate = data['createdAt'];
    DateTime date;
    if (rawDate is Timestamp) {
      date = rawDate.toDate();
    } else if (rawDate is String) {
      date = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      date = DateTime.now();
    }

    return MediaAsset(
      id: doc.id,
      imageUrl: data['imageUrl'] as String? ?? '',
      publicId: data['publicId'] as String? ?? '',
      userId: data['userId'] as String? ?? '',
      productId: data['productId'] as String?,
      type: data['type'] as String? ?? 'banner',
      createdAt: date,
      fileName: data['fileName'] as String?,
    );
  }
}

