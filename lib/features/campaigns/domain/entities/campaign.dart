import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Define como a foto da temporada é apresentada na vitrine.
enum CampaignImageLayout {
  /// Foto dividindo espaço com o texto (texto ao lado ou acima).
  split,

  /// Foto ocupando toda a área, com texto e botão sobrepostos.
  full;

  static CampaignImageLayout fromValue(String? value) {
    return value == 'full'
        ? CampaignImageLayout.full
        : CampaignImageLayout.split;
  }
}

/// Estilo de formas decorativas usadas nos banners e cabeçalhos da temporada
/// para diferenciar cada campanha sem repetir modelos iguais.
enum CampaignVisualShape {
  organicCircles('organic_circles', 'Círculos & Arcos'),
  diagonalBands('diagonal_bands', 'Faixas & Planos'),
  facetedRays('faceted_rays', 'Raios & Brilho'),
  softWaves('soft_waves', 'Ondas & Curvas'),
  sacredOrnament('sacred_ornament', 'Estrelas & Arabescos');

  const CampaignVisualShape(this.value, this.label);

  final String value;
  final String label;

  static CampaignVisualShape? tryFromValue(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    for (final shape in CampaignVisualShape.values) {
      if (shape.value == value.trim()) return shape;
    }
    return null;
  }
}

enum CampaignStatus { active, upcoming, ended }

/// Classificação administrativa da coleção (não cria fluxos separados).
enum CollectionType {
  promotional('promotional', 'Promocional'),
  thematic('thematic', 'Temática');

  const CollectionType(this.value, this.label);

  final String value;
  final String label;

  static CollectionType? tryFromValue(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    for (final item in CollectionType.values) {
      if (item.value == raw.trim()) return item;
    }
    return null;
  }
}

/// Ciclo de vida completo da temporada gerenciada pelo administrador.
enum SeasonLifecycleStatus {
  planned('planned', 'Planejada'),
  registrationsOpen('registrations_open', 'Inscrições abertas'),
  underReview('under_review', 'Em avaliação'),
  scheduled('scheduled', 'Programada'),
  published('published', 'Publicada'),
  ended('ended', 'Encerrada'),
  canceled('canceled', 'Cancelada');

  const SeasonLifecycleStatus(this.value, this.label);

  final String value;
  final String label;

  static SeasonLifecycleStatus? tryFromValue(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    for (final item in SeasonLifecycleStatus.values) {
      if (item.value == raw.trim()) return item;
    }
    return null;
  }

  static SeasonLifecycleStatus fromValue(String? raw) =>
      tryFromValue(raw) ?? SeasonLifecycleStatus.planned;
}

/// Representa uma campanha ou temporada comercial no eTem.
class Campaign {
  const Campaign({
    required this.id,
    required this.title,
    required this.description,
    required this.tag,
    required this.headline,
    required this.subtitle,
    required this.actionLabel,
    this.sectionTitle,
    this.calloutMessage,
    required this.iconEmoji,
    required this.iconData,
    required this.accentColor,
    required this.backgroundColor,
    this.customBannerColor,
    this.customTextColor,
    this.useBannerImage = true,
    required this.bannerImageUrl,
    required this.cardImageUrl,
    this.bannerImageData,
    this.cardImageData,
    this.bannerImageLayout = CampaignImageLayout.split,
    this.cardImageLayout = CampaignImageLayout.split,
    this.visualShape,
    this.participantProductIds = const [],
    this.featuredProductIds = const [],
    this.approvedProductIds = const [],
    this.approvedStoreUids = const [],
    this.relatedCategories = const [],
    this.participantStoreNames = const [],
    this.rules = '',
    this.registrationStartDate,
    this.registrationEndDate,
    this.launchDate,
    this.startDate,
    this.endDate,
    this.lifecycleStatus,
    this.collectionType,
    this.showInHeroCarousel = true,
    this.allowStoreParticipation = true,
    this.isActive = true,
    this.displayOrder = 0,
  });

