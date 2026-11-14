import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../media/data/repositories/media_asset_repository.dart';
import '../../../media/domain/entities/media_asset.dart';
import 'cloudinary_image_uploader.dart';

class PromoBannerSettings {
  PromoBannerSettings._({
    required Set<String> enabledBannerIds,
    required Map<String, int> durationsSeconds,
    required Map<String, int> backgroundColorsArgb,
    required Map<String, String> imageData,
    required Map<String, String> imageUrls,
    required Map<String, String> storeLogoData,
    required Map<String, String> storeLogoUrls,
    required Set<String> imageOnlyBannerIds,
    required Map<String, String> titles,
    required Map<String, String> descriptions,
    required Map<String, String> badges,
    required Map<String, String> actionLabels,
    required Map<String, String> productCategories,
    required Map<String, String> imageFitModes,
    required List<CustomPromoBanner> customBanners,
    required Map<String, String> clientStoreNames,
    required Map<String, int> prioritySlots,
    required Map<String, String> startDatesIso,
    required Map<String, String> endDatesIso,
    required Map<String, String> targetCities,
  }) : enabledBannerIds = Set.unmodifiable(enabledBannerIds),
       durationsSeconds = Map.unmodifiable(durationsSeconds),
       backgroundColorsArgb = Map.unmodifiable(backgroundColorsArgb),
       imageData = Map.unmodifiable(imageData),
       imageUrls = Map.unmodifiable(imageUrls),
       storeLogoData = Map.unmodifiable(storeLogoData),
       storeLogoUrls = Map.unmodifiable(storeLogoUrls),
       imageOnlyBannerIds = Set.unmodifiable(imageOnlyBannerIds),
       titles = Map.unmodifiable(titles),
       descriptions = Map.unmodifiable(descriptions),
       badges = Map.unmodifiable(badges),
       actionLabels = Map.unmodifiable(actionLabels),
       productCategories = Map.unmodifiable(productCategories),
       imageFitModes = Map.unmodifiable(imageFitModes),
       customBanners = List.unmodifiable(customBanners),
       clientStoreNames = Map.unmodifiable(clientStoreNames),
       prioritySlots = Map.unmodifiable(prioritySlots),
       startDatesIso = Map.unmodifiable(startDatesIso),
       endDatesIso = Map.unmodifiable(endDatesIso),
       targetCities = Map.unmodifiable(targetCities);

  static const bannerIds = {'local', 'offers', 'chat'};
  static const maximumStoredImageBytes = 700 * 1024;
  static const maximumTotalImageBytes = 900 * 1024;
  static const minimumDurationSeconds = 1;
  static const maximumDurationSeconds = 30;

  final Set<String> enabledBannerIds;
  final Map<String, int> durationsSeconds;
  final Map<String, int> backgroundColorsArgb;
  final Map<String, String> imageData;
  final Map<String, String> imageUrls;
  final Map<String, String> storeLogoData;
  final Map<String, String> storeLogoUrls;
  final Set<String> imageOnlyBannerIds;
  final Map<String, String> titles;
  final Map<String, String> descriptions;
  final Map<String, String> badges;
  final Map<String, String> actionLabels;
  final Map<String, String> productCategories;
  final Map<String, String> imageFitModes;
  final List<CustomPromoBanner> customBanners;
  final Map<String, String> clientStoreNames;
  final Map<String, int> prioritySlots;
  final Map<String, String> startDatesIso;
  final Map<String, String> endDatesIso;
  final Map<String, String> targetCities;

  Set<String> get allBannerIds => {
    ...bannerIds,
    ...customBanners.map((banner) => banner.id),
  };

  String? imageUrlFor(String bannerId) => imageUrls[bannerId];
  String? storeLogoFor(String bannerId) => storeLogoData[bannerId];
  String? storeLogoUrlFor(String bannerId) => storeLogoUrls[bannerId];

