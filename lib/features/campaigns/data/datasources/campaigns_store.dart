import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../communication/data/repositories/communication_repository.dart';
import '../../../communication/domain/entities/app_notification.dart';
import '../../../product_search/data/datasources/cloudinary_image_uploader.dart';
import '../../domain/entities/campaign.dart';
import 'prebuilt_seasonal_campaigns.dart';

/// Gerenciador de estado reativo das temporadas e campanhas.
///
/// Utiliza a coleção normalizada `seasons/{seasonId}` como fonte principal e
/// mantém fallback/migração segura do documento legado `seasonalCampaigns/global`
/// sem perda de dados nem ruptura de compatibilidade.
class CampaignsStore {
  CampaignsStore._();

  static const String _prefsKey = 'etem_seasonal_campaigns_v1';
  static const String _seasonsCollection = 'seasons';
  static const String _legacyCollection = 'seasonalCampaigns';
  static const String _legacyDocumentId = 'global';

  static final ValueNotifier<List<Campaign>> campaignsNotifier =
      ValueNotifier<List<Campaign>>(_initialCampaigns());

  static bool _initialized = false;
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _seasonsWatch;
  static StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _legacyWatch;
  static bool _hasNormalizedSeasons = false;

  static List<Campaign> _initialCampaigns() {
    return List<Campaign>.from(PrebuiltSeasonalCampaigns.all);
  }

  static CollectionReference<Map<String, dynamic>> get _seasonsRef =>
      FirebaseFirestore.instance.collection(_seasonsCollection);

  static DocumentReference<Map<String, dynamic>> get _legacyDocument =>
      FirebaseFirestore.instance
          .collection(_legacyCollection)
          .doc(_legacyDocumentId);

  /// Inicializa cache local e streams do Firestore (`seasons` + fallback legado).
  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await _loadLocal();
    if (Firebase.apps.isEmpty) return;

    _seasonsWatch ??= _seasonsRef
        .orderBy('displayOrder')
        .snapshots()
        .listen(
          _onSeasonsSnapshot,
          onError: (Object error) =>
              debugPrint('Erro ao escutar coleção seasons: $error'),
        );