  final String id;
  final String title;
  final String description;
  final String tag;
  final String headline;
  final String subtitle;
  final String actionLabel;
  final String? sectionTitle;
  final String? calloutMessage;
  final String iconEmoji;
  final IconData iconData;
  final Color accentColor;
  final Color backgroundColor;
  final Color? customBannerColor;
  final Color? customTextColor;
  final bool useBannerImage;
  final String bannerImageUrl;
  final String cardImageUrl;
  final String? bannerImageData;
  final String? cardImageData;
  final CampaignImageLayout bannerImageLayout;
  final CampaignImageLayout cardImageLayout;
  final CampaignVisualShape? visualShape;
  final List<String> participantProductIds;

  /// Resolve a forma decorativa da campanha mantendo estilos distintos entre temporadas.
  CampaignVisualShape get effectiveVisualShape {
    if (visualShape != null) return visualShape!;
    final normalized = '$id $title $tag'.toLowerCase();
    if (normalized.contains('aparecida') ||
        normalized.contains('nossa senhora') ||
        normalized.contains('padroeira') ||
        normalized.contains('religios') ||
        normalized.contains('fé')) {
      return CampaignVisualShape.sacredOrnament;
    }
    if (normalized.contains('inverno') || normalized.contains('outono')) {
      return CampaignVisualShape.softWaves;
    }
    if (normalized.contains('verão') ||
        normalized.contains('verao') ||
        normalized.contains('primavera')) {
      return CampaignVisualShape.organicCircles;
    }
    if (normalized.contains('black') ||
        normalized.contains('saldão') ||
        normalized.contains('oferta') ||
        normalized.contains('volta')) {
      return CampaignVisualShape.diagonalBands;
    }
    return CampaignVisualShape.facetedRays;
  }
  final List<String> featuredProductIds;
  final List<String> approvedProductIds;
  final List<String> approvedStoreUids;
  final List<String> relatedCategories;
  final List<String> participantStoreNames;
  final String rules;
  final DateTime? registrationStartDate;
  final DateTime? registrationEndDate;
  final DateTime? launchDate;
  final DateTime? startDate;
  final DateTime? endDate;
  final SeasonLifecycleStatus? lifecycleStatus;
  final CollectionType? collectionType;
  final bool showInHeroCarousel;
  final bool allowStoreParticipation;
  final bool isActive;
  final int displayOrder;

  /// Resolve o tipo da coleção (Promocional ou Temática) com fallback seguro
  /// para registros antigos que ainda não possuem o campo persistido.
  CollectionType get effectiveCollectionType {
    if (collectionType != null) return collectionType!;
    final normalized = '$id $title $tag'.toLowerCase();
    if (normalized.contains('black') ||
        normalized.contains('liquida') ||
        normalized.contains('saldão') ||
        normalized.contains('saldao') ||
        normalized.contains('consumidor') ||
        normalized.contains('oferta') ||
        normalized.contains('desconto') ||
        normalized.contains('promo')) {
      return CollectionType.promotional;
    }
    return CollectionType.thematic;
  }

  List<int>? get bannerImageBytes =>
      bannerImageData != null ? base64Decode(bannerImageData!) : null;

  List<int>? get cardImageBytes =>
      cardImageData != null ? base64Decode(cardImageData!) : null;

  DateTime? get effectiveLaunchDate => launchDate ?? startDate;