  factory PromoBannerSettings.defaults() {
    return PromoBannerSettings._(
      enabledBannerIds: bannerIds,
      durationsSeconds: {for (final id in bannerIds) id: 5},
      backgroundColorsArgb: {
        'local': 0xFF173738,
        'offers': 0xFF0F5A47,
        'chat': 0xFF203A43,
      },
      imageData: const {},
      imageUrls: const {},
      storeLogoData: const {},
      storeLogoUrls: const {},
      imageOnlyBannerIds: const {},
      titles: const {},
      descriptions: const {},
      badges: const {},
      actionLabels: {
        'local': 'Confira agora',
        'offers': 'Ver ofertas',
        'chat': 'Ver produtos',
      },
      productCategories: {for (final id in bannerIds) id: 'Todos'},
      imageFitModes: const {},
      customBanners: const [],
      clientStoreNames: const {
        'local': 'Comércio Local',
        'offers': 'Lojas do Centro',
        'chat': 'Parceiros eTem',
      },
      prioritySlots: const {'local': 1, 'offers': 2, 'chat': 3},
      startDatesIso: const {},
      endDatesIso: const {},
      targetCities: const {
        'local': 'Todas',
        'offers': 'Todas',
        'chat': 'Todas',
      },
    );
  }

  factory PromoBannerSettings.create({
    required Set<String> enabledBannerIds,
    required Map<String, int> durationsSeconds,
    Map<String, int>? backgroundColorsArgb,
    Map<String, String>? imageData,
    Map<String, String>? imageUrls,
    Map<String, String>? storeLogoData,
    Map<String, String>? storeLogoUrls,
    Set<String>? imageOnlyBannerIds,
    Map<String, String>? titles,
    Map<String, String>? descriptions,
    Map<String, String>? badges,
    Map<String, String>? actionLabels,
    Map<String, String>? productCategories,
    Map<String, String>? imageFitModes,
    List<CustomPromoBanner> customBanners = const [],
    Map<String, String>? clientStoreNames,
    Map<String, int>? prioritySlots,
    Map<String, String>? startDatesIso,
    Map<String, String>? endDatesIso,
    Map<String, String>? targetCities,
  }) {
    final customIds = customBanners.map((banner) => banner.id).toSet();
    final allIds = {...bannerIds, ...customIds};
    final colors = {
      'local': 0xFF173738,
      'offers': 0xFF0F5A47,
      'chat': 0xFF203A43,
      for (final id in customIds) id: 0xFF173738,
      ...?backgroundColorsArgb,
    };
    final durations = {for (final id in allIds) id: 5, ...durationsSeconds};
    final images = imageData ?? const <String, String>{};
    final urls = imageUrls ?? const <String, String>{};
    final logos = storeLogoData ?? const <String, String>{};
    final logoUrls = storeLogoUrls ?? const <String, String>{};
    final imageOnly = imageOnlyBannerIds ?? const <String>{};
    final actions = {
      'local': 'Confira agora',
      'offers': 'Ver ofertas',
      'chat': 'Ver produtos',
      for (final id in customIds) id: 'Confira agora',
      ...?actionLabels,
    };
    final categories = {
      for (final id in allIds) id: 'Todos',
      ...?productCategories,
    };
    final fitModes = imageFitModes ?? const <String, String>{};
    final clients = {
      'local': 'Comércio Local',
      'offers': 'Lojas do Centro',
      'chat': 'Parceiros eTem',
      for (final id in customIds) id: '',
      ...?clientStoreNames,
    };
    final slots = {
      'local': 1,
      'offers': 2,
      'chat': 3,
      for (var i = 0; i < customBanners.length; i++) customBanners[i].id: 4 + i,
      ...?prioritySlots,
    };
    final starts = startDatesIso ?? const <String, String>{};
    final ends = endDatesIso ?? const <String, String>{};
    final cities = {for (final id in allIds) id: 'Todas', ...?targetCities};

    final availableImageKeys = {...images.keys, ...urls.keys};

    if (customIds.length != customBanners.length ||
        customIds.any((id) => bannerIds.contains(id)) ||
        enabledBannerIds.isEmpty ||
        !allIds.containsAll(enabledBannerIds) ||
        durations.keys.toSet().difference(allIds).isNotEmpty ||
        durations.values.any(
          (seconds) =>
              seconds < minimumDurationSeconds ||
              seconds > maximumDurationSeconds,
        ) ||
        colors.keys.toSet().difference(allIds).isNotEmpty ||
        images.keys.toSet().difference(allIds).isNotEmpty ||
        urls.keys.toSet().difference(allIds).isNotEmpty ||
        logos.keys.toSet().difference(allIds).isNotEmpty ||
        logoUrls.keys.toSet().difference(allIds).isNotEmpty ||
        !availableImageKeys.containsAll(imageOnly) ||
        imageOnly.difference(allIds).isNotEmpty ||
        (titles?.keys.toSet().difference(allIds).isNotEmpty ?? false) ||
        (descriptions?.keys.toSet().difference(allIds).isNotEmpty ?? false) ||
        (badges?.keys.toSet().difference(allIds).isNotEmpty ?? false) ||
        actions.keys.toSet().difference(allIds).isNotEmpty ||
        actions.values.any((label) => label.trim().isEmpty) ||
        categories.keys.toSet().difference(allIds).isNotEmpty ||
        categories.values.any((category) => category.trim().isEmpty) ||
        fitModes.keys.toSet().difference(allIds).isNotEmpty ||
        fitModes.values.any((mode) => mode != 'cover' && mode != 'contain') ||
        images.values.any(
          (image) => base64Decode(image).length > maximumStoredImageBytes,
        ) ||
        logos.values.any(
          (image) => base64Decode(image).length > maximumStoredImageBytes,
        ) ||
        [...images.values, ...logos.values].fold<int>(
              0,
              (total, image) => total + base64Decode(image).length,
            ) >
            maximumTotalImageBytes) {
      throw const FormatException('Configuração inválida para os cards.');
    }

    return PromoBannerSettings._(
      enabledBannerIds: enabledBannerIds,
      durationsSeconds: durations,
      backgroundColorsArgb: colors,
      imageData: images,
      imageUrls: urls,
      storeLogoData: logos,
      storeLogoUrls: logoUrls,
      imageOnlyBannerIds: imageOnly,
      titles: titles ?? const {},
      descriptions: descriptions ?? const {},
      badges: badges ?? const {},
      actionLabels: actions,
      productCategories: categories,
      imageFitModes: fitModes,
      customBanners: customBanners,
      clientStoreNames: clients,
      prioritySlots: slots,
      startDatesIso: starts,
      endDatesIso: ends,
      targetCities: cities,
    );
  }

