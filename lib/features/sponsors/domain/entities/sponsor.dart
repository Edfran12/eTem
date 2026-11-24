import 'package:cloud_firestore/cloud_firestore.dart';

/// Tipo de vínculo opcional do patrocinador. O patrocinador pode ser uma marca,
/// profissional ou negócio local sem necessariamente vender dentro do eTem.
enum SponsorTargetType {
  institutional('institutional', 'Apresentação institucional'),
  store('store', 'Também é loja no eTem'),
  product('product', 'Produto específico'),
  promotion('promotion', 'Promoção / oferta'),
  campaign('campaign', 'Campanha sazonal'),
  collection('collection', 'Coleção de produtos'),
  category('category', 'Categoria de busca'),
  url('url', 'Link externo');

  const SponsorTargetType(this.value, this.label);

  final String value;
  final String label;

  static SponsorTargetType fromValue(String? raw) {
    return SponsorTargetType.values.firstWhere(
      (type) => type.value == raw,
      orElse: () => SponsorTargetType.institutional,
    );
  }
}

/// Patrocinador do eTem (pessoa, marca, empresa ou profissional parceiro).
class Sponsor {
  const Sponsor({
    required this.id,
    required this.name,
    this.segment = '',
    this.badge = 'PATROCINADOR',
    this.title = '',
    this.offerText = '',
    this.description = '',
    this.actionLabel = 'Conhecer',
    this.logoUrl = '',
    this.bannerUrl = '',
    this.instagram = '',
    this.whatsapp = '',
    this.websiteUrl = '',
    this.galleryUrls = const [],
    this.targetType = SponsorTargetType.institutional,
    this.targetValue = '',
    this.storeOwnerUid = '',
    this.displayOrder = 0,
    this.isActive = true,
    this.startDate,
    this.endDate,
  });

  static const List<String> segmentPresets = [
    'Academia',
    'Clínica',
    'Restaurante',
    'Salão de Beleza',
    'Influenciador',
    'Empresa de Tecnologia',
    'Instituição',
    'Profissional Autônomo',
    'Comércio Local',
    'Serviços',
  ];

  final String id;
  final String name;
  final String segment;
  final String badge;
  final String title;
  final String offerText;
  final String description;
  final String actionLabel;
  final String logoUrl;
  final String bannerUrl;
  final String instagram;
  final String whatsapp;
  final String websiteUrl;
  final List<String> galleryUrls;
  final SponsorTargetType targetType;
  final String targetValue;
  final String storeOwnerUid;
  final int displayOrder;
  final bool isActive;
  final DateTime? startDate;
  final DateTime? endDate;

  String get displayName =>
      title.trim().isNotEmpty ? title.trim() : name.trim();

  String get effectiveActionLabel =>
      actionLabel.trim().isNotEmpty ? actionLabel.trim() : 'Conhecer';

  /// Texto curto exibido no banner do menu lateral.
  String get bannerSubtitle {
    if (offerText.trim().isNotEmpty) return offerText.trim();
    if (segment.trim().isNotEmpty && description.trim().isNotEmpty) {
      return '${segment.trim()} · ${description.trim()}';
    }
    if (segment.trim().isNotEmpty) return segment.trim();
    if (description.trim().isNotEmpty) return description.trim();
    return targetType.label;
  }

  /// Descrição completa exibida na página de perfil do patrocinador.
  String get effectiveDescription {
    if (description.trim().isNotEmpty) return description.trim();
    if (offerText.trim().isNotEmpty) return offerText.trim();
    return '';
  }

  bool get hasLinkedStore => storeOwnerUid.trim().isNotEmpty;

  String get normalizedInstagramHandle {
    final raw = instagram.trim();
    if (raw.isEmpty) return '';
    final uri = Uri.tryParse(raw);
    if (uri != null && uri.host.contains('instagram.com')) {
      final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      if (segments.isNotEmpty) return '@${segments.first}';
    }
    return raw.startsWith('@') ? raw : '@$raw';
  }

  Uri? get instagramUri {
    final raw = instagram.trim();
    if (raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return Uri.tryParse(raw);
    }
    final handle = raw.replaceFirst('@', '').replaceAll('/', '').trim();
    if (handle.isEmpty) return null;
    return Uri.parse('https://instagram.com/$handle');
  }

  Uri? get whatsappUri {
    final digits = whatsapp.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return null;
    final normalized = digits.length <= 11 ? '55$digits' : digits;
    return Uri.parse('https://wa.me/$normalized');
  }

