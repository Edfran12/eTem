import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/media_asset.dart';

class MediaAssetRepository {
  MediaAssetRepository._();

  static const _collectionName = 'mediaAssets';
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(_collectionName);

  /// Registra um novo ativo de mídia no Firestore
  static Future<MediaAsset> saveAsset(MediaAsset asset) async {
    final docRef = await _collection.add(asset.toMap());
    return MediaAsset(
      id: docRef.id,
      imageUrl: asset.imageUrl,
      publicId: asset.publicId,
      userId: asset.userId,
      productId: asset.productId,
      type: asset.type,
      createdAt: asset.createdAt,
      fileName: asset.fileName,
    );
  }

  /// Retorna imagens paginadas para um usuário específico ou todas (se admin)
  static Future<List<MediaAsset>> getAssets({
    required String userId,
    bool isAdmin = false,
    String? type,
    int limit = 16,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) async {
    Query<Map<String, dynamic>> query = _collection;

    // Se não for admin global, restringe estritamente ao userId do anunciante
    if (!isAdmin) {
      query = query.where('userId', isEqualTo: userId);
    }

    if (type != null && type.isNotEmpty && type != 'all') {
      query = query.where('type', isEqualTo: type);
    }

    query = query.orderBy('createdAt', descending: true).limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    return snapshot.docs.map((doc) => MediaAsset.fromFirestore(doc)).toList();
  }

  /// Busca um snapshot para controle fino de paginação por cursor
  static Future<QuerySnapshot<Map<String, dynamic>>> getAssetsSnapshot({
    required String userId,
    bool isAdmin = false,
    String? type,
    int limit = 16,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) async {
    Query<Map<String, dynamic>> query = _collection;

    if (!isAdmin) {
      query = query.where('userId', isEqualTo: userId);
    }

    if (type != null && type.isNotEmpty && type != 'all') {
      query = query.where('type', isEqualTo: type);
    }

    query = query.orderBy('createdAt', descending: true).limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    return query.get();
  }
}