  bool isEnabled(String bannerId) => enabledBannerIds.contains(bannerId);

  int durationFor(String bannerId) => durationsSeconds[bannerId]!;

  int colorFor(String bannerId) => backgroundColorsArgb[bannerId]!;

  String? imageFor(String bannerId) => imageData[bannerId];

  bool isImageOnly(String bannerId) => imageOnlyBannerIds.contains(bannerId);

  String titleFor(String bannerId, String fallback) =>
      titles[bannerId] ?? fallback;

  String descriptionFor(String bannerId, String fallback) =>
      descriptions[bannerId] ?? fallback;

  String badgeFor(String bannerId, String fallback) =>
      badges[bannerId] ?? fallback;

  String actionLabelFor(String bannerId) => actionLabels[bannerId]!;

  String productCategoryFor(String bannerId) => productCategories[bannerId]!;

  String imageFitFor(String bannerId) => imageFitModes[bannerId] ?? 'contain';

  String clientStoreNameFor(String bannerId, [String fallback = '']) {
    final client = clientStoreNames[bannerId];
    return (client != null && client.trim().isNotEmpty) ? client : fallback;
  }

  int prioritySlotFor(String bannerId, [int fallback = 99]) =>
      prioritySlots[bannerId] ?? fallback;

  DateTime? startDateTimeFor(String bannerId) {
    final iso = startDatesIso[bannerId];
    if (iso == null || iso.trim().isEmpty) return null;
    return DateTime.tryParse(iso);
  }