  static DateTime _dayOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  /// Resolve o status efetivo considerando estado administrativo e datas oficiais.
  SeasonLifecycleStatus effectiveLifecycleStatus([DateTime? now]) {
    final today = _dayOnly(now ?? DateTime.now());
    final explicit = lifecycleStatus;
    final launch = effectiveLaunchDate != null
        ? _dayOnly(effectiveLaunchDate!)
        : null;
    final end = endDate != null ? _dayOnly(endDate!) : null;
    final regStart = registrationStartDate != null
        ? _dayOnly(registrationStartDate!)
        : null;
    final regEnd = registrationEndDate != null
        ? _dayOnly(registrationEndDate!)
        : null;

    if (explicit != null) {
      switch (explicit) {
        case SeasonLifecycleStatus.canceled:
          return SeasonLifecycleStatus.canceled;
        case SeasonLifecycleStatus.ended:
          return SeasonLifecycleStatus.ended;
        case SeasonLifecycleStatus.planned:
          if (regStart != null &&
              !today.isBefore(regStart) &&
              (regEnd == null || !today.isAfter(regEnd))) {
            return SeasonLifecycleStatus.registrationsOpen;
          }
          return SeasonLifecycleStatus.planned;
        case SeasonLifecycleStatus.registrationsOpen:
          if (end != null && today.isAfter(end)) {
            return SeasonLifecycleStatus.ended;
          }
          if (regEnd != null && today.isAfter(regEnd)) {
            return SeasonLifecycleStatus.underReview;
          }
          return SeasonLifecycleStatus.registrationsOpen;
        case SeasonLifecycleStatus.underReview:
          if (end != null && today.isAfter(end)) {
            return SeasonLifecycleStatus.ended;
          }
          return SeasonLifecycleStatus.underReview;
        case SeasonLifecycleStatus.scheduled:
          if (end != null && today.isAfter(end)) {
            return SeasonLifecycleStatus.ended;
          }
          if (launch != null && !today.isBefore(launch)) {
            return isActive
                ? SeasonLifecycleStatus.published
                : SeasonLifecycleStatus.ended;
          }
          return SeasonLifecycleStatus.scheduled;
        case SeasonLifecycleStatus.published:
          if (end != null && today.isAfter(end)) {
            return SeasonLifecycleStatus.ended;
          }
          if (!isActive) return SeasonLifecycleStatus.ended;
          if (launch != null && today.isBefore(launch)) {
            return SeasonLifecycleStatus.scheduled;
          }
          return SeasonLifecycleStatus.published;
      }
    }

    // Fallback seguro para documentos legados sem `lifecycleStatus`.
    if (end != null && today.isAfter(end)) {
      return SeasonLifecycleStatus.ended;
    }
    if (!isActive) return SeasonLifecycleStatus.ended;
    if (launch != null && today.isBefore(launch)) {
      return SeasonLifecycleStatus.scheduled;
    }
    return SeasonLifecycleStatus.published;
  }

  /// Indica se lojistas podem enviar produtos para análise nesta coleção.
  bool isOpenForRegistrations([DateTime? now]) {
    if (!allowStoreParticipation) return false;
    final current = effectiveLifecycleStatus(now);
    if (current == SeasonLifecycleStatus.registrationsOpen) return true;
    if (current == SeasonLifecycleStatus.published) {
      if (registrationEndDate == null) return true;
      final today = _dayOnly(now ?? DateTime.now());
      return !today.isAfter(_dayOnly(registrationEndDate!));
    }
    return false;
  }

  /// Respeita a data oficial de lançamento público: nunca expõe campanhas
  /// ainda programadas, em avaliação ou canceladas/planejadas.
  bool isPubliclyVisible([DateTime? now]) =>
      effectiveLifecycleStatus(now) == SeasonLifecycleStatus.published;

  CampaignStatus get status {
    final lifecycle = effectiveLifecycleStatus();
    return switch (lifecycle) {
      SeasonLifecycleStatus.published => CampaignStatus.active,
      SeasonLifecycleStatus.ended ||
      SeasonLifecycleStatus.canceled => CampaignStatus.ended,
      _ => CampaignStatus.upcoming,
    };
  }

  bool get isCurrentlyValid => status == CampaignStatus.active;

