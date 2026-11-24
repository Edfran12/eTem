import 'product.dart';

class StoreProfile {
  const StoreProfile({
    required this.name,
    required this.products,
    required this.neighborhood,
    required this.city,
    required this.distanceInKm,
    this.hasDistance = true,
    this.description = '',
    this.storeStory = '',
    this.phone = '',
    this.address = '',
    this.postalCode = '',
    this.latitude,
    this.longitude,
    this.logoUrl = '',
    this.coverPhotoUrl = '',
    this.imageKind = 'auto',
    this.ownerUid = '',
    this.primaryColorValue = 0xFF15B976,
    this.secondaryColorValue = 0xFF073B3A,
    this.bannerTitle = '',
    this.bannerDescription = '',
    this.categoryOrder = const [],
    this.featuredProductIds = const [],
    this.directorName1 = '',
    this.directorRole1 = '',
    this.directorPhotoUrl1 = '',
    this.directorName2 = '',
    this.directorRole2 = '',
    this.directorPhotoUrl2 = '',
    this.promoCardTitle1 = '',
    this.promoCardDescription1 = '',
    this.promoCardBadge1 = '',
    this.promoCardPhotoUrl1 = '',
    this.promoCardTitle2 = '',
    this.promoCardDescription2 = '',
    this.promoCardBadge2 = '',
    this.promoCardPhotoUrl2 = '',
    this.rating = 0.0,
    this.reviewCount = 0,
  });

  final String name;
  final List<Product> products;
  final String neighborhood;
  final String city;
  final double distanceInKm;
  final bool hasDistance;
  final String description;
  final String storeStory;
  final String phone;
  final String address;
  final String postalCode;
  final double? latitude;
  final double? longitude;
  final String logoUrl;
  final String coverPhotoUrl;
  final String imageKind;
  final String ownerUid;
  final int primaryColorValue;
  final int secondaryColorValue;
  final String bannerTitle;
  final String bannerDescription;
  final List<String> categoryOrder;
  final List<String> featuredProductIds;
  final String directorName1;
  final String directorRole1;
  final String directorPhotoUrl1;
  final String directorName2;
  final String directorRole2;
  final String directorPhotoUrl2;
  final String promoCardTitle1;
  final String promoCardDescription1;
  final String promoCardBadge1;
  final String promoCardPhotoUrl1;
  final String promoCardTitle2;
  final String promoCardDescription2;
  final String promoCardBadge2;
  final String promoCardPhotoUrl2;
  final double rating;
  final int reviewCount;

  List<String> get categories {
    final cats = products.map((p) => p.category).toSet();
    final ordered = categoryOrder.where(cats.remove).toList();
    final remaining = cats.toList()..sort();
    return [...ordered, ...remaining];
  }

  List<Product> get featuredProducts {
    if (featuredProductIds.isEmpty) return products.take(4).toList();
    final featured = featuredProductIds
        .map((id) => products.where((p) => p.id == id).firstOrNull)
        .whereType<Product>()
        .toList();
    return featured.isEmpty ? products.take(4).toList() : featured;
  }

