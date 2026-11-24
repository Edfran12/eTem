import 'package:cloud_firestore/cloud_firestore.dart';

/// Origem do vídeo do fornecedor: reprodução direta (MP4/Cloudinary)
/// ou link externo (YouTube, Instagram Reels, Vimeo, etc.).
enum SupplierVideoSource {
  nativeMp4('native_mp4', 'Player no app (MP4)'),
  externalLink('external_link', 'Link externo (YouTube / Reels)');

  const SupplierVideoSource(this.value, this.label);

  final String value;
  final String label;

  static SupplierVideoSource fromValue(String? raw, {String url = ''}) {
    if (raw == nativeMp4.value) return nativeMp4;
    if (raw == externalLink.value) return externalLink;
    return detectFromUrl(url);
  }

  static SupplierVideoSource detectFromUrl(String url) {
    final normalized = url.trim().toLowerCase();
    if (normalized.isEmpty) return externalLink;
    if (extractYouTubeId(normalized) != null ||
        normalized.contains('instagram.com') ||
        normalized.contains('tiktok.com') ||
        normalized.contains('vimeo.com')) {
      return externalLink;
    }
    if (normalized.contains('/video/upload/') ||
        normalized.endsWith('.mp4') ||
        normalized.contains('.mp4?') ||
        normalized.endsWith('.mov') ||
        normalized.contains('.mov?') ||
        normalized.endsWith('.webm') ||
        normalized.endsWith('.m3u8')) {
      return nativeMp4;
    }
    return externalLink;
  }

  static String? extractYouTubeId(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (host.contains('youtu.be')) {
      return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
    }
    if (host.contains('youtube.com')) {
      final v = uri.queryParameters['v'];
      if (v != null && v.isNotEmpty) return v;
      final segments = uri.pathSegments;
      if (segments.length >= 2 &&
          (segments[0] == 'shorts' ||
              segments[0] == 'embed' ||
              segments[0] == 'live')) {
        return segments[1];
      }
    }
    return null;
  }

  static String platformLabelForUrl(String url) {
    final lower = url.trim().toLowerCase();
    if (extractYouTubeId(lower) != null) return 'YouTube';
    if (lower.contains('instagram.com')) return 'Instagram / Reels';
    if (lower.contains('tiktok.com')) return 'TikTok';
    if (lower.contains('vimeo.com')) return 'Vimeo';
    if (detectFromUrl(lower) == nativeMp4) return 'Vídeo direto';
    return 'Vídeo externo';
  }
}

/// Vídeo institucional ou de demonstração do fornecedor.
class SupplierVideo {
  const SupplierVideo({
    required this.id,
    required this.title,
    required this.videoUrl,
    this.description = '',
    this.thumbnailUrl = '',
    this.durationLabel = '',
    this.sourceType,
  });

  final String id;
  final String title;
  final String videoUrl;
  final String description;
  final String thumbnailUrl;
  final String durationLabel;
  final SupplierVideoSource? sourceType;

  SupplierVideoSource get resolvedSourceType =>
      sourceType ?? SupplierVideoSource.detectFromUrl(videoUrl);

  bool get isNativePlayable =>
      resolvedSourceType == SupplierVideoSource.nativeMp4;

  String get effectiveThumbnailUrl {
    if (thumbnailUrl.trim().isNotEmpty) return thumbnailUrl.trim();
    final ytId = SupplierVideoSource.extractYouTubeId(videoUrl);
    if (ytId != null) {
      return 'https://img.youtube.com/vi/$ytId/hqdefault.jpg';
    }
    return '';
  }

