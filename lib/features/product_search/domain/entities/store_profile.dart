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
    this.phone = '',
    this.address = '',
    this.logoUrl = '',
    this.ownerUid = '',
    this.primaryColorValue = 0xFF15B976,
    this.secondaryColorValue = 0xFF073B3A,
    this.bannerTitle = '',
    this.bannerDescription = '',
    this.categoryOrder = const [],
  });

  final String name;
  final List<Product> products;
  final String neighborhood;
  final String city;
  final double distanceInKm;
  final bool hasDistance;
  final String description;
  final String phone;
  final String address;
  final String logoUrl;
  final String ownerUid;
  final int primaryColorValue;
  final int secondaryColorValue;
  final String bannerTitle;
  final String bannerDescription;
  final List<String> categoryOrder;

  List<String> get categories {
    final categories = products.map((product) => product.category).toSet();
    final ordered = categoryOrder.where(categories.remove).toList();
    final remaining = categories.toList()..sort();
    return [...ordered, ...remaining];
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
        ..sort((first, second) {
          final order = first.sortOrder.compareTo(second.sortOrder);
          return order != 0 ? order : first.name.compareTo(second.name);
        });
      final storeProducts = List<Product>.unmodifiable(orderedProducts);
      final nearest = storeProducts.reduce(
        (first, second) =>
            first.distanceInKm <= second.distanceInKm ? first : second,
      );
      final storeDetails = storeProducts.first;
      return StoreProfile(
        name: storeDetails.store,
        products: storeProducts,
        neighborhood: nearest.neighborhood,
        city: nearest.city,
        distanceInKm: nearest.distanceInKm,
        hasDistance: nearest.hasDistance,
        description: storeDetails.storeDescription,
        phone: storeDetails.storePhone,
        address: storeDetails.storeAddress,
        logoUrl: storeDetails.storeLogoUrl,
        ownerUid: storeDetails.ownerUid,
        primaryColorValue: storeDetails.storePrimaryColorValue,
        secondaryColorValue: storeDetails.storeSecondaryColorValue,
        bannerTitle: storeDetails.storeBannerTitle,
        bannerDescription: storeDetails.storeBannerDescription,
        categoryOrder: storeDetails.storeCategoryOrder,
      );
    }).toList()..sort(
      (first, second) => first.distanceInKm.compareTo(second.distanceInKm),
    );
  }
}