  Campaign copyWith({
    String? id,
    String? title,
    String? description,
    String? tag,
    String? headline,
    String? subtitle,
    String? actionLabel,
    String? sectionTitle,
    String? calloutMessage,
    String? iconEmoji,
    IconData? iconData,
    Color? accentColor,
    Color? backgroundColor,
    Color? customBannerColor,
    Color? customTextColor,
    bool? useBannerImage,
    String? bannerImageUrl,
    String? cardImageUrl,
    String? bannerImageData,
    String? cardImageData,
    CampaignImageLayout? bannerImageLayout,
    CampaignImageLayout? cardImageLayout,
    CampaignVisualShape? visualShape,
    List<String>? participantProductIds,
    List<String>? featuredProductIds,
    List<String>? approvedProductIds,
    List<String>? approvedStoreUids,
    List<String>? relatedCategories,
    List<String>? participantStoreNames,
    String? rules,
    DateTime? registrationStartDate,
    DateTime? registrationEndDate,
    DateTime? launchDate,
    DateTime? startDate,
    DateTime? endDate,
    SeasonLifecycleStatus? lifecycleStatus,
    CollectionType? collectionType,
    bool? showInHeroCarousel,
    bool? allowStoreParticipation,
    bool? isActive,
    int? displayOrder,
  }) {
    return Campaign(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      tag: tag ?? this.tag,
      headline: headline ?? this.headline,
      subtitle: subtitle ?? this.subtitle,
      actionLabel: actionLabel ?? this.actionLabel,
      sectionTitle: sectionTitle ?? this.sectionTitle,
      calloutMessage: calloutMessage ?? this.calloutMessage,
      iconEmoji: iconEmoji ?? this.iconEmoji,
      iconData: iconData ?? this.iconData,
      accentColor: accentColor ?? this.accentColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      customBannerColor: customBannerColor ?? this.customBannerColor,
      customTextColor: customTextColor ?? this.customTextColor,
      useBannerImage: useBannerImage ?? this.useBannerImage,
      bannerImageUrl: bannerImageUrl ?? this.bannerImageUrl,
      cardImageUrl: cardImageUrl ?? this.cardImageUrl,
      bannerImageData: bannerImageData ?? this.bannerImageData,
      cardImageData: cardImageData ?? this.cardImageData,
      bannerImageLayout: bannerImageLayout ?? this.bannerImageLayout,
      cardImageLayout: cardImageLayout ?? this.cardImageLayout,
      visualShape: visualShape ?? this.visualShape,
      participantProductIds:
          participantProductIds ?? this.participantProductIds,
      featuredProductIds: featuredProductIds ?? this.featuredProductIds,
      approvedProductIds: approvedProductIds ?? this.approvedProductIds,
      approvedStoreUids: approvedStoreUids ?? this.approvedStoreUids,
      relatedCategories: relatedCategories ?? this.relatedCategories,
      participantStoreNames:
          participantStoreNames ?? this.participantStoreNames,
      rules: rules ?? this.rules,
      registrationStartDate:
          registrationStartDate ?? this.registrationStartDate,
      registrationEndDate: registrationEndDate ?? this.registrationEndDate,
      launchDate: launchDate ?? this.launchDate,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      lifecycleStatus: lifecycleStatus ?? this.lifecycleStatus,
      collectionType: collectionType ?? this.collectionType,
      showInHeroCarousel: showInHeroCarousel ?? this.showInHeroCarousel,
      allowStoreParticipation:
          allowStoreParticipation ?? this.allowStoreParticipation,
      isActive: isActive ?? this.isActive,
      displayOrder: displayOrder ?? this.displayOrder,
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'tag': tag,
      'headline': headline,
      'subtitle': subtitle,
      'actionLabel': actionLabel,
      'sectionTitle': sectionTitle,
      'calloutMessage': calloutMessage,
      'iconEmoji': iconEmoji,
      'accentColor': accentColor.toARGB32(),
      'backgroundColor': backgroundColor.toARGB32(),
      if (customBannerColor != null)
        'customBannerColor': customBannerColor!.toARGB32(),
      if (customTextColor != null)
        'customTextColor': customTextColor!.toARGB32(),
      'useBannerImage': useBannerImage,
      'bannerImageUrl': bannerImageUrl,
      'cardImageUrl': cardImageUrl,
      'bannerImageData': bannerImageData,
      'cardImageData': cardImageData,
      'bannerImageLayout': bannerImageLayout.name,
      'cardImageLayout': cardImageLayout.name,
      if (visualShape != null) 'visualShape': visualShape!.value,
      'participantProductIds': participantProductIds,
      'featuredProductIds': featuredProductIds,
      'approvedProductIds': approvedProductIds,
      'approvedStoreUids': approvedStoreUids,
      'relatedCategories': relatedCategories,
      'participantStoreNames': participantStoreNames,
      'rules': rules,
      'registrationStartDate': registrationStartDate?.toIso8601String(),
      'registrationEndDate': registrationEndDate?.toIso8601String(),
      'launchDate': launchDate?.toIso8601String(),
      'startDate': startDate?.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      if (lifecycleStatus != null) 'lifecycleStatus': lifecycleStatus!.value,
      'collectionType': effectiveCollectionType.value,
      'showInHeroCarousel': showInHeroCarousel,
      'allowStoreParticipation': allowStoreParticipation,
      'isActive': isActive,
      'displayOrder': displayOrder,
    };
  }

