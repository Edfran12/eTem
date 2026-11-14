class StoreAccountProfile {
  const StoreAccountProfile({
    required this.name,
    this.description = '',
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
  });

  final String name;
  final String description;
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

    return StoreAccountProfile(
      name: stringValue('name'),
      description: stringValue('description'),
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
    );
  }

  StoreAccountProfile copyWith({
    String? name,
    String? description,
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
  }) => StoreAccountProfile(
    name: name ?? this.name,
    description: description ?? this.description,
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
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'description': description,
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
  };
}
