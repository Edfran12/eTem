import 'product.dart';

class StoreProfile {
  const StoreProfile({
    required this.name,
    required this.products,
    required this.neighborhood,
    required this.city,
    required this.distanceInKm,
  });

  final String name;
  final List<Product> products;
  final String neighborhood;
  final String city;
  final double distanceInKm;

  List<String> get categories =>
      products.map((product) => product.category).toSet().toList()..sort();

  static List<StoreProfile> fromProducts(Iterable<Product> products) {
    final grouped = <String, List<Product>>{};
    for (final product in products) {
      grouped.putIfAbsent(product.store, () => []).add(product);
    }

    return grouped.entries.map((entry) {
      final storeProducts = List<Product>.unmodifiable(entry.value);
      final nearest = storeProducts.reduce(
        (first, second) =>
            first.distanceInKm <= second.distanceInKm ? first : second,
      );
      return StoreProfile(
        name: entry.key,
        products: storeProducts,
        neighborhood: nearest.neighborhood,
        city: nearest.city,
        distanceInKm: nearest.distanceInKm,
      );
    }).toList()..sort(
      (first, second) => first.distanceInKm.compareTo(second.distanceInKm),
    );
  }
}
