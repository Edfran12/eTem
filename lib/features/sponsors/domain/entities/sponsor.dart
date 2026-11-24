import 'package:cloud_firestore/cloud_firestore.dart';

enum SponsorTargetType {
  store('store', 'Loja cadastrada'),
  category('category', 'Categoria de busca'),
  campaign('campaign', 'Temporada / campanha'),
  url('url', 'Link externo');

  const SponsorTargetType(this.value, this.label);

  final String value;
  final String label;

  static SponsorTargetType fromValue(String? raw) {
    return SponsorTargetType.values.firstWhere(
      (type) => type.value == raw,
      orElse: () => SponsorTargetType.store,
    );
  }
}

class Sponsor {
  const Sponsor({
    required this.id,
    required this.name,
    this.badge = 'PATROCINADOR',
    this.title = '',
    this.offerText = '',
    this.actionLabel = 'Acessar',
    this.logoUrl = '',
    this.bannerUrl = '',
    this.targetType = SponsorTargetType.store,
    this.targetValue = '',
    this.storeOwnerUid = '',
    this.displayOrder = 0,
    this.isActive = true,
    this.startDate,
    this.endDate,
  });

  final String id;
  final String name;
  final String badge;
  final String title;
  final String offerText;
  final String actionLabel;
  final String logoUrl;
  final String bannerUrl;
  final SponsorTargetType targetType;
  final String targetValue;
  final String storeOwnerUid;
  final int displayOrder;
  final bool isActive;
  final DateTime? startDate;
  final DateTime? endDate;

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
    String? badge,
    String? title,
    String? offerText,
    String? actionLabel,
    String? logoUrl,
    String? bannerUrl,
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
      badge: badge ?? this.badge,
      title: title ?? this.title,
      offerText: offerText ?? this.offerText,
      actionLabel: actionLabel ?? this.actionLabel,
      logoUrl: logoUrl ?? this.logoUrl,
      bannerUrl: bannerUrl ?? this.bannerUrl,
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
    return Sponsor(
      id: id.isEmpty ? (data['id'] as String? ?? '') : id,
      name: data['name'] as String? ?? '',
      badge: data['badge'] as String? ?? 'PATROCINADOR',
      title: data['title'] as String? ?? '',
      offerText: data['offerText'] as String? ?? '',
      actionLabel: data['actionLabel'] as String? ?? 'Acessar',
      logoUrl: data['logoUrl'] as String? ?? '',
      bannerUrl: data['bannerUrl'] as String? ?? '',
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
    'badge': badge,
    'title': title,
    'offerText': offerText,
    'actionLabel': actionLabel,
    'logoUrl': logoUrl,
    'bannerUrl': bannerUrl,
    'targetType': targetType.value,
    'targetValue': targetValue,
    'storeOwnerUid': storeOwnerUid,
    'displayOrder': displayOrder,
    'isActive': isActive,
    if (startDate != null) 'startDate': startDate!.toIso8601String(),
    if (endDate != null) 'endDate': endDate!.toIso8601String(),
  };
}