  factory SupplierVideo.fromMap(Map<String, dynamic> map) {
    final url = map['videoUrl'] as String? ?? '';
    return SupplierVideo(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      videoUrl: url,
      description: map['description'] as String? ?? '',
      thumbnailUrl: map['thumbnailUrl'] as String? ?? '',
      durationLabel: map['durationLabel'] as String? ?? '',
      sourceType: SupplierVideoSource.fromValue(
        map['sourceType'] as String?,
        url: url,
      ),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'videoUrl': videoUrl,
    'description': description,
    'thumbnailUrl': thumbnailUrl,
    'durationLabel': durationLabel,
    'sourceType': resolvedSourceType.value,
  };

  SupplierVideo copyWith({
    String? id,
    String? title,
    String? videoUrl,
    String? description,
    String? thumbnailUrl,
    String? durationLabel,
    SupplierVideoSource? sourceType,
  }) => SupplierVideo(
    id: id ?? this.id,
    title: title ?? this.title,
    videoUrl: videoUrl ?? this.videoUrl,
    description: description ?? this.description,
    thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
    durationLabel: durationLabel ?? this.durationLabel,
    sourceType: sourceType ?? this.sourceType,
  );
}

/// Marco histórico ou capítulo da trajetória do fornecedor.
class SupplierMilestone {
  const SupplierMilestone({
    required this.year,
    required this.title,
    this.description = '',
    this.imageUrl = '',
  });

  final String year;
  final String title;
  final String description;
  final String imageUrl;

  factory SupplierMilestone.fromMap(Map<String, dynamic> map) =>
      SupplierMilestone(
        year: map['year'] as String? ?? '',
        title: map['title'] as String? ?? '',
        description: map['description'] as String? ?? '',
        imageUrl: map['imageUrl'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {
    'year': year,
    'title': title,
    'description': description,
    'imageUrl': imageUrl,
  };

  SupplierMilestone copyWith({
    String? year,
    String? title,
    String? description,
    String? imageUrl,
  }) => SupplierMilestone(
    year: year ?? this.year,
    title: title ?? this.title,
    description: description ?? this.description,
    imageUrl: imageUrl ?? this.imageUrl,
  );
}

/// Pessoa responsável, diretor(a) ou ponto focal comercial do fornecedor.
class SupplierLeader {
  const SupplierLeader({
    required this.name,
    this.role = '',
    this.department = '',
    this.bio = '',
    this.photoUrl = '',
    this.phone = '',
    this.email = '',
  });

  final String name;
  final String role;
  final String department;
  final String bio;
  final String photoUrl;
  final String phone;
  final String email;

  factory SupplierLeader.fromMap(Map<String, dynamic> map) => SupplierLeader(
    name: map['name'] as String? ?? '',
    role: map['role'] as String? ?? '',
    department: map['department'] as String? ?? '',
    bio: map['bio'] as String? ?? '',
    photoUrl: map['photoUrl'] as String? ?? '',
    phone: map['phone'] as String? ?? '',
    email: map['email'] as String? ?? '',
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'role': role,
    'department': department,
    'bio': bio,
    'photoUrl': photoUrl,
    'phone': phone,
    'email': email,
  };

  SupplierLeader copyWith({
    String? name,
    String? role,
    String? department,
    String? bio,
    String? photoUrl,
    String? phone,
    String? email,
  }) => SupplierLeader(
    name: name ?? this.name,
    role: role ?? this.role,
    department: department ?? this.department,
    bio: bio ?? this.bio,
    photoUrl: photoUrl ?? this.photoUrl,
    phone: phone ?? this.phone,
    email: email ?? this.email,
  );
}

/// Modelo completo do Perfil de Fornecedor no eTem (vídeos, histórias e responsáveis).
class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    this.segment = '',
    this.headline = '',
    this.description = '',
    this.institutionalStory = '',
    this.foundedYear = '',
    this.logoUrl = '',
    this.coverPhotoUrl = '',
    this.primaryColorValue = 0xFF15B976,
    this.secondaryColorValue = 0xFF073B3A,
    this.phone = '',
    this.whatsapp = '',
    this.email = '',
    this.websiteUrl = '',
    this.postalCode = '',
    this.address = '',
    this.neighborhood = '',
    this.city = '',
    this.state = '',
    this.latitude,
    this.longitude,
    this.minimumOrder = '',
    this.deliveryTimeLabel = '',
    this.operatingHours = 'Seg à Sex · 08:00 às 18:00',
    this.servedCategories = const [],
    this.differentials = const [],
    this.videos = const [],
    this.milestones = const [],
    this.leaders = const [],
    this.verified = true,
    this.isActive = true,
    this.displayOrder = 0,
    this.createdAt,
  });

