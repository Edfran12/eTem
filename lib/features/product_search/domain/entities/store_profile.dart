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
    this.logoUrl = '',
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
  final String logoUrl;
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
        logoUrl: d.storeLogoUrl,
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
      );
    }).toList()
      ..sort((a, b) => a.distanceInKm.compareTo(b.distanceInKm));
  }
}