  factory Campaign.fromMap(Map<String, dynamic> map) {
    final emoji = map['iconEmoji'] as String? ?? '⭐';
    final launch = _parseDate(map['launchDate']) ?? _parseDate(map['startDate']);
    return Campaign(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      tag: map['tag'] as String? ?? '',
      headline: map['headline'] as String? ?? '',
      subtitle: map['subtitle'] as String? ?? '',
      actionLabel: map['actionLabel'] as String? ?? 'Explorar',
      sectionTitle: map['sectionTitle'] as String?,
      calloutMessage: map['calloutMessage'] as String?,
      iconEmoji: emoji,
      iconData: _resolveIcon(emoji),
      accentColor: Color(map['accentColor'] as int? ?? 0xFF00A86B),
      backgroundColor: Color(map['backgroundColor'] as int? ?? 0xFFE8F7F0),
      customBannerColor: map['customBannerColor'] is int
          ? Color(map['customBannerColor'] as int)
          : null,
      customTextColor: map['customTextColor'] is int
          ? Color(map['customTextColor'] as int)
          : null,
      useBannerImage: map['useBannerImage'] as bool? ?? true,
      bannerImageUrl: map['bannerImageUrl'] as String? ?? '',
      cardImageUrl: map['cardImageUrl'] as String? ?? '',
      bannerImageData: map['bannerImageData'] as String?,
      cardImageData: map['cardImageData'] as String?,
      bannerImageLayout: CampaignImageLayout.fromValue(
        map['bannerImageLayout'] as String?,
      ),
      cardImageLayout: CampaignImageLayout.fromValue(
        map['cardImageLayout'] as String?,
      ),
      visualShape: CampaignVisualShape.tryFromValue(
        map['visualShape'] as String?,
      ),
      participantProductIds: List<String>.from(
        map['participantProductIds'] as List? ?? const [],
      ),
      featuredProductIds: List<String>.from(
        map['featuredProductIds'] as List? ?? const [],
      ),
      approvedProductIds: List<String>.from(
        map['approvedProductIds'] as List? ?? const [],
      ),
      approvedStoreUids: List<String>.from(
        map['approvedStoreUids'] as List? ?? const [],
      ),
      relatedCategories: List<String>.from(
        map['relatedCategories'] as List? ?? const [],
      ),
      participantStoreNames: List<String>.from(
        map['participantStoreNames'] as List? ?? const [],
      ),
      rules: map['rules'] as String? ?? '',
      registrationStartDate: _parseDate(map['registrationStartDate']),
      registrationEndDate: _parseDate(map['registrationEndDate']),
      launchDate: launch,
      startDate: _parseDate(map['startDate']) ?? launch,
      endDate: _parseDate(map['endDate']),
      lifecycleStatus: SeasonLifecycleStatus.tryFromValue(
        map['lifecycleStatus'] as String?,
      ),
      collectionType: CollectionType.tryFromValue(
        map['collectionType'] as String?,
      ),
      showInHeroCarousel: map['showInHeroCarousel'] as bool? ?? true,
      allowStoreParticipation: map['allowStoreParticipation'] as bool? ?? true,
      isActive: map['isActive'] as bool? ?? true,
      displayOrder: map['displayOrder'] as int? ?? 0,
    );
  }

  static IconData _resolveIcon(String emoji) {
    switch (emoji) {
      case '☀️':
        return Icons.wb_sunny_rounded;
      case '❄️':
        return Icons.ac_unit_rounded;
      case '🎁':
        return Icons.card_giftcard_rounded;
      case '🎒':
        return Icons.school_rounded;
      case '🌸':
        return Icons.local_florist_rounded;
      case '⚡':
        return Icons.bolt_rounded;
      case '🛍️':
        return Icons.shopping_bag_rounded;
      case '❤️':
        return Icons.favorite_rounded;
      default:
        return Icons.star_rounded;
    }
  }
}