  DateTime? endDateTimeFor(String bannerId) {
    final iso = endDatesIso[bannerId];
    if (iso == null || iso.trim().isEmpty) return null;
    return DateTime.tryParse(iso);
  }

  String targetCityFor(String bannerId, [String fallback = 'Todas']) =>
      targetCities[bannerId] ?? fallback;

  bool isScheduledActive(String bannerId, {DateTime? now, String? city}) {
    if (!isEnabled(bannerId)) return false;
    final currentTime = now ?? DateTime.now();

    final targetCity = targetCityFor(bannerId);
    if (city != null && city.trim().isNotEmpty && targetCity != 'Todas') {
      if (targetCity.trim().toLowerCase() != city.trim().toLowerCase()) {
        return false;
      }
    }

    final start = startDateTimeFor(bannerId);
    if (start != null && currentTime.isBefore(start)) {
      return false;
    }

    final end = endDateTimeFor(bannerId);
    if (end != null && currentTime.isAfter(end)) {
      return false;
    }

    return true;
  }

  PromoBannerSettings copyWith({
    Set<String>? enabledBannerIds,
    Map<String, int>? durationsSeconds,
    Map<String, int>? backgroundColorsArgb,
    Map<String, String>? imageData,
    Map<String, String>? imageUrls,
    Map<String, String>? storeLogoData,
    Map<String, String>? storeLogoUrls,
    Set<String>? imageOnlyBannerIds,
    Map<String, String>? titles,
    Map<String, String>? descriptions,
    Map<String, String>? badges,
    Map<String, String>? actionLabels,
    Map<String, String>? productCategories,
    Map<String, String>? imageFitModes,
    List<CustomPromoBanner>? customBanners,
    Map<String, String>? clientStoreNames,
    Map<String, int>? prioritySlots,
    Map<String, String>? startDatesIso,
    Map<String, String>? endDatesIso,
    Map<String, String>? targetCities,
  }) {
    return PromoBannerSettings.create(
      enabledBannerIds: enabledBannerIds ?? this.enabledBannerIds,
      durationsSeconds: durationsSeconds ?? this.durationsSeconds,
      backgroundColorsArgb: backgroundColorsArgb ?? this.backgroundColorsArgb,
      imageData: imageData ?? this.imageData,
      imageUrls: imageUrls ?? this.imageUrls,
      storeLogoData: storeLogoData ?? this.storeLogoData,
      storeLogoUrls: storeLogoUrls ?? this.storeLogoUrls,
      imageOnlyBannerIds: imageOnlyBannerIds ?? this.imageOnlyBannerIds,
      titles: titles ?? this.titles,
      descriptions: descriptions ?? this.descriptions,
      badges: badges ?? this.badges,
      actionLabels: actionLabels ?? this.actionLabels,
      productCategories: productCategories ?? this.productCategories,
      imageFitModes: imageFitModes ?? this.imageFitModes,
      customBanners: customBanners ?? this.customBanners,
      clientStoreNames: clientStoreNames ?? this.clientStoreNames,
      prioritySlots: prioritySlots ?? this.prioritySlots,
      startDatesIso: startDatesIso ?? this.startDatesIso,
      endDatesIso: endDatesIso ?? this.endDatesIso,
      targetCities: targetCities ?? this.targetCities,
    );
  }

  Map<String, Object> toJson() => {
    'enabledBannerIds': enabledBannerIds.toList(),
    'durationsSeconds': durationsSeconds,
    'backgroundColorsArgb': backgroundColorsArgb,
    'imageData': imageData,
    'imageUrls': imageUrls,
    'storeLogoData': storeLogoData,
    'storeLogoUrls': storeLogoUrls,
    'imageOnlyBannerIds': imageOnlyBannerIds.toList(),
    'titles': titles,
    'descriptions': descriptions,
    'badges': badges,
    'actionLabels': actionLabels,
    'productCategories': productCategories,
    'imageFitModes': imageFitModes,
    'customBanners': customBanners.map((banner) => banner.toJson()).toList(),
    'clientStoreNames': clientStoreNames,
    'prioritySlots': prioritySlots,
    'startDatesIso': startDatesIso,
    'endDatesIso': endDatesIso,
    'targetCities': targetCities,
  };