    _legacyWatch ??= _legacyDocument.snapshots().listen(
      _onLegacySnapshot,
      onError: (Object error) =>
          debugPrint('Erro ao escutar temporadas legadas: $error'),
    );
  }

  static List<Campaign> _normalizeLoadedCampaigns(List<Campaign> items) {
    return items.map((c) {
      if (c.id == 'campaign-consciencia-negra' &&
          c.description.contains('Produtos e ofertas selecionados')) {
        return c.copyWith(
          tag: PrebuiltSeasonalCampaigns.conscienciaNegra.tag,
          subtitle: PrebuiltSeasonalCampaigns.conscienciaNegra.subtitle,
          description: PrebuiltSeasonalCampaigns.conscienciaNegra.description,
          bannerImageUrl:
              PrebuiltSeasonalCampaigns.conscienciaNegra.bannerImageUrl,
          cardImageUrl: PrebuiltSeasonalCampaigns.conscienciaNegra.cardImageUrl,
        );
      }
      return c;
    }).toList();
  }

  static void _onSeasonsSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    if (snapshot.docs.isEmpty) {
      _hasNormalizedSeasons = false;
      return;
    }
    _hasNormalizedSeasons = true;
    final loaded = _normalizeLoadedCampaigns(
      snapshot.docs
          .map((doc) => Campaign.fromMap({'id': doc.id, ...doc.data()}))
          .where((c) => c.title.trim().isNotEmpty)
          .toList()
        ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder)),
    );
    if (loaded.isEmpty) return;
    campaignsNotifier.value = loaded;
    unawaited(_persistLocal());
  }

  static void _onLegacySnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    if (_hasNormalizedSeasons) return;
    final items = snapshot.data()?['items'];
    if (!snapshot.exists || items is! List || items.isEmpty) return;
    final loaded = _normalizeLoadedCampaigns(
      items.whereType<Map<String, dynamic>>().map(Campaign.fromMap).toList(),
    );
    if (loaded.isEmpty) return;
    loaded.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    campaignsNotifier.value = loaded;
    unawaited(_persistLocal());
  }

  static Future<void> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_prefsKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final decoded = jsonDecode(jsonStr) as List<dynamic>;
        final loaded = _normalizeLoadedCampaigns(
          decoded
              .map((item) => Campaign.fromMap(item as Map<String, dynamic>))
              .toList(),
        );
        if (loaded.isNotEmpty) {
          campaignsNotifier.value = loaded;
        }
      }
    } catch (e) {
      debugPrint('Erro ao carregar campanhas: $e');
    }
  }

  /// Coleções publicadas e dentro da janela oficial de exibição pública.
  static List<Campaign> get activeCampaigns {
    return campaignsNotifier.value
        .where((c) => c.isPubliclyVisible())
        .toList()
      ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
  }

  /// Coleções selecionadas pela administração para o carrossel principal da Home.
  static List<Campaign> get featuredHeroCampaigns {
    return activeCampaigns.where((c) => c.showInHeroCarousel).toList();
  }

  /// Coleções abertas para recebimento de inscrições de lojistas.
  static List<Campaign> get openForRegistrationCampaigns {
    return campaignsNotifier.value
        .where((c) => c.isOpenForRegistrations())
        .toList();
  }

  /// Migração idempotente executada apenas quando o admin inicializa ou salva.
  static Future<void> migrateLegacyIfNeeded() async {
    if (Firebase.apps.isEmpty) return;
    try {
      final existing = await _seasonsRef.limit(1).get();
      if (existing.docs.isNotEmpty) return;

      final legacy = await _legacyDocument.get();
      final rawItems = legacy.data()?['items'];
      final sourceList = rawItems is List && rawItems.isNotEmpty
          ? rawItems.whereType<Map<String, dynamic>>().map(Campaign.fromMap).toList()
          : campaignsNotifier.value;
      if (sourceList.isEmpty) return;

      final batch = FirebaseFirestore.instance.batch();
      for (final item in sourceList) {
        final normalized = item.lifecycleStatus == null
            ? item.copyWith(lifecycleStatus: item.effectiveLifecycleStatus())
            : item;
        batch.set(_seasonsRef.doc(normalized.id), {
          ..._withoutImageData(normalized).toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Migração segura de temporadas adiada: $e');
    }
  }

  static Future<void> addCampaign(Campaign campaign) async {
    final prepared = await _uploadImages(campaign);
    final withStatus = prepared.lifecycleStatus == null
        ? prepared.copyWith(lifecycleStatus: prepared.effectiveLifecycleStatus())
        : prepared;
    final current = List<Campaign>.from(campaignsNotifier.value);
    current.removeWhere((c) => c.id == withStatus.id);
    current.insert(0, withStatus);
    campaignsNotifier.value = current;
    await _persistLocal();
    await _persistSeasonRemote(withStatus, rethrowErrors: true);
    await _persistLegacyMirror();
  }

  static Future<void> updateCampaign(Campaign campaign) async {
    final prepared = await _uploadImages(campaign);
    final withStatus = prepared.lifecycleStatus == null
        ? prepared.copyWith(lifecycleStatus: prepared.effectiveLifecycleStatus())
        : prepared;
    final current = List<Campaign>.from(campaignsNotifier.value);
    final index = current.indexWhere((c) => c.id == withStatus.id);
    if (index != -1) {
      current[index] = withStatus;
    } else {
      current.add(withStatus);
    }
    campaignsNotifier.value = current;
    await _persistLocal();
    await _persistSeasonRemote(withStatus, rethrowErrors: true);
    await _persistLegacyMirror();
  }

  static Future<void> updateLifecycleStatus(
    String id,
    SeasonLifecycleStatus status, {
    bool notifyAdvertisers = true,
  }) async {
    final current = List<Campaign>.from(campaignsNotifier.value);
    final index = current.indexWhere((c) => c.id == id);
    if (index == -1) return;
    final isActive =
        status == SeasonLifecycleStatus.published ||
        status == SeasonLifecycleStatus.scheduled;
    final updated = current[index].copyWith(
      lifecycleStatus: status,
      isActive: isActive,
    );
    current[index] = updated;
    campaignsNotifier.value = current;
    await _persistLocal();
    await _persistSeasonRemote(updated);
    await _persistLegacyMirror();

    if (notifyAdvertisers && Firebase.apps.isNotEmpty) {
      final comm = CommunicationRepository();
      if (status == SeasonLifecycleStatus.registrationsOpen) {
        await comm.notifyAllAdvertisersSeasonEvent(
          seasonId: updated.id,
          type: AppNotificationType.registrationsOpen,
          title: 'Inscrições abertas: ${updated.title}',
          body:
              'Você já pode selecionar produtos do seu catálogo e enviar para avaliação nesta temporada.',
        );
      } else if (status == SeasonLifecycleStatus.published) {
        await comm.notifyAllAdvertisersSeasonEvent(
          seasonId: updated.id,
          type: AppNotificationType.campaignPublished,
          title: 'Campanha publicada: ${updated.title}',
          body:
              'A temporada ${updated.title} entrou oficialmente no ar com os produtos aprovados.',
        );
      }
    }
  }

  static Future<void> toggleActive(String id, bool isActive) async {
    await updateLifecycleStatus(
      id,
      isActive ? SeasonLifecycleStatus.published : SeasonLifecycleStatus.ended,
      notifyAdvertisers: isActive,
    );
  }

  /// Define se uma coleção aparece no carrossel principal da Home.
  static Future<void> setShowInHeroCarousel(String id, bool show) async {
    final current = List<Campaign>.from(campaignsNotifier.value);
    final index = current.indexWhere((c) => c.id == id);
    if (index == -1) return;
    final updated = current[index].copyWith(showInHeroCarousel: show);
    current[index] = updated;
    campaignsNotifier.value = current;
    await _persistLocal();
    await _persistSeasonRemote(updated);
    await _persistLegacyMirror();
  }

  /// Reordena a posição (`displayOrder`) de uma coleção na lista administrativa
  /// e no carrossel superior da Home.
  static Future<void> moveDisplayOrder(String id, int delta) async {
    final current = List<Campaign>.from(campaignsNotifier.value)
      ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    final index = current.indexWhere((c) => c.id == id);
    if (index == -1) return;
    final targetIndex = index + delta;
    if (targetIndex < 0 || targetIndex >= current.length) return;

    final moved = current.removeAt(index);
    current.insert(targetIndex, moved);

    final reindexed = <Campaign>[
      for (var i = 0; i < current.length; i++)
        current[i].copyWith(displayOrder: i),
    ];
    campaignsNotifier.value = reindexed;
    await _persistLocal();
    for (final item in reindexed) {
      await _persistSeasonRemote(item);
    }
    await _persistLegacyMirror();
  }

  static Future<void> deleteCampaign(String id) async {
    final current = List<Campaign>.from(campaignsNotifier.value)
      ..removeWhere((c) => c.id == id);
    campaignsNotifier.value = current;
    await _persistLocal();
    if (Firebase.apps.isNotEmpty) {
      try {
        await _seasonsRef.doc(id).delete();
      } catch (e) {
        debugPrint('Erro ao excluir temporada no Firestore: $e');
      }
    }
    await _persistLegacyMirror();
  }

  static Future<void> resetToDefaults() async {
    campaignsNotifier.value = _initialCampaigns();
    await _persistLocal();
    if (Firebase.apps.isNotEmpty) {
      for (final item in campaignsNotifier.value) {
        await _persistSeasonRemote(item);
      }
    }
    await _persistLegacyMirror();
  }

  static Future<Campaign> _uploadImages(Campaign campaign) async {
    var result = campaign;

    final bannerData = campaign.bannerImageData;
    if (bannerData != null && bannerData.isNotEmpty) {
      final upload = await CloudinaryImageUploader.upload(
        bytes: base64Decode(bannerData),
        folder: 'etem/seasons/banner',
        tags: ['season-banner', 'campaign_${campaign.id}'],
      );
      result = result.copyWith(bannerImageUrl: upload.secureUrl);
    }

    final cardData = campaign.cardImageData;
    if (cardData != null && cardData.isNotEmpty) {
      final upload = await CloudinaryImageUploader.upload(
        bytes: base64Decode(cardData),
        folder: 'etem/seasons/card',
        tags: ['season-card', 'campaign_${campaign.id}'],
      );
      result = result.copyWith(cardImageUrl: upload.secureUrl);
    }

    return _withoutImageData(result);
  }

  static Campaign _withoutImageData(Campaign campaign) {
    final map = campaign.toMap();
    map['bannerImageData'] = null;
    map['cardImageData'] = null;
    return Campaign.fromMap(map);
  }

  static Future<void> _persistLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        campaignsNotifier.value.map((c) => _withoutImageData(c).toMap()).toList(),
      );
      await prefs.setString(_prefsKey, encoded);
    } catch (e) {
      debugPrint('Erro ao persistir campanhas localmente: $e');
    }
  }

  static Future<void> _persistSeasonRemote(
    Campaign campaign, {
    bool rethrowErrors = false,
  }) async {
    if (Firebase.apps.isEmpty) return;
    try {
      await _seasonsRef.doc(campaign.id).set({
        ..._withoutImageData(campaign).toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Erro ao salvar temporada em seasons: $e');
      if (rethrowErrors) rethrow;
    }
  }

  /// Mantém espelho seguro no documento legado apenas com dados limpos.
  static Future<void> _persistLegacyMirror() async {
    if (Firebase.apps.isEmpty) return;
    try {
      await _legacyDocument.set({
        'items': campaignsNotifier.value
            .map((c) => _withoutImageData(c).toMap())
            .toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Erro ao sincronizar espelho legado: $e');
    }
  }
}