  final String id;
  final String name;
  final String segment;
  final String headline;
  final String description;
  final String institutionalStory;
  final String foundedYear;
  final String logoUrl;
  final String coverPhotoUrl;
  final int primaryColorValue;
  final int secondaryColorValue;
  final String phone;
  final String whatsapp;
  final String email;
  final String websiteUrl;
  final String postalCode;
  final String address;
  final String neighborhood;
  final String city;
  final String state;
  final double? latitude;
  final double? longitude;
  final String minimumOrder;
  final String deliveryTimeLabel;
  final String operatingHours;
  final List<String> servedCategories;
  final List<String> differentials;
  final List<SupplierVideo> videos;
  final List<SupplierMilestone> milestones;
  final List<SupplierLeader> leaders;
  final bool verified;
  final bool isActive;
  final int displayOrder;
  final DateTime? createdAt;

  String get formattedLocation {
    final parts = [
      if (neighborhood.trim().isNotEmpty) neighborhood.trim(),
      if (city.trim().isNotEmpty)
        state.trim().isNotEmpty ? '${city.trim()} - ${state.trim()}' : city.trim(),
    ];
    return parts.join(', ');
  }

  factory Supplier.fromMap(String id, Map<String, dynamic> map) {
    List<T> parseObjectList<T>(
      String key,
      T Function(Map<String, dynamic>) builder,
    ) {
      final raw = map[key];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((item) => builder(Map<String, dynamic>.from(item)))
          .toList();
    }

    List<String> parseStringList(String key) {
      final raw = map[key];
      if (raw is! List) return const [];
      return raw.whereType<String>().where((s) => s.trim().isNotEmpty).toList();
    }

    final createdRaw = map['createdAt'];
    DateTime? createdAt;
    if (createdRaw is Timestamp) {
      createdAt = createdRaw.toDate();
    } else if (createdRaw is String) {
      createdAt = DateTime.tryParse(createdRaw);
    }

    return Supplier(
      id: id,
      name: map['name'] as String? ?? '',
      segment: map['segment'] as String? ?? '',
      headline: map['headline'] as String? ?? '',
      description: map['description'] as String? ?? '',
      institutionalStory: map['institutionalStory'] as String? ?? '',
      foundedYear: map['foundedYear'] as String? ?? '',
      logoUrl: map['logoUrl'] as String? ?? '',
      coverPhotoUrl: map['coverPhotoUrl'] as String? ?? '',
      primaryColorValue:
          (map['primaryColorValue'] as num?)?.toInt() ?? 0xFF15B976,
      secondaryColorValue:
          (map['secondaryColorValue'] as num?)?.toInt() ?? 0xFF073B3A,
      phone: map['phone'] as String? ?? '',
      whatsapp: map['whatsapp'] as String? ?? '',
      email: map['email'] as String? ?? '',
      websiteUrl: map['websiteUrl'] as String? ?? '',
      postalCode: map['postalCode'] as String? ?? '',
      address: map['address'] as String? ?? '',
      neighborhood: map['neighborhood'] as String? ?? '',
      city: map['city'] as String? ?? '',
      state: map['state'] as String? ?? '',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      minimumOrder: map['minimumOrder'] as String? ?? '',
      deliveryTimeLabel: map['deliveryTimeLabel'] as String? ?? '',
      operatingHours:
          (map['operatingHours'] as String?)?.trim().isNotEmpty == true
          ? (map['operatingHours'] as String).trim()
          : 'Seg à Sex · 08:00 às 18:00',
      servedCategories: parseStringList('servedCategories'),
      differentials: parseStringList('differentials'),
      videos: parseObjectList('videos', SupplierVideo.fromMap),
      milestones: parseObjectList('milestones', SupplierMilestone.fromMap),
      leaders: parseObjectList('leaders', SupplierLeader.fromMap),
      verified: map['verified'] as bool? ?? true,
      isActive: map['isActive'] as bool? ?? true,
      displayOrder: (map['displayOrder'] as num?)?.toInt() ?? 0,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'segment': segment,
    'headline': headline,
    'description': description,
    'institutionalStory': institutionalStory,
    'foundedYear': foundedYear,
    'logoUrl': logoUrl,
    'coverPhotoUrl': coverPhotoUrl,
    'primaryColorValue': primaryColorValue,
    'secondaryColorValue': secondaryColorValue,
    'phone': phone,
    'whatsapp': whatsapp,
    'email': email,
    'websiteUrl': websiteUrl,
    'postalCode': postalCode,
    'address': address,
    'neighborhood': neighborhood,
    'city': city,
    'state': state,
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
    'minimumOrder': minimumOrder,
    'deliveryTimeLabel': deliveryTimeLabel,
    'operatingHours': operatingHours,
    'servedCategories': servedCategories,
    'differentials': differentials,
    'videos': videos.map((v) => v.toMap()).toList(),
    'milestones': milestones.map((m) => m.toMap()).toList(),
    'leaders': leaders.map((l) => l.toMap()).toList(),
    'verified': verified,
    'isActive': isActive,
    'displayOrder': displayOrder,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
  };

  Supplier copyWith({
    String? id,
    String? name,
    String? segment,
    String? headline,
    String? description,
    String? institutionalStory,
    String? foundedYear,
    String? logoUrl,
    String? coverPhotoUrl,
    int? primaryColorValue,
    int? secondaryColorValue,
    String? phone,
    String? whatsapp,
    String? email,
    String? websiteUrl,
    String? postalCode,
    String? address,
    String? neighborhood,
    String? city,
    String? state,
    double? latitude,
    double? longitude,
    String? minimumOrder,
    String? deliveryTimeLabel,
    String? operatingHours,
    List<String>? servedCategories,
    List<String>? differentials,
    List<SupplierVideo>? videos,
    List<SupplierMilestone>? milestones,
    List<SupplierLeader>? leaders,
    bool? verified,
    bool? isActive,
    int? displayOrder,
    DateTime? createdAt,
  }) => Supplier(
    id: id ?? this.id,
    name: name ?? this.name,
    segment: segment ?? this.segment,
    headline: headline ?? this.headline,
    description: description ?? this.description,
    institutionalStory: institutionalStory ?? this.institutionalStory,
    foundedYear: foundedYear ?? this.foundedYear,
    logoUrl: logoUrl ?? this.logoUrl,
    coverPhotoUrl: coverPhotoUrl ?? this.coverPhotoUrl,
    primaryColorValue: primaryColorValue ?? this.primaryColorValue,
    secondaryColorValue: secondaryColorValue ?? this.secondaryColorValue,
    phone: phone ?? this.phone,
    whatsapp: whatsapp ?? this.whatsapp,
    email: email ?? this.email,
    websiteUrl: websiteUrl ?? this.websiteUrl,
    postalCode: postalCode ?? this.postalCode,
    address: address ?? this.address,
    neighborhood: neighborhood ?? this.neighborhood,
    city: city ?? this.city,
    state: state ?? this.state,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    minimumOrder: minimumOrder ?? this.minimumOrder,
    deliveryTimeLabel: deliveryTimeLabel ?? this.deliveryTimeLabel,
    operatingHours: operatingHours ?? this.operatingHours,
    servedCategories: servedCategories ?? this.servedCategories,
    differentials: differentials ?? this.differentials,
    videos: videos ?? this.videos,
    milestones: milestones ?? this.milestones,
    leaders: leaders ?? this.leaders,
    verified: verified ?? this.verified,
    isActive: isActive ?? this.isActive,
    displayOrder: displayOrder ?? this.displayOrder,
    createdAt: createdAt ?? this.createdAt,
  );
}