  factory PromoBannerSettings.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Dados dos cards têm formato inválido.');
    }

    final enabled = value['enabledBannerIds'];
    final durations = value['durationsSeconds'];
    final colors = value['backgroundColorsArgb'];
    final images = value['imageData'];
    final imageUrls = value['imageUrls'];
    final storeLogoData = value['storeLogoData'];
    final storeLogoUrls = value['storeLogoUrls'];
    final imageOnly = value['imageOnlyBannerIds'];
    final titles = value['titles'];
    final descriptions = value['descriptions'];
    final badges = value['badges'];
    final actionLabels = value['actionLabels'];
    final productCategories = value['productCategories'];
    final imageFitModes = value['imageFitModes'];
    final custom = value['customBanners'];
    final customInvalid =
        custom != null &&
        (custom is! List ||
            custom.any((item) => item is! Map<String, dynamic>));
    if (enabled is! List || durations is! Map<String, dynamic>) {
      throw const FormatException('Dados dos cards estão incompletos.');
    }

    final clientStoreNames = value['clientStoreNames'];
    final prioritySlots = value['prioritySlots'];
    final startDatesIso = value['startDatesIso'];
    final endDatesIso = value['endDatesIso'];
    final targetCities = value['targetCities'];

    if (enabled.any((id) => id is! String) ||
        durations.values.any((seconds) => seconds is! int) ||
        (colors != null &&
            (colors is! Map<String, dynamic> ||
                colors.values.any((color) => color is! int))) ||
        (images != null &&
            (images is! Map<String, dynamic> ||
                images.values.any((image) => image is! String))) ||
        (imageUrls != null &&
            (imageUrls is! Map<String, dynamic> ||
                imageUrls.values.any((image) => image is! String))) ||
        (storeLogoData != null &&
            (storeLogoData is! Map<String, dynamic> ||
                storeLogoData.values.any((image) => image is! String))) ||
        (storeLogoUrls != null &&
            (storeLogoUrls is! Map<String, dynamic> ||
                storeLogoUrls.values.any((image) => image is! String))) ||
        (imageOnly != null &&
            (imageOnly is! List || imageOnly.any((id) => id is! String))) ||
        (titles != null &&
            (titles is! Map<String, dynamic> ||
                titles.values.any((text) => text is! String))) ||
        (descriptions != null &&
            (descriptions is! Map<String, dynamic> ||
                descriptions.values.any((text) => text is! String))) ||
        (badges != null &&
            (badges is! Map<String, dynamic> ||
                badges.values.any((text) => text is! String))) ||
        (actionLabels != null &&
            (actionLabels is! Map<String, dynamic> ||
                actionLabels.values.any((text) => text is! String))) ||
        (productCategories != null &&
            (productCategories is! Map<String, dynamic> ||
                productCategories.values.any((text) => text is! String))) ||
        (imageFitModes != null &&
            (imageFitModes is! Map<String, dynamic> ||
                imageFitModes.values.any((text) => text is! String))) ||
        customInvalid) {
      throw const FormatException('Dados dos cards têm valores inválidos.');
    }

    return PromoBannerSettings.create(
      enabledBannerIds: enabled.cast<String>().toSet(),
      durationsSeconds: durations.cast<String, int>(),
      backgroundColorsArgb: colors == null
          ? null
          : (colors as Map<String, dynamic>).cast<String, int>(),
      imageData: images == null
          ? null
          : (images as Map<String, dynamic>).cast<String, String>(),
      imageUrls: imageUrls == null
          ? null
          : (imageUrls as Map<String, dynamic>).cast<String, String>(),
      storeLogoData: storeLogoData == null
          ? null
          : (storeLogoData as Map<String, dynamic>).cast<String, String>(),
      storeLogoUrls: storeLogoUrls == null
          ? null
          : (storeLogoUrls as Map<String, dynamic>).cast<String, String>(),
      imageOnlyBannerIds: imageOnly == null
          ? null
          : (imageOnly as List).cast<String>().toSet(),
      titles: titles == null
          ? null
          : (titles as Map<String, dynamic>).cast<String, String>(),
      descriptions: descriptions == null
          ? null
          : (descriptions as Map<String, dynamic>).cast<String, String>(),
      badges: badges == null
          ? null
          : (badges as Map<String, dynamic>).cast<String, String>(),
      actionLabels: actionLabels == null
          ? null
          : (actionLabels as Map<String, dynamic>).cast<String, String>(),
      productCategories: productCategories == null
          ? null
          : (productCategories as Map<String, dynamic>).cast<String, String>(),
      imageFitModes: imageFitModes == null
          ? null
          : (imageFitModes as Map<String, dynamic>).cast<String, String>(),
      customBanners: custom == null
          ? const []
          : (custom as List)
                .cast<Map<String, dynamic>>()
                .map(CustomPromoBanner.fromJson)
                .toList(),
      clientStoreNames: clientStoreNames is Map<String, dynamic>
          ? clientStoreNames.cast<String, String>()
          : null,
      prioritySlots: prioritySlots is Map<String, dynamic>
          ? prioritySlots.cast<String, int>()
          : null,
      startDatesIso: startDatesIso is Map<String, dynamic>
          ? startDatesIso.cast<String, String>()
          : null,
      endDatesIso: endDatesIso is Map<String, dynamic>
          ? endDatesIso.cast<String, String>()
          : null,
      targetCities: targetCities is Map<String, dynamic>
          ? targetCities.cast<String, String>()
          : null,
    );
  }
}

