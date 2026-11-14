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
    this.hasDistance = true,
    this.id = '',
    this.ownerUid = '',
    this.description = '',
    this.imageUrl = '',
    this.storePhone = '',
    this.storeAddress = '',
    this.storeDescription = '',
    this.storeStory = '',
    this.storeLogoUrl = '',
    this.storePrimaryColorValue = 0xFF15B976,
    this.storeSecondaryColorValue = 0xFF073B3A,
    this.storeBannerTitle = '',
    this.storeBannerDescription = '',
    this.storeCategoryOrder = const [],
    this.storeFeaturedProductIds = const [],
    this.storeDirectorName1 = '',
    this.storeDirectorRole1 = '',
    this.storeDirectorPhotoUrl1 = '',
    this.storeDirectorName2 = '',
    this.storeDirectorRole2 = '',
    this.storeDirectorPhotoUrl2 = '',
    this.published = true,
    this.sortOrder = 0,
  });

  final String id;
  final String ownerUid;
  final String name;
  final String store;
  final String category;
  final String neighborhood;
  final double distanceInKm;
  final String oldPrice;
  final String price;
  final int discount;
  final String city;
  final bool hasDistance;
  final String description;
  final String imageUrl;
  final String storePhone;
  final String storeAddress;
  final String storeDescription;
  final String storeStory;
  final String storeLogoUrl;
  final int storePrimaryColorValue;
  final int storeSecondaryColorValue;
  final String storeBannerTitle;
  final String storeBannerDescription;
  final List<String> storeCategoryOrder;
  final List<String> storeFeaturedProductIds;
  final String storeDirectorName1;
  final String storeDirectorRole1;
  final String storeDirectorPhotoUrl1;
  final String storeDirectorName2;
  final String storeDirectorRole2;
  final String storeDirectorPhotoUrl2;
  final bool published;
  final int sortOrder;

  factory Product.fromMap(String id, Map<String, dynamic> data) {
    String requiredString(String key) {
      final value = data[key];
      if (value is! String) {
        throw FormatException('O campo "$key" do produto é inválido.');
      }
      return value;
    }

    String optionalString(String key) {
      final value = data[key];
      if (value == null) return '';
      if (value is! String) {
        throw FormatException('O campo "$key" do produto é inválido.');
      }
      return value;
    }

    List<String> optionalStringList(String key) {
      final value = data[key];
      if (value == null) return const [];
      if (value is! List || value.any((e) => e is! String)) return const [];
      return List<String>.from(value);
    }

    final distance = data['distanceInKm'];
    final discount = data['discount'];
    final hasDistance = data['hasDistance'];
    final published = data['published'];
    final sortOrder = data['sortOrder'];
    final storePrimaryColorValue = data['storePrimaryColorValue'];
    final storeSecondaryColorValue = data['storeSecondaryColorValue'];
    final storeCategoryOrder = data['storeCategoryOrder'];
    if (distance is! num ||
        discount is! num ||
        (hasDistance != null && hasDistance is! bool) ||
        (published != null && published is! bool) ||
        (sortOrder != null && sortOrder is! num) ||
        (storePrimaryColorValue != null && storePrimaryColorValue is! num) ||
        (storeSecondaryColorValue != null &&
            storeSecondaryColorValue is! num) ||
        (storeCategoryOrder != null &&
            (storeCategoryOrder is! List ||
                storeCategoryOrder.any((category) => category is! String)))) {
      throw const FormatException(
        'Os dados de preço/localização são inválidos.',
      );
    }

    return Product(
      id: id,
      ownerUid: optionalString('ownerUid'),
      name: requiredString('name'),
      store: requiredString('store'),
      category: requiredString('category'),
      neighborhood: requiredString('neighborhood'),
      distanceInKm: distance.toDouble(),
      oldPrice: requiredString('oldPrice'),
      price: requiredString('price'),
      discount: discount.toInt(),
      city: requiredString('city'),
      hasDistance: hasDistance is bool ? hasDistance : false,
      description: optionalString('description'),
      imageUrl: optionalString('imageUrl'),
      storePhone: optionalString('storePhone'),
      storeAddress: optionalString('storeAddress'),
      storeDescription: optionalString('storeDescription'),
      storeStory: optionalString('storeStory'),
      storeLogoUrl: optionalString('storeLogoUrl'),
      storePrimaryColorValue:
          (storePrimaryColorValue as num?)?.toInt() ?? 0xFF15B976,
      storeSecondaryColorValue:
          (storeSecondaryColorValue as num?)?.toInt() ?? 0xFF073B3A,
      storeBannerTitle: optionalString('storeBannerTitle'),
      storeBannerDescription: optionalString('storeBannerDescription'),
      storeCategoryOrder: storeCategoryOrder == null
          ? const []
          : List<String>.from(storeCategoryOrder as List),
      storeFeaturedProductIds: optionalStringList('storeFeaturedProductIds'),
      storeDirectorName1: optionalString('storeDirectorName1'),
      storeDirectorRole1: optionalString('storeDirectorRole1'),
      storeDirectorPhotoUrl1: optionalString('storeDirectorPhotoUrl1'),
      storeDirectorName2: optionalString('storeDirectorName2'),
      storeDirectorRole2: optionalString('storeDirectorRole2'),
      storeDirectorPhotoUrl2: optionalString('storeDirectorPhotoUrl2'),
      published: published as bool? ?? true,
      sortOrder: (sortOrder as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
    'ownerUid': ownerUid,
    'name': name,
    'store': store,
    'category': category,
    'neighborhood': neighborhood,
    'distanceInKm': distanceInKm,
    'oldPrice': oldPrice,
    'price': price,
    'discount': discount,
    'city': city,
    'hasDistance': hasDistance,
    'description': description,
    'imageUrl': imageUrl,
    'storePhone': storePhone,
    'storeAddress': storeAddress,
    'storeDescription': storeDescription,
    'storeStory': storeStory,
    'storeLogoUrl': storeLogoUrl,
    'storePrimaryColorValue': storePrimaryColorValue,
    'storeSecondaryColorValue': storeSecondaryColorValue,
    'storeBannerTitle': storeBannerTitle,
    'storeBannerDescription': storeBannerDescription,
    'storeCategoryOrder': storeCategoryOrder,
    'storeFeaturedProductIds': storeFeaturedProductIds,
    'storeDirectorName1': storeDirectorName1,
    'storeDirectorRole1': storeDirectorRole1,
    'storeDirectorPhotoUrl1': storeDirectorPhotoUrl1,
    'storeDirectorName2': storeDirectorName2,
    'storeDirectorRole2': storeDirectorRole2,
    'storeDirectorPhotoUrl2': storeDirectorPhotoUrl2,
    'published': published,
    'sortOrder': sortOrder,
  };
}
