class StoreAccountProfile {
  const StoreAccountProfile({
    required this.name,
    this.description = '',
    this.storeStory = '',
    this.phone = '',
    this.address = '',
    this.neighborhood = '',
    this.city = '',
    this.logoUrl = '',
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
  });

  final String name;
  final String description;
  /// História / texto institucional longo da loja.
  final String storeStory;
  final String phone;
  final String address;
  final String neighborhood;
  final String city;
  final String logoUrl;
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
      neighborhood: stringValue('neighborhood'),
      city: stringValue('city'),
      logoUrl: stringValue('logoUrl'),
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
    );
  }

  StoreAccountProfile copyWith({
    String? name,
    String? description,
    String? storeStory,
    String? phone,
    String? address,
    String? neighborhood,
    String? city,
    String? logoUrl,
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
  }) => StoreAccountProfile(
    name: name ?? this.name,
    description: description ?? this.description,
    storeStory: storeStory ?? this.storeStory,
    phone: phone ?? this.phone,
    address: address ?? this.address,
    neighborhood: neighborhood ?? this.neighborhood,
    city: city ?? this.city,
    logoUrl: logoUrl ?? this.logoUrl,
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
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'description': description,
    'storeStory': storeStory,
    'phone': phone,
    'address': address,
    'neighborhood': neighborhood,
    'city': city,
    'logoUrl': logoUrl,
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
  };
}