class CustomPromoBanner {
  const CustomPromoBanner({
    required this.id,
    required this.title,
    required this.description,
    required this.badge,
  });

  final String id;
  final String title;
  final String description;
  final String badge;

  Map<String, String> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'badge': badge,
  };

  factory CustomPromoBanner.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final description = json['description'];
    final badge = json['badge'];
    if (id is! String ||
        title is! String ||
        description is! String ||
        badge is! String) {
      throw const FormatException('Propaganda personalizada inválida.');
    }
    return CustomPromoBanner(
      id: id,
      title: title,
      description: description,
      badge: badge,
    );
  }
}

class PromoBannerSettingsStore {
  PromoBannerSettingsStore._();

  static const _storageKey = 'promo_banner_settings_v1';
  static const _campaignCollection = 'promoSettings';
  static const _publishedCampaignCollection = 'publicPromoSettings';
  static final settings = ValueNotifier(PromoBannerSettings.defaults());
  static Future<void>? _loading;
  static bool _loaded = false;

  static Future<void> loadOwner(String ownerUid) => _loadOwner(ownerUid);

  static PromoBannerSettings? _publicSettings(
    PromoBannerSettings settings, {
    required bool includeBuiltIns,
  }) {
    final custom = settings.customBanners;
    final enabled = settings.enabledBannerIds;
    final hasActiveCustom = custom.any((banner) => enabled.contains(banner.id));
    if (!includeBuiltIns && !hasActiveCustom) {
      return null;
    }
    return settings;
  }

  static Future<void> load() async {
    if (_loaded) return;
    final activeLoad = _loading;
    if (activeLoad != null) return activeLoad;

    final loading = _readFromStorage();
    _loading = loading;
    try {
      await loading;
      _loaded = true;
    } on Object {
      _loading = null;
      rethrow;
    }
  }

  static Future<void> _readFromStorage() async {
    final preferences = await SharedPreferences.getInstance();
    final json = preferences.getString(_storageKey);
    if (json == null) {
      settings.value = PromoBannerSettings.defaults();
      return;
    }

    settings.value = PromoBannerSettings.fromJson(jsonDecode(json));
  }