  Uri? get websiteUri {
    final raw = websiteUrl.trim().isNotEmpty
        ? websiteUrl.trim()
        : (targetType == SponsorTargetType.url ? targetValue.trim() : '');
    if (raw.isEmpty) return null;
    final withScheme =
        raw.startsWith('http://') || raw.startsWith('https://')
        ? raw
        : 'https://$raw';
    return Uri.tryParse(withScheme);
  }

  bool isVisibleAt([DateTime? now]) {
    if (!isActive) return false;
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    if (startDate != null) {
      final start = DateTime(startDate!.year, startDate!.month, startDate!.day);
      if (today.isBefore(start)) return false;
    }
    if (endDate != null) {
      final end = DateTime(endDate!.year, endDate!.month, endDate!.day);
      if (today.isAfter(end)) return false;
    }
    return true;
  }

  Sponsor copyWith({
    String? id,
    String? name,
    String? segment,
    String? badge,
    String? title,
    String? offerText,
    String? description,
    String? actionLabel,
    String? logoUrl,
    String? bannerUrl,
    String? instagram,
    String? whatsapp,
    String? websiteUrl,
    List<String>? galleryUrls,
    SponsorTargetType? targetType,
    String? targetValue,
    String? storeOwnerUid,
    int? displayOrder,
    bool? isActive,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return Sponsor(
      id: id ?? this.id,
      name: name ?? this.name,
      segment: segment ?? this.segment,
      badge: badge ?? this.badge,
      title: title ?? this.title,
      offerText: offerText ?? this.offerText,
      description: description ?? this.description,
      actionLabel: actionLabel ?? this.actionLabel,
      logoUrl: logoUrl ?? this.logoUrl,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      instagram: instagram ?? this.instagram,
      whatsapp: whatsapp ?? this.whatsapp,
      websiteUrl: websiteUrl ?? this.websiteUrl,
      galleryUrls: galleryUrls ?? this.galleryUrls,
      targetType: targetType ?? this.targetType,
      targetValue: targetValue ?? this.targetValue,
      storeOwnerUid: storeOwnerUid ?? this.storeOwnerUid,
      displayOrder: displayOrder ?? this.displayOrder,
      isActive: isActive ?? this.isActive,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  factory Sponsor.fromMap(String id, Map<String, dynamic> data) {
    final rawAction = data['actionLabel'] as String?;
    final rawGallery = data['galleryUrls'];
    final gallery = rawGallery is List
        ? rawGallery
              .whereType<String>()
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList()
        : const <String>[];

    return Sponsor(
      id: id.isEmpty ? (data['id'] as String? ?? '') : id,
      name: data['name'] as String? ?? '',
      segment: data['segment'] as String? ?? '',
      badge: data['badge'] as String? ?? 'PATROCINADOR',
      title: data['title'] as String? ?? '',
      offerText: data['offerText'] as String? ?? '',
      description: data['description'] as String? ?? '',
      actionLabel: (rawAction == null || rawAction.trim().isEmpty)
          ? 'Conhecer'
          : rawAction,
      logoUrl: data['logoUrl'] as String? ?? '',
      bannerUrl: data['bannerUrl'] as String? ?? '',
      instagram: data['instagram'] as String? ?? '',
      whatsapp: data['whatsapp'] as String? ?? '',
      websiteUrl: data['websiteUrl'] as String? ?? '',
      galleryUrls: gallery,
      targetType: SponsorTargetType.fromValue(data['targetType'] as String?),
      targetValue: data['targetValue'] as String? ?? '',
      storeOwnerUid: data['storeOwnerUid'] as String? ?? '',
      displayOrder: (data['displayOrder'] as num?)?.toInt() ?? 0,
      isActive: data['isActive'] as bool? ?? true,
      startDate: _parseDate(data['startDate']),
      endDate: _parseDate(data['endDate']),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'segment': segment,
    'badge': badge,
    'title': title,
    'offerText': offerText,
    'description': description,
    'actionLabel': actionLabel,
    'logoUrl': logoUrl,
    'bannerUrl': bannerUrl,
    'instagram': instagram,
    'whatsapp': whatsapp,
    'websiteUrl': websiteUrl,
    'galleryUrls': galleryUrls,
    'targetType': targetType.value,
    'targetValue': targetValue,
    'storeOwnerUid': storeOwnerUid,
    'displayOrder': displayOrder,
    'isActive': isActive,
    if (startDate != null) 'startDate': startDate!.toIso8601String(),
    if (endDate != null) 'endDate': endDate!.toIso8601String(),
  };
}
