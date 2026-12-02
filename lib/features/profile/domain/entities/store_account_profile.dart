class StoreAccountProfile {
  const StoreAccountProfile({
    required this.name,
    this.description = '',
    this.storeStory = '',
    this.phone = '',
    this.address = '',
    this.postalCode = '',
    this.latitude,
    this.longitude,
    this.neighborhood = '',
    this.city = '',
    this.logoUrl = '',
    this.coverPhotoUrl = '',
    this.imageKind = 'auto',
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
    this.allowPickup = true,
    this.pickupInstructions = '',
    this.allowDelivery = false,
    this.deliveryFee = 0.0,
    this.deliveryConditions = '',
  });

  final String name;
  final String description;
  /// História / texto institucional longo da loja.
  final String storeStory;
  final String phone;
  final String address;
  final String postalCode;
  final double? latitude;
  final double? longitude;
  final String neighborhood;
  final String city;
  final String logoUrl;
  final String coverPhotoUrl;
  final String imageKind;
  final int primaryColorValue;
  final int secondaryColorValue;
  final String bannerTitle;
  final String bannerDescription;
  final List<String> categoryOrder;
  /// IDs dos produtos em destaque na Vitrine.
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
  final bool allowPickup;
  final String pickupInstructions;
  final bool allowDelivery;
  final double deliveryFee;
  final String deliveryConditions;

  factory StoreAccountProfile.fromMap(Map<String, dynamic> data) {
    String stringValue(String key) {
      final value = data[key];
      if (value == null) return '';
      if (value is! String) {
        throw FormatException('O campo "$key" do perfil da loja é inválido.');
      }
      return value;
    }

    int colorValue(String key, int fallback) {
      final value = data[key];
      if (value == null) return fallback;
      if (value is! num) {
        throw FormatException('A cor "$key" do perfil da loja é inválida.');
      }
      return value.toInt();
    }

    final categoryOrder = data['categoryOrder'];
    if (categoryOrder != null &&
        (categoryOrder is! List ||
            categoryOrder.any((category) => category is! String))) {
      throw const FormatException(
        'A ordem das categorias do perfil da loja é inválida.',
      );
    }

    final featuredProductIds = data['featuredProductIds'];
    if (featuredProductIds != null &&
        (featuredProductIds is! List ||
            featuredProductIds.any((id) => id is! String))) {
      throw const FormatException(
        'Os IDs de produtos em destaque são inválidos.',
      );
    }

    return StoreAccountProfile(
      name: stringValue('name'),
      description: stringValue('description'),
      storeStory: stringValue('storeStory'),
      phone: stringValue('phone'),
      address: stringValue('address'),
      postalCode: stringValue('postalCode'),
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      neighborhood: stringValue('neighborhood'),
      city: stringValue('city'),
      logoUrl: stringValue('logoUrl'),
      coverPhotoUrl: stringValue('coverPhotoUrl'),
      imageKind: stringValue('imageKind').isEmpty
          ? 'auto'
          : stringValue('imageKind'),
      primaryColorValue: colorValue('primaryColorValue', 0xFF15B976),
      secondaryColorValue: colorValue('secondaryColorValue', 0xFF073B3A),
      bannerTitle: stringValue('bannerTitle'),
      bannerDescription: stringValue('bannerDescription'),
      categoryOrder: categoryOrder == null
          ? const []
          : List<String>.from(categoryOrder as List),
      featuredProductIds: featuredProductIds == null
          ? const []
          : List<String>.from(featuredProductIds as List),
      directorName1: stringValue('directorName1'),
      directorRole1: stringValue('directorRole1'),
      directorPhotoUrl1: stringValue('directorPhotoUrl1'),
      directorName2: stringValue('directorName2'),
      directorRole2: stringValue('directorRole2'),
      directorPhotoUrl2: stringValue('directorPhotoUrl2'),
      promoCardTitle1: stringValue('promoCardTitle1'),
      promoCardDescription1: stringValue('promoCardDescription1'),
      promoCardBadge1: stringValue('promoCardBadge1'),
      promoCardPhotoUrl1: stringValue('promoCardPhotoUrl1'),
      promoCardTitle2: stringValue('promoCardTitle2'),
      promoCardDescription2: stringValue('promoCardDescription2'),
      promoCardBadge2: stringValue('promoCardBadge2'),
      promoCardPhotoUrl2: stringValue('promoCardPhotoUrl2'),
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (data['reviewCount'] as num?)?.toInt() ?? 0,
      allowPickup: data['allowPickup'] as bool? ?? true,
      pickupInstructions: stringValue('pickupInstructions'),
      allowDelivery: data['allowDelivery'] as bool? ?? false,
      deliveryFee: ((data['deliveryFee'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        9999.0,
      ),
      deliveryConditions: stringValue('deliveryConditions'),
    );
  }

  StoreAccountProfile copyWith({
    String? name,
    String? description,
    String? storeStory,
    String? phone,
    String? address,
    String? postalCode,
    double? latitude,
    double? longitude,
    String? neighborhood,
    String? city,
    String? logoUrl,
    String? coverPhotoUrl,
    String? imageKind,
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
    bool? allowPickup,
    String? pickupInstructions,
    bool? allowDelivery,
    double? deliveryFee,
    String? deliveryConditions,
  }) => StoreAccountProfile(
    name: name ?? this.name,
    description: description ?? this.description,
    storeStory: storeStory ?? this.storeStory,
    phone: phone ?? this.phone,
    address: address ?? this.address,
    postalCode: postalCode ?? this.postalCode,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    neighborhood: neighborhood ?? this.neighborhood,
    city: city ?? this.city,
    logoUrl: logoUrl ?? this.logoUrl,
    coverPhotoUrl: coverPhotoUrl ?? this.coverPhotoUrl,
    imageKind: imageKind ?? this.imageKind,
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
    allowPickup: allowPickup ?? this.allowPickup,
    pickupInstructions: pickupInstructions ?? this.pickupInstructions,
    allowDelivery: allowDelivery ?? this.allowDelivery,
    deliveryFee: deliveryFee ?? this.deliveryFee,
    deliveryConditions: deliveryConditions ?? this.deliveryConditions,
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'description': description,
    'storeStory': storeStory,
    'phone': phone,
    'address': address,
    'postalCode': postalCode,
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
    'neighborhood': neighborhood,
    'city': city,
    'logoUrl': logoUrl,
    'coverPhotoUrl': coverPhotoUrl,
    'imageKind': imageKind,
    'primaryColorValue': primaryColorValue,
    'secondaryColorValue': secondaryColorValue,
    'bannerTitle': bannerTitle,
    'bannerDescription': bannerDescription,
    'categoryOrder': categoryOrder,
    'featuredProductIds': featuredProductIds,
    'directorName1': directorName1,
    'directorRole1': directorRole1,
    'directorPhotoUrl1': directorPhotoUrl1,
    'directorName2': directorName2,
    'directorRole2': directorRole2,
    'directorPhotoUrl2': directorPhotoUrl2,
    'promoCardTitle1': promoCardTitle1,
    'promoCardDescription1': promoCardDescription1,
    'promoCardBadge1': promoCardBadge1,
    'promoCardPhotoUrl1': promoCardPhotoUrl1,
    'promoCardTitle2': promoCardTitle2,
    'promoCardDescription2': promoCardDescription2,
    'promoCardBadge2': promoCardBadge2,
    'promoCardPhotoUrl2': promoCardPhotoUrl2,
    'rating': rating,
    'reviewCount': reviewCount,
    'allowPickup': allowPickup,
    'pickupInstructions': pickupInstructions,
    'allowDelivery': allowDelivery,
    'deliveryFee': deliveryFee,
    'deliveryConditions': deliveryConditions,
  };
}