  static Future<void> _loadOwner(String ownerUid) async {
    final snapshot = await FirebaseFirestore.instance
        .collection(_campaignCollection)
        .doc(ownerUid)
        .get();
    final data = snapshot.data();
    final campaignSettings = data?['settings'];
    settings.value = snapshot.exists && campaignSettings != null
        ? PromoBannerSettings.fromJson(campaignSettings)
        : PromoBannerSettings.defaults();
  }

  static Future<void> loadAllPublished() async {
    final parsed = <({String ownerUid, PromoBannerSettings settings})>[];
    final campaigns = await FirebaseFirestore.instance
        .collection(_publishedCampaignCollection)
        .get();
    final adminIds = <String>{};
    for (final document in campaigns.docs) {
      final data = document.data();
      final rawSettings = data['settings'];
      if (rawSettings == null) continue;
      parsed.add((
        ownerUid: document.id,
        settings: PromoBannerSettings.fromJson(rawSettings),
      ));
      if (data['isGlobalAdmin'] == true) adminIds.add(document.id);
    }
    settings.value = _mergePublishedSettings(parsed, adminIds);
  }

  static PromoBannerSettings _mergePublishedSettings(
    List<({String ownerUid, PromoBannerSettings settings})> campaigns,
    Set<String> adminIds,
  ) {
    final adminCampaign = campaigns.where(
      (campaign) => adminIds.contains(campaign.ownerUid),
    );
    final global = adminCampaign.isEmpty
        ? PromoBannerSettings.defaults()
        : adminCampaign.first.settings;
    final customCampaigns = campaigns
        .expand(
          (campaign) => campaign.settings.customBanners.map(
            (banner) => (ownerUid: campaign.ownerUid, banner: banner),
          ),
        )
        .toList();
    final enabledIds = <String>{
      ...PromoBannerSettings.bannerIds.where(global.isEnabled),
      ...customCampaigns
          .where(
            (campaign) => campaigns
                .firstWhere((entry) => entry.ownerUid == campaign.ownerUid)
                .settings
                .isEnabled(campaign.banner.id),
          )
          .map((campaign) => campaign.banner.id),
    };
    if (enabledIds.isEmpty) enabledIds.add('local');

    Map<String, T> mergeMap<T>(
      Map<String, T> Function(PromoBannerSettings) select,
    ) {
      final result = <String, T>{};
      for (final id in PromoBannerSettings.bannerIds) {
        final value = select(global)[id];
        if (value != null) result[id] = value;
      }
      for (final campaign in campaigns) {
        for (final custom in campaign.settings.customBanners) {
          final value = select(campaign.settings)[custom.id];
          if (value != null) result[custom.id] = value;
        }
      }
      return result;
    }

    final customBanners = customCampaigns
        .map((campaign) => campaign.banner)
        .toList();
    final imageOnly = <String>{};
    for (final campaign in campaigns) {
      imageOnly.addAll(
        campaign.settings.imageOnlyBannerIds.where(
          (id) => customBanners.any((banner) => banner.id == id),
        ),
      );
    }

    return PromoBannerSettings.create(
      enabledBannerIds: enabledIds,
      durationsSeconds: mergeMap((value) => value.durationsSeconds),
      backgroundColorsArgb: mergeMap((value) => value.backgroundColorsArgb),
      imageData: mergeMap((value) => value.imageData),
      imageUrls: mergeMap((value) => value.imageUrls),
      storeLogoData: mergeMap((value) => value.storeLogoData),
      storeLogoUrls: mergeMap((value) => value.storeLogoUrls),
      imageOnlyBannerIds: imageOnly,
      titles: mergeMap((value) => value.titles),
      descriptions: mergeMap((value) => value.descriptions),
      badges: mergeMap((value) => value.badges),
      actionLabels: mergeMap((value) => value.actionLabels),
      productCategories: mergeMap((value) => value.productCategories),
      imageFitModes: mergeMap((value) => value.imageFitModes),
      customBanners: customBanners,
      clientStoreNames: mergeMap((value) => value.clientStoreNames),
      prioritySlots: mergeMap((value) => value.prioritySlots),
      startDatesIso: mergeMap((value) => value.startDatesIso),
      endDatesIso: mergeMap((value) => value.endDatesIso),
      targetCities: mergeMap((value) => value.targetCities),
    );
  }

