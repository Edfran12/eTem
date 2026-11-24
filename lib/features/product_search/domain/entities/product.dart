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
    this.storePostalCode = '',
    this.storeLatitude,
    this.storeLongitude,
    this.storeDescription = '',
    this.storeStory = '',
    this.storeLogoUrl = '',
    this.storeCoverPhotoUrl = '',
    this.storeImageKind = 'auto',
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
    this.storePromoCardTitle1 = '',
    this.storePromoCardDescription1 = '',
    this.storePromoCardBadge1 = '',
    this.storePromoCardPhotoUrl1 = '',
    this.storePromoCardTitle2 = '',
    this.storePromoCardDescription2 = '',
    this.storePromoCardBadge2 = '',
    this.storePromoCardPhotoUrl2 = '',
    this.storeRating = 0.0,
    this.storeReviewCount = 0,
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
  final String storePostalCode;
  final double? storeLatitude;
  final double? storeLongitude;
  final String storeDescription;
  final String storeStory;
  final String storeLogoUrl;
  final String storeCoverPhotoUrl;
  final String storeImageKind;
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
  final String storePromoCardTitle1;
  final String storePromoCardDescription1;
  final String storePromoCardBadge1;
  final String storePromoCardPhotoUrl1;
  final String storePromoCardTitle2;
  final String storePromoCardDescription2;
  final String storePromoCardBadge2;
  final String storePromoCardPhotoUrl2;
  final double storeRating;
  final int storeReviewCount;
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
      storePostalCode: optionalString('storePostalCode'),
      storeLatitude: (data['storeLatitude'] as num?)?.toDouble(),
      storeLongitude: (data['storeLongitude'] as num?)?.toDouble(),
      storeDescription: optionalString('storeDescription'),
      storeStory: optionalString('storeStory'),
      storeLogoUrl: optionalString('storeLogoUrl'),
      storeCoverPhotoUrl: optionalString('storeCoverPhotoUrl'),
      storeImageKind: optionalString('storeImageKind').isEmpty
          ? 'auto'
          : optionalString('storeImageKind'),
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
      storePromoCardTitle1: optionalString('storePromoCardTitle1'),
      storePromoCardDescription1: optionalString('storePromoCardDescription1'),
      storePromoCardBadge1: optionalString('storePromoCardBadge1'),
      storePromoCardPhotoUrl1: optionalString('storePromoCardPhotoUrl1'),
      storePromoCardTitle2: optionalString('storePromoCardTitle2'),
      storePromoCardDescription2: optionalString('storePromoCardDescription2'),
      storePromoCardBadge2: optionalString('storePromoCardBadge2'),
      storePromoCardPhotoUrl2: optionalString('storePromoCardPhotoUrl2'),
      storeRating: (data['storeRating'] as num?)?.toDouble() ?? 0.0,
      storeReviewCount: (data['storeReviewCount'] as num?)?.toInt() ?? 0,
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
    'storePostalCode': storePostalCode,
    if (storeLatitude != null) 'storeLatitude': storeLatitude,
    if (storeLongitude != null) 'storeLongitude': storeLongitude,
    'storeDescription': storeDescription,
    'storeStory': storeStory,
    'storeLogoUrl': storeLogoUrl,
    'storeCoverPhotoUrl': storeCoverPhotoUrl,
    'storeImageKind': storeImageKind,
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
    'storePromoCardTitle1': storePromoCardTitle1,
    'storePromoCardDescription1': storePromoCardDescription1,
    'storePromoCardBadge1': storePromoCardBadge1,
    'storePromoCardPhotoUrl1': storePromoCardPhotoUrl1,
    'storePromoCardTitle2': storePromoCardTitle2,
    'storePromoCardDescription2': storePromoCardDescription2,
    'storePromoCardBadge2': storePromoCardBadge2,
    'storePromoCardPhotoUrl2': storePromoCardPhotoUrl2,
    'storeRating': storeRating,
    'storeReviewCount': storeReviewCount,
    'published': published,
    'sortOrder': sortOrder,
  };

  Product copyWith({
    String? id,
    String? ownerUid,
    String? name,
    String? store,
    String? category,
    String? neighborhood,
    double? distanceInKm,
    String? oldPrice,
    String? price,
    int? discount,
    String? city,
    bool? hasDistance,
    String? description,
    String? imageUrl,
    String? storePhone,
    String? storeAddress,
    String? storePostalCode,
    double? storeLatitude,
    double? storeLongitude,
    String? storeDescription,
    String? storeStory,
    String? storeLogoUrl,
    String? storeCoverPhotoUrl,
    String? storeImageKind,
    int? storePrimaryColorValue,
    int? storeSecondaryColorValue,
    String? storeBannerTitle,
    String? storeBannerDescription,
    List<String>? storeCategoryOrder,
    List<String>? storeFeaturedProductIds,
    String? storeDirectorName1,
    String? storeDirectorRole1,
    String? storeDirectorPhotoUrl1,
    String? storeDirectorName2,
    String? storeDirectorRole2,
    String? storeDirectorPhotoUrl2,
    String? storePromoCardTitle1,
    String? storePromoCardDescription1,
    String? storePromoCardBadge1,
    String? storePromoCardPhotoUrl1,
    String? storePromoCardTitle2,
    String? storePromoCardDescription2,
    String? storePromoCardBadge2,
    String? storePromoCardPhotoUrl2,
    double? storeRating,
    int? storeReviewCount,
    bool? published,
    int? sortOrder,
  }) {
    return Product(
      id: id ?? this.id,
      ownerUid: ownerUid ?? this.ownerUid,
      name: name ?? this.name,
      store: store ?? this.store,
      category: category ?? this.category,
      neighborhood: neighborhood ?? this.neighborhood,
      distanceInKm: distanceInKm ?? this.distanceInKm,
      oldPrice: oldPrice ?? this.oldPrice,
      price: price ?? this.price,
      discount: discount ?? this.discount,
      city: city ?? this.city,
      hasDistance: hasDistance ?? this.hasDistance,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      storePhone: storePhone ?? this.storePhone,
      storeAddress: storeAddress ?? this.storeAddress,
      storePostalCode: storePostalCode ?? this.storePostalCode,
      storeLatitude: storeLatitude ?? this.storeLatitude,
      storeLongitude: storeLongitude ?? this.storeLongitude,
      storeDescription: storeDescription ?? this.storeDescription,
      storeStory: storeStory ?? this.storeStory,
      storeLogoUrl: storeLogoUrl ?? this.storeLogoUrl,
      storeCoverPhotoUrl: storeCoverPhotoUrl ?? this.storeCoverPhotoUrl,
      storeImageKind: storeImageKind ?? this.storeImageKind,
      storePrimaryColorValue:
          storePrimaryColorValue ?? this.storePrimaryColorValue,
      storeSecondaryColorValue:
          storeSecondaryColorValue ?? this.storeSecondaryColorValue,
      storeBannerTitle: storeBannerTitle ?? this.storeBannerTitle,
      storeBannerDescription:
          storeBannerDescription ?? this.storeBannerDescription,
      storeCategoryOrder: storeCategoryOrder ?? this.storeCategoryOrder,
      storeFeaturedProductIds:
          storeFeaturedProductIds ?? this.storeFeaturedProductIds,
      storeDirectorName1: storeDirectorName1 ?? this.storeDirectorName1,
      storeDirectorRole1: storeDirectorRole1 ?? this.storeDirectorRole1,
      storeDirectorPhotoUrl1:
          storeDirectorPhotoUrl1 ?? this.storeDirectorPhotoUrl1,
      storeDirectorName2: storeDirectorName2 ?? this.storeDirectorName2,
      storeDirectorRole2: storeDirectorRole2 ?? this.storeDirectorRole2,
      storeDirectorPhotoUrl2:
          storeDirectorPhotoUrl2 ?? this.storeDirectorPhotoUrl2,
      storePromoCardTitle1: storePromoCardTitle1 ?? this.storePromoCardTitle1,
      storePromoCardDescription1:
          storePromoCardDescription1 ?? this.storePromoCardDescription1,
      storePromoCardBadge1: storePromoCardBadge1 ?? this.storePromoCardBadge1,
      storePromoCardPhotoUrl1:
          storePromoCardPhotoUrl1 ?? this.storePromoCardPhotoUrl1,
      storePromoCardTitle2: storePromoCardTitle2 ?? this.storePromoCardTitle2,
      storePromoCardDescription2:
          storePromoCardDescription2 ?? this.storePromoCardDescription2,
      storePromoCardBadge2: storePromoCardBadge2 ?? this.storePromoCardBadge2,
      storePromoCardPhotoUrl2:
          storePromoCardPhotoUrl2 ?? this.storePromoCardPhotoUrl2,
      storeRating: storeRating ?? this.storeRating,
      storeReviewCount: storeReviewCount ?? this.storeReviewCount,
      published: published ?? this.published,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}
