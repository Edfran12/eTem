import 'package:flutter/material.dart';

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
    required this.bannerImageUrl,
    required this.cardImageUrl,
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
  final String bannerImageUrl;
  final String cardImageUrl;
  final List<String> participantProductIds;
  final List<String> featuredProductIds;
  final List<String> relatedCategories;
  final List<String> participantStoreNames;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool isActive;
  final int displayOrder;

  bool get isCurrentlyValid {
    if (!isActive) return false;
    final now = DateTime.now();
    if (startDate != null && now.isBefore(startDate!)) return false;
    if (endDate != null && now.isAfter(endDate!)) return false;
    return true;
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
      'bannerImageUrl': bannerImageUrl,
      'cardImageUrl': cardImageUrl,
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
      iconEmoji: map['iconEmoji'] as String? ?? '⭐',
      iconData: Icons.star_rounded,
      accentColor: Color(map['accentColor'] as int? ?? 0xFF00A86B),
      backgroundColor: Color(map['backgroundColor'] as int? ?? 0xFFE8F7F0),
      bannerImageUrl: map['bannerImageUrl'] as String? ?? '',
      cardImageUrl: map['cardImageUrl'] as String? ?? '',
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
}