  static Future<void> save(
    PromoBannerSettings value, {
    String? ownerUid,
  }) async {
    if (ownerUid != null) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw StateError('Entre na sua conta para salvar as campanhas.');
      }
      if (user.uid != ownerUid) {
        final role = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (role.data()?['role'] != 'admin') {
          throw StateError('Você não tem permissão para editar esta conta.');
        }
      }

      final ownerProfile = await FirebaseFirestore.instance
          .collection('users')
          .doc(ownerUid)
          .get();
      final ownerRole = ownerProfile.data()?['role'];
      if (ownerRole != 'admin' && ownerRole != 'advertiser') {
        throw StateError('Esta conta não pode publicar campanhas.');
      }

      final imageUrls = Map<String, String>.of(value.imageUrls);
      for (final entry in value.imageData.entries) {
        final bytes = base64Decode(entry.value);
        final uploadResult = await CloudinaryImageUploader.upload(
          bytes: bytes,
          folder: 'etem/banners/$ownerUid',
          tags: ['banner', 'userId_$ownerUid'],
        );
        imageUrls[entry.key] = uploadResult.secureUrl;

        try {
          await MediaAssetRepository.saveAsset(
            MediaAsset(
              id: '',
              imageUrl: uploadResult.secureUrl,
              publicId: uploadResult.publicId,
              userId: ownerUid,
              type: 'banner',
              createdAt: DateTime.now(),
            ),
          );
        } catch (e) {
          debugPrint('Falha ao registrar ativo na galeria: $e');
        }
      }
      final storeLogoUrls = Map<String, String>.of(value.storeLogoUrls);
      for (final entry in value.storeLogoData.entries) {
        final bytes = base64Decode(entry.value);
        final uploadResult = await CloudinaryImageUploader.upload(
          bytes: bytes,
          folder: 'etem/store-logos/$ownerUid',
          tags: ['store-logo', 'userId_$ownerUid'],
        );
        storeLogoUrls[entry.key] = uploadResult.secureUrl;

        try {
          await MediaAssetRepository.saveAsset(
            MediaAsset(
              id: '',
              imageUrl: uploadResult.secureUrl,
              publicId: uploadResult.publicId,
              userId: ownerUid,
              type: 'perfil',
              createdAt: DateTime.now(),
            ),
          );
        } catch (e) {
          debugPrint('Falha ao registrar logo na galeria: $e');
        }
      }
      final cloudValue = value.copyWith(
        imageData: const {},
        imageUrls: imageUrls,
        storeLogoData: const {},
        storeLogoUrls: storeLogoUrls,
      );
      final firestore = FirebaseFirestore.instance;
      final privateDocument = firestore
          .collection(_campaignCollection)
          .doc(ownerUid);
      await privateDocument.set({
        'ownerUid': ownerUid,
        'settings': cloudValue.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final publicSettings = _publicSettings(
        cloudValue,
        includeBuiltIns: ownerRole == 'admin',
      );
      final publicDocument = firestore
          .collection(_publishedCampaignCollection)
          .doc(ownerUid);
      if (publicSettings == null) {
        await publicDocument.delete();
      } else {
        await publicDocument.set({
          'ownerUid': ownerUid,
          'isGlobalAdmin': ownerRole == 'admin',
          'settings': publicSettings.toJson(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      settings.value = cloudValue;
      return;
    }

    await load();
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _storageKey,
      jsonEncode(value.toJson()),
    );
    if (!saved) {
      throw StateError('Não foi possível salvar as configurações dos cards.');
    }
    settings.value = value;
  }
}
