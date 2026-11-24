import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../product_search/domain/entities/product.dart';
import '../../domain/entities/store_account_profile.dart';

abstract interface class StoreManagementRepository {
  Future<StoreAccountProfile?> getProfile(String ownerUid);

  Stream<StoreAccountProfile?> watchProfile(String ownerUid);

  Stream<List<Product>> watchProductsForOwner(String ownerUid);

  Stream<List<Product>> watchPublishedProductsForOwner(String ownerUid);

  Stream<List<Product>> watchPublishedProducts();

  Future<void> saveProfile({
    required String ownerUid,
    required StoreAccountProfile profile,
  });

  Future<void> saveProduct(Product product, {String? productId});

  Future<void> saveProductOrder(List<Product> products);

  Future<void> setProductPublished(String productId, bool published);

  Future<void> deleteProduct(String productId);
}

class StoreRepository implements StoreManagementRepository {
  StoreRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static const _profilesCollection = 'storeProfiles';
  static const _productsCollection = 'storeProducts';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _profiles =>
      _firestore.collection(_profilesCollection);

  CollectionReference<Map<String, dynamic>> get _products =>
      _firestore.collection(_productsCollection);

  @override
  Future<StoreAccountProfile?> getProfile(String ownerUid) async {
    final snapshot = await _profiles.doc(ownerUid).get();
    final data = snapshot.data();
    return data == null ? null : StoreAccountProfile.fromMap(data);
  }

  @override
  Stream<StoreAccountProfile?> watchProfile(String ownerUid) =>
      _profiles.doc(ownerUid).snapshots().map((snapshot) {
        final data = snapshot.data();
        return data == null ? null : StoreAccountProfile.fromMap(data);
      });

  /// Escuta os perfis públicos das lojas (foto de perfil, CEP, nota, etc.)
  /// para garantir exibição atualizada na tela inicial.
  Stream<Map<String, StoreAccountProfile>> watchStoreProfiles() =>
      _profiles.snapshots().map((snapshot) {
        final result = <String, StoreAccountProfile>{};
        for (final doc in snapshot.docs) {
          try {
            result[doc.id] = StoreAccountProfile.fromMap(doc.data());
          } catch (_) {
            // Ignora documentos legados ou inválidos sem quebrar a listagem.
          }
        }
        return result;
      });

  @override
  Stream<List<Product>> watchProductsForOwner(String ownerUid) => _products
      .where('ownerUid', isEqualTo: ownerUid)
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs
                .map(
                  (document) => Product.fromMap(document.id, document.data()),
                )
                .toList()
              ..sort((first, second) {
                final order = first.sortOrder.compareTo(second.sortOrder);
                return order != 0 ? order : first.name.compareTo(second.name);
              }),
      );

  @override
  Stream<List<Product>> watchPublishedProductsForOwner(String ownerUid) =>
      _products
          .where('ownerUid', isEqualTo: ownerUid)
          .where('published', isEqualTo: true)
          .snapshots()
          .map(
            (snapshot) =>
                snapshot.docs
                    .map(
                      (document) =>
                          Product.fromMap(document.id, document.data()),
                    )
                    .toList()
                  ..sort((first, second) {
                    final order = first.sortOrder.compareTo(second.sortOrder);
                    return order != 0
                        ? order
                        : first.name.compareTo(second.name);
                  }),
          );

  @override
  Stream<List<Product>> watchPublishedProducts() => _products
      .where('published', isEqualTo: true)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((document) => Product.fromMap(document.id, document.data()))
            .where((product) => product.ownerUid.trim().isNotEmpty)
            .toList(),
      );

  @override
  Future<void> saveProfile({
    required String ownerUid,
    required StoreAccountProfile profile,
  }) async {
    await _profiles.doc(ownerUid).set({
      ...profile.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final products = await _products
        .where('ownerUid', isEqualTo: ownerUid)
        .get();
    for (var start = 0; start < products.docs.length; start += 450) {
      final batch = _firestore.batch();
      for (final document in products.docs.skip(start).take(450)) {
        batch.update(document.reference, {
          'store': profile.name,
          'neighborhood': profile.neighborhood,
          'city': profile.city,
          'storePhone': profile.phone,
          'storeAddress': profile.address,
          'storePostalCode': profile.postalCode,
          'storeLatitude': profile.latitude,
          'storeLongitude': profile.longitude,
          'storeRating': profile.rating,
          'storeReviewCount': profile.reviewCount,
          'storeDescription': profile.description,
          'storeStory': profile.storeStory,
          'storeLogoUrl': profile.logoUrl,
          'storeCoverPhotoUrl': profile.coverPhotoUrl,
          'storeImageKind': profile.imageKind,
          'storePrimaryColorValue': profile.primaryColorValue,
          'storeSecondaryColorValue': profile.secondaryColorValue,
          'storeBannerTitle': profile.bannerTitle,
          'storeBannerDescription': profile.bannerDescription,
          'storeCategoryOrder': profile.categoryOrder,
          'storeFeaturedProductIds': profile.featuredProductIds,
          'storeDirectorName1': profile.directorName1,
          'storeDirectorRole1': profile.directorRole1,
          'storeDirectorPhotoUrl1': profile.directorPhotoUrl1,
          'storeDirectorName2': profile.directorName2,
          'storeDirectorRole2': profile.directorRole2,
          'storeDirectorPhotoUrl2': profile.directorPhotoUrl2,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
  }

  @override
  Future<void> saveProduct(Product product, {String? productId}) async {
    final data = {
      ...product.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    final reference = productId == null
        ? _products.doc()
        : _products.doc(productId);
    if (productId == null) data['createdAt'] = FieldValue.serverTimestamp();
    await reference.set(data, SetOptions(merge: productId != null));
  }

  @override
  Future<void> saveProductOrder(List<Product> products) async {
    for (var start = 0; start < products.length; start += 450) {
      final batch = _firestore.batch();
      final end = (start + 450).clamp(0, products.length);
      for (var index = start; index < end; index++) {
        batch.update(_products.doc(products[index].id), {
          'sortOrder': index,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
  }

  @override
  Future<void> setProductPublished(String productId, bool published) =>
      _products.doc(productId).update({
        'published': published,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> deleteProduct(String productId) =>
      _products.doc(productId).delete();
}
