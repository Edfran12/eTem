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
    this.activityType = '',
    this.offeringsMode = 'both',
    this.offerings = const [],
    this.location = '',
    this.serviceHours = '',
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
    this.ownerUid = '',
    this.ownerEmail = '',
    this.displayOrder = 0,
    this.isActive = true,
    this.startDate,
    this.endDate,
  });

  static const List<String> segmentPresets = [
    'Advocacia',
    'Clínica Veterinária',
    'Academia',
    'Clínica',
    'Restaurante',
    'Salão de Beleza',
    'Agência & Marketing',
    'Comércio / Loja',
    'Empresa de Tecnologia',
    'Influenciador',
    'Instituição',
    'Profissional Autônomo',
    'Serviços',
  ];

  /// Sugestões padrão de tipo de atividade e produtos/serviços por segmento.
  static ({String activityType, String offeringsMode, List<String> suggestions})
  suggestionsForSegment(String segment) {
    final normalized = segment.trim().toLowerCase();
    if (normalized.contains('advoc')) {
      return (
        activityType: 'Escritório de advocacia e consultoria jurídica',
        offeringsMode: 'services',
        suggestions: const [
          'Direito Trabalhista',
          'Direito Civil',
          'Família e Sucessões',
          'Contratos Empresariais',
          'Direito do Consumidor',
          'Consultoria Jurídica',
        ],
      );
    }
    if (normalized.contains('veterin') || normalized.contains('pet')) {
      return (
        activityType: 'Clínica veterinária, cuidados e produtos pet',
        offeringsMode: 'both',
        suggestions: const [
          'Consultas Veterinárias',
          'Vacinas e Vermífugos',
          'Exames Laboratoriais',
          'Banho e Tosa',
          'Rações e Acessórios Pet',
          'Castração e Cirurgias',
        ],
      );
    }
    if (normalized.contains('agência') ||
        normalized.contains('agencia') ||
        normalized.contains('marketing')) {
      return (
        activityType: 'Agência de comunicação, marketing e gestão digital',
        offeringsMode: 'services',
        suggestions: const [
          'Gestão de Redes Sociais',
          'Tráfego Pago',
          'Identidade Visual',
          'Criação de Sites',
          'Produção de Vídeo',
        ],
      );
    }
    if (normalized.contains('academia')) {
      return (
        activityType: 'Centro de treinamento físico, saúde e bem-estar',
        offeringsMode: 'services',
        suggestions: const [
          'Musculação',
          'Treinamento Funcional',
          'Avaliação Física',
          'Acompanhamento Personalizado',
          'Aulas Coletivas',
        ],
      );
    }
    if (normalized.contains('clínica') || normalized.contains('clinica')) {
      return (
        activityType: 'Atendimento médico, exames e cuidados com a saúde',
        offeringsMode: 'services',
        suggestions: const [
          'Consultas Médicas',
          'Exames Laboratoriais',
          'Cardiologia',
          'Pediatria',
          'Psicologia',
        ],
      );
    }
    if (normalized.contains('restaurante')) {
      return (
        activityType: 'Restaurante, gastronomia regional e delivery',
        offeringsMode: 'products',
        suggestions: const [
          'Almoço Executivo',
          'Pratos Típicos Regionais',
          'Carnes na Brasa',
          'Marmitas e Delivery',
          'Sobremesas Artesanais',
        ],
      );
    }
    if (normalized.contains('salão') ||
        normalized.contains('salao') ||
        normalized.contains('beleza')) {
      return (
        activityType: 'Salão de beleza, cuidados capilares e estética',
        offeringsMode: 'services',
        suggestions: const [
          'Corte e Escova',
          'Mechas e Coloração',
          'Hidratação Profunda',
          'Manicure e Pedicure',
          'Design de Sobrancelhas',
        ],
      );
    }
    if (normalized.contains('tecnologia') || normalized.contains('sistema')) {
      return (
        activityType: 'Desenvolvimento de software, sistemas e suporte TI',
        offeringsMode: 'both',
        suggestions: const [
          'Sistemas de Gestão (ERP/PDV)',
          'Nota Fiscal Eletrônica',
          'Suporte Técnico Empresarial',
          'Automação Comercial',
          'Sites e Aplicativos',
        ],
      );
    }
    if (normalized.contains('comércio') ||
        normalized.contains('comercio') ||
        normalized.contains('loja')) {
      return (
        activityType: 'Comércio local de produtos selecionados',
        offeringsMode: 'products',
        suggestions: const [
          'Ofertas da Semana',
          'Retirada Rápida no Bairro',
          'Atendimento WhatsApp',
          'Entrega Local',
        ],
      );
    }
    return (
      activityType: '',
      offeringsMode: 'both',
      suggestions: const [
        'Atendimento Personalizado',
        'Produtos Selecionados',
        'Orçamento sem Compromisso',
        'Atendimento Presencial e Online',
      ],
    );
  }

  final String id;
  final String name;
  final String segment;
  final String activityType;
  final String offeringsMode; // 'products' | 'services' | 'both'
  final List<String> offerings;
  final String location;
  final String serviceHours;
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
  final String ownerUid;
  final String ownerEmail;
  final int displayOrder;
  final bool isActive;
  final DateTime? startDate;
  final DateTime? endDate;

  String get displayName =>
      title.trim().isNotEmpty ? title.trim() : name.trim();

  String get effectiveActionLabel =>
      actionLabel.trim().isNotEmpty ? actionLabel.trim() : 'Conhecer';

  /// Tipo de atividade legível exibido em destaque no perfil do patrocinador.
  String get effectiveActivityType {
    if (activityType.trim().isNotEmpty) return activityType.trim();
    if (segment.trim().isNotEmpty) {
      final preset = suggestionsForSegment(segment).activityType;
      if (preset.isNotEmpty) return preset;
      return 'Atuação no segmento de ${segment.trim()}';
    }
    return '';
  }

  /// Rótulo claro para a seção de produtos ou serviços do patrocinador.
  String get offeringsSectionTitle => switch (offeringsMode.trim()) {
    'products' => 'Produtos que comercializa',
    'services' => 'Serviços e áreas de atuação',
    _ => hasLinkedStore
        ? 'Produtos e especialidades'
        : 'Produtos e serviços oferecidos',
  };

  /// Resumo curto exibido no banner do menu lateral e na lista de parceiros.
  String get bannerSubtitle {
    if (offerText.trim().isNotEmpty) return offerText.trim();
    if (effectiveActivityType.isNotEmpty) return effectiveActivityType;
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
    String? activityType,
    String? offeringsMode,
    List<String>? offerings,
    String? location,
    String? serviceHours,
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
    String? ownerUid,
    String? ownerEmail,
    int? displayOrder,
    bool? isActive,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return Sponsor(
      id: id ?? this.id,
      name: name ?? this.name,
      segment: segment ?? this.segment,
      activityType: activityType ?? this.activityType,
      offeringsMode: offeringsMode ?? this.offeringsMode,
      offerings: offerings ?? this.offerings,
      location: location ?? this.location,
      serviceHours: serviceHours ?? this.serviceHours,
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
      ownerUid: ownerUid ?? this.ownerUid,
      ownerEmail: ownerEmail ?? this.ownerEmail,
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
    final rawOfferings = data['offerings'];
    final offerings = rawOfferings is List
        ? rawOfferings
              .whereType<String>()
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList()
        : const <String>[];

    return Sponsor(
      id: id.isEmpty ? (data['id'] as String? ?? '') : id,
      name: data['name'] as String? ?? '',
      segment: data['segment'] as String? ?? '',
      activityType: data['activityType'] as String? ?? '',
      offeringsMode: (data['offeringsMode'] as String?)?.trim().isNotEmpty == true
          ? (data['offeringsMode'] as String).trim()
          : 'both',
      offerings: offerings,
      location: data['location'] as String? ?? '',
      serviceHours: data['serviceHours'] as String? ?? '',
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
      ownerUid: data['ownerUid'] as String? ?? '',
      ownerEmail: data['ownerEmail'] as String? ?? '',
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
    'activityType': activityType,
    'offeringsMode': offeringsMode,
    'offerings': offerings,
    'location': location,
    'serviceHours': serviceHours,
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
    if (ownerUid.isNotEmpty) 'ownerUid': ownerUid,
    if (ownerEmail.isNotEmpty) 'ownerEmail': ownerEmail,
    'displayOrder': displayOrder,
    'isActive': isActive,
    if (startDate != null) 'startDate': startDate!.toIso8601String(),
    if (endDate != null) 'endDate': endDate!.toIso8601String(),
  };
}
