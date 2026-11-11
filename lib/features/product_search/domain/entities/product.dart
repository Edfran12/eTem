class Product {
  const Product({
    required this.name,
    required this.store,
    required this.category,
    required this.neighborhood,
    required this.distanceInKm,
    required this.oldPrice,
    required this.price,
    required this.discount,
    required this.city,
  });

  final String name;
  final String store;
  final String category;
  final String neighborhood;
  final double distanceInKm;
  final String oldPrice;
  final String price;
  final int discount;
  final String city;
}
