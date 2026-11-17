import 'dart:convert';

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

enum CampaignStatus { active, upcoming, ended }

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
    this.useBannerImage = true,
    required this.bannerImageUrl,
    required this.cardImageUrl,
    this.bannerImageData,
    this.cardImageData,
    this.bannerImageLayout = CampaignImageLayout.split,
    this.cardImageLayout = CampaignImageLayout.split,
    this.participantProductIds = const [],
    this.featuredProductIds = const [],
    this.relatedCategories = const [],
    this.participantStoreNames = const [],
    this.startDate,
    this.endDate,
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
  final bool useBannerImage;
  final String bannerImageUrl;
  final String cardImageUrl;

  /// Base64-encoded bytes para o banner principal (device photo picker).
  final String? bannerImageData;

  /// Base64-encoded bytes para a foto do card da home (device photo picker).
  final String? cardImageData;

  /// Layout da foto do banner principal na vitrine.
  final CampaignImageLayout bannerImageLayout;

  /// Layout da foto do card da tela inicial.
  final CampaignImageLayout cardImageLayout;
  final List<String> participantProductIds;
  final List<String> featuredProductIds;
  final List<String> relatedCategories;
  final List<String> participantStoreNames;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool isActive;
  final int displayOrder;

  /// Bytes do banner decodificados (null se não houver dados locais).
  List<int>? get bannerImageBytes =>
      bannerImageData != null ? base64Decode(bannerImageData!) : null;

  /// Bytes do card decodificados (null se não houver dados locais).
  List<int>? get cardImageBytes =>
      cardImageData != null ? base64Decode(cardImageData!) : null;

  CampaignStatus get status {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = startDate == null
        ? null
        : DateTime(startDate!.year, startDate!.month, startDate!.day);
    final end = endDate == null
        ? null
        : DateTime(endDate!.year, endDate!.month, endDate!.day);

    if (end != null && today.isAfter(end)) return CampaignStatus.ended;
    if (start != null && today.isBefore(start)) return CampaignStatus.upcoming;
    if (!isActive) return CampaignStatus.ended;
    return CampaignStatus.active;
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
    bool? useBannerImage,
    String? bannerImageUrl,
    String? cardImageUrl,
    String? bannerImageData,
    String? cardImageData,
    CampaignImageLayout? bannerImageLayout,
    CampaignImageLayout? cardImageLayout,
    List<String>? participantProductIds,
    List<String>? featuredProductIds,
    List<String>? relatedCategories,
    List<String>? participantStoreNames,
    DateTime? startDate,
    DateTime? endDate,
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
      useBannerImage: useBannerImage ?? this.useBannerImage,
      bannerImageUrl: bannerImageUrl ?? this.bannerImageUrl,
      cardImageUrl: cardImageUrl ?? this.cardImageUrl,
      bannerImageData: bannerImageData ?? this.bannerImageData,
      cardImageData: cardImageData ?? this.cardImageData,
      bannerImageLayout: bannerImageLayout ?? this.bannerImageLayout,
      cardImageLayout: cardImageLayout ?? this.cardImageLayout,
      participantProductIds:
          participantProductIds ?? this.participantProductIds,
      featuredProductIds: featuredProductIds ?? this.featuredProductIds,
      relatedCategories: relatedCategories ?? this.relatedCategories,
      participantStoreNames:
          participantStoreNames ?? this.participantStoreNames,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isActive: isActive ?? this.isActive,
      displayOrder: displayOrder ?? this.displayOrder,
    );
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
      'useBannerImage': useBannerImage,
      'bannerImageUrl': bannerImageUrl,
      'cardImageUrl': cardImageUrl,
      'bannerImageData': bannerImageData,
      'cardImageData': cardImageData,
      'bannerImageLayout': bannerImageLayout.name,
      'cardImageLayout': cardImageLayout.name,
      'participantProductIds': participantProductIds,
      'featuredProductIds': featuredProductIds,
      'relatedCategories': relatedCategories,
      'participantStoreNames': participantStoreNames,
      'startDate': startDate?.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'isActive': isActive,
      'displayOrder': displayOrder,
    };
  }

  factory Campaign.fromMap(Map<String, dynamic> map) {
    final emoji = map['iconEmoji'] as String? ?? '⭐';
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
      participantProductIds: List<String>.from(
        map['participantProductIds'] as List? ?? const [],
      ),
      featuredProductIds: List<String>.from(
        map['featuredProductIds'] as List? ?? const [],
      ),
      relatedCategories: List<String>.from(
        map['relatedCategories'] as List? ?? const [],
      ),
      participantStoreNames: List<String>.from(
        map['participantStoreNames'] as List? ?? const [],
      ),
      startDate: map['startDate'] != null
          ? DateTime.tryParse(map['startDate'] as String)
          : null,
      endDate: map['endDate'] != null
          ? DateTime.tryParse(map['endDate'] as String)
          : null,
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