  static List<StoreProfile> fromProducts(Iterable<Product> products) {
    final grouped = <String, List<Product>>{};
    for (final product in products) {
      final key = product.ownerUid.isEmpty
          ? 'demo:${product.store.toLowerCase()}'
          : 'owner:${product.ownerUid}';
      grouped.putIfAbsent(key, () => []).add(product);
    }

    return grouped.entries.map((entry) {
      final orderedProducts = entry.value
        ..sort((a, b) {
          final order = a.sortOrder.compareTo(b.sortOrder);
          return order != 0 ? order : a.name.compareTo(b.name);
        });
      final storeProducts = List<Product>.unmodifiable(orderedProducts);
      final nearest = storeProducts.reduce(
        (a, b) => a.distanceInKm <= b.distanceInKm ? a : b,
      );
      final d = storeProducts.first;
      final resolvedLogoUrl = storeProducts
          .map((p) => p.storeLogoUrl.trim())
          .firstWhere((url) => url.isNotEmpty, orElse: () => d.storeLogoUrl);
      final resolvedCoverPhotoUrl = storeProducts
          .map((p) => p.storeCoverPhotoUrl.trim())
          .firstWhere(
            (url) => url.isNotEmpty,
            orElse: () => d.storeCoverPhotoUrl,
          );
      final resolvedImageKind = storeProducts
          .map((p) => p.storeImageKind.trim())
          .firstWhere(
            (kind) => kind.isNotEmpty && kind != 'auto',
            orElse: () => d.storeImageKind,
          );
      final resolvedPostalCode = storeProducts
          .map((p) => p.storePostalCode.trim())
          .firstWhere(
            (cep) => cep.isNotEmpty,
            orElse: () => d.storePostalCode,
          );
      final latProduct = storeProducts
          .where((p) => p.storeLatitude != null && p.storeLongitude != null)
          .firstOrNull;
      final ratedProduct = storeProducts
          .where((p) => p.storeReviewCount > 0)
          .firstOrNull;
      return StoreProfile(
        name: d.store,
        products: storeProducts,
        neighborhood: nearest.neighborhood,
        city: nearest.city,
        distanceInKm: nearest.distanceInKm,
        hasDistance: nearest.hasDistance,
        description: d.storeDescription,
        storeStory: d.storeStory,
        phone: d.storePhone,
        address: d.storeAddress,
        postalCode: resolvedPostalCode,
        latitude: latProduct?.storeLatitude ?? d.storeLatitude,
        longitude: latProduct?.storeLongitude ?? d.storeLongitude,
        logoUrl: resolvedLogoUrl,
        coverPhotoUrl: resolvedCoverPhotoUrl,
        imageKind: resolvedImageKind,
        ownerUid: d.ownerUid,
        primaryColorValue: d.storePrimaryColorValue,
        secondaryColorValue: d.storeSecondaryColorValue,
        bannerTitle: d.storeBannerTitle,
        bannerDescription: d.storeBannerDescription,
        categoryOrder: d.storeCategoryOrder,
        featuredProductIds: d.storeFeaturedProductIds,
        directorName1: d.storeDirectorName1,
        directorRole1: d.storeDirectorRole1,
        directorPhotoUrl1: d.storeDirectorPhotoUrl1,
        directorName2: d.storeDirectorName2,
        directorRole2: d.storeDirectorRole2,
        directorPhotoUrl2: d.storeDirectorPhotoUrl2,
        promoCardTitle1: d.storePromoCardTitle1,
        promoCardDescription1: d.storePromoCardDescription1,
        promoCardBadge1: d.storePromoCardBadge1,
        promoCardPhotoUrl1: d.storePromoCardPhotoUrl1,
        promoCardTitle2: d.storePromoCardTitle2,
        promoCardDescription2: d.storePromoCardDescription2,
        promoCardBadge2: d.storePromoCardBadge2,
        promoCardPhotoUrl2: d.storePromoCardPhotoUrl2,
        rating: ratedProduct?.storeRating ?? d.storeRating,
        reviewCount: ratedProduct?.storeReviewCount ?? d.storeReviewCount,
    );
  }).toList()
    ..sort((a, b) => a.distanceInKm.compareTo(b.distanceInKm));
}

StoreProfile copyWith({
  String? name,
  List<Product>? products,
  String? neighborhood,
  String? city,
  double? distanceInKm,
  bool? hasDistance,
  String? description,
  String? storeStory,
  String? phone,
  String? address,
  String? postalCode,
  double? latitude,
  double? longitude,
  String? logoUrl,
  String? coverPhotoUrl,
  String? imageKind,
  String? ownerUid,
  int? primaryColorValue,
  int? secondaryColorValue,
  String? bannerTitle,
  String? bannerDescription,
  List<String>? categoryOrder,
  List<String>? featuredProductIds,
  String? directorName1,
  String? directorRole1,
  String? directorPhotoUrl1,
  String? directorName2,
  String? directorRole2,
  String? directorPhotoUrl2,
  String? promoCardTitle1,
  String? promoCardDescription1,
  String? promoCardBadge1,
  String? promoCardPhotoUrl1,
  String? promoCardTitle2,
  String? promoCardDescription2,
  String? promoCardBadge2,
  String? promoCardPhotoUrl2,
  double? rating,
  int? reviewCount,
}) {
  return StoreProfile(
    name: name ?? this.name,
    products: products ?? this.products,
    neighborhood: neighborhood ?? this.neighborhood,
    city: city ?? this.city,
    distanceInKm: distanceInKm ?? this.distanceInKm,
    hasDistance: hasDistance ?? this.hasDistance,
    description: description ?? this.description,
    storeStory: storeStory ?? this.storeStory,
    phone: phone ?? this.phone,
    address: address ?? this.address,
    postalCode: postalCode ?? this.postalCode,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    logoUrl: logoUrl ?? this.logoUrl,
    coverPhotoUrl: coverPhotoUrl ?? this.coverPhotoUrl,
    imageKind: imageKind ?? this.imageKind,
    ownerUid: ownerUid ?? this.ownerUid,
    primaryColorValue: primaryColorValue ?? this.primaryColorValue,
    secondaryColorValue: secondaryColorValue ?? this.secondaryColorValue,
    bannerTitle: bannerTitle ?? this.bannerTitle,
    bannerDescription: bannerDescription ?? this.bannerDescription,
    categoryOrder: categoryOrder ?? this.categoryOrder,
    featuredProductIds: featuredProductIds ?? this.featuredProductIds,
    directorName1: directorName1 ?? this.directorName1,
    directorRole1: directorRole1 ?? this.directorRole1,
    directorPhotoUrl1: directorPhotoUrl1 ?? this.directorPhotoUrl1,
    directorName2: directorName2 ?? this.directorName2,
    directorRole2: directorRole2 ?? this.directorRole2,
    directorPhotoUrl2: directorPhotoUrl2 ?? this.directorPhotoUrl2,
    promoCardTitle1: promoCardTitle1 ?? this.promoCardTitle1,
    promoCardDescription1: promoCardDescription1 ?? this.promoCardDescription1,
    promoCardBadge1: promoCardBadge1 ?? this.promoCardBadge1,
    promoCardPhotoUrl1: promoCardPhotoUrl1 ?? this.promoCardPhotoUrl1,
    promoCardTitle2: promoCardTitle2 ?? this.promoCardTitle2,
    promoCardDescription2: promoCardDescription2 ?? this.promoCardDescription2,
    promoCardBadge2: promoCardBadge2 ?? this.promoCardBadge2,
    promoCardPhotoUrl2: promoCardPhotoUrl2 ?? this.promoCardPhotoUrl2,
    rating: rating ?? this.rating,
    reviewCount: reviewCount ?? this.reviewCount,
  );
}
}
