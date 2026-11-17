import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../product_search/data/datasources/cloudinary_image_uploader.dart';
import '../../domain/entities/campaign.dart';
import 'prebuilt_seasonal_campaigns.dart';

/// Gerenciador de estado reativo das temporadas e campanhas.
///
/// As imagens escolhidas no editor são enviadas para o Cloudinary e apenas as
/// URLs resultantes são persistidas no Firestore (coleção `seasonalCampaigns`).
/// O SharedPreferences é usado somente como cache local de exibição, sem
/// armazenar os bytes das imagens em base64.
class CampaignsStore {
  CampaignsStore._();

  static const String _prefsKey = 'etem_seasonal_campaigns_v1';
  static const String _collection = 'seasonalCampaigns';
  static const String _documentId = 'global';

  static final ValueNotifier<List<Campaign>> campaignsNotifier =
      ValueNotifier<List<Campaign>>(_initialCampaigns());

  static bool _initialized = false;
  static StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _watch;

  static List<Campaign> _initialCampaigns() {
    // Inclui a campanha Consciência Negra como destaque principal da home,
    // além das temporadas sazonais (Verão, Inverno, Natal).
    return List<Campaign>.from(PrebuiltSeasonalCampaigns.all);
  }

  static DocumentReference<Map<String, dynamic>> get _document =>
      FirebaseFirestore.instance.collection(_collection).doc(_documentId);

  /// Inicializa o repositório: carrega o cache local exibindo imediatamente e
  /// passa a escutar as temporadas publicadas no Firestore.
  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await _loadLocal();
    _watch ??= _document.snapshots().listen(
      _onRemoteSnapshot,
      onError: (Object error) =>
          debugPrint('Erro ao escutar temporadas no Firestore: $error'),
    );
  }

  static void _onRemoteSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final items = snapshot.data()?['items'];
    if (!snapshot.exists || items is! List || items.isEmpty) return;
    final loaded = items
        .whereType<Map<String, dynamic>>()
        .map(Campaign.fromMap)
        .toList();
    if (loaded.isEmpty) return;
    loaded.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    campaignsNotifier.value = loaded;
    unawaited(_persistLocal());
  }

  /// Carrega o cache local (apenas URLs, sem base64) para exibição imediata.
  static Future<void> _loadLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_prefsKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final decoded = jsonDecode(jsonStr) as List<dynamic>;
        final loaded = decoded
            .map((item) => Campaign.fromMap(item as Map<String, dynamic>))
            .toList();
        if (loaded.isNotEmpty) {
          campaignsNotifier.value = loaded;
        }
      }
    } catch (e) {
      debugPrint('Erro ao carregar campanhas: $e');
    }
  }

  /// Retorna apenas as temporadas ativas no momento para a vitrine pública.
  static List<Campaign> get activeCampaigns {
    return campaignsNotifier.value.where((c) => c.isActive).toList();
  }

  /// Cria ou adiciona uma nova temporada (imagem enviada ao Cloudinary).
  static Future<void> addCampaign(Campaign campaign) async {
    final prepared = await _uploadImages(campaign);
    final current = List<Campaign>.from(campaignsNotifier.value);
    // Remove se já existir com mesmo ID
    current.removeWhere((c) => c.id == prepared.id);
    current.insert(0, prepared);
    campaignsNotifier.value = current;
    await _persistLocal();
    await _persistRemote(rethrowErrors: true);
  }

  /// Atualiza uma temporada existente (imagem enviada ao Cloudinary).
  static Future<void> updateCampaign(Campaign campaign) async {
    final prepared = await _uploadImages(campaign);
    final current = List<Campaign>.from(campaignsNotifier.value);
    final index = current.indexWhere((c) => c.id == prepared.id);
    if (index != -1) {
      current[index] = prepared;
    } else {
      current.add(prepared);
    }
    campaignsNotifier.value = current;
    await _persistLocal();
    await _persistRemote(rethrowErrors: true);
  }

  /// Ativa ou desativa uma temporada com 1 toque.
  static Future<void> toggleActive(String id, bool isActive) async {
    final current = List<Campaign>.from(campaignsNotifier.value);
    final index = current.indexWhere((c) => c.id == id);
    if (index == -1) return;
    current[index] = current[index].copyWith(isActive: isActive);
    campaignsNotifier.value = current;
    await _persistLocal();
    await _persistRemote();
  }

  /// Exclui uma temporada.
  static Future<void> deleteCampaign(String id) async {
    final current = List<Campaign>.from(campaignsNotifier.value)
      ..removeWhere((c) => c.id == id);
    campaignsNotifier.value = current;
    await _persistLocal();
    await _persistRemote();
  }

  /// Restaura as campanhas padrão originais (Consciência Negra, Verão, Inverno, Natal).
  static Future<void> resetToDefaults() async {
    campaignsNotifier.value = _initialCampaigns();
    await _persistLocal();
    await _persistRemote();
  }

  /// Envia as imagens (base64) para o Cloudinary e devolve a campanha com as
  /// URLs de rede preenchidas e sem os dados locais em base64.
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

  /// Remove os bytes base64 do modelo (mantém apenas as URLs de rede).
  static Campaign _withoutImageData(Campaign campaign) {
    final map = campaign.toMap();
    map['bannerImageData'] = null;
    map['cardImageData'] = null;
    return Campaign.fromMap(map);
  }

  /// Persiste o cache local apenas com as URLs (sem base64).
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

  /// Publica a lista completa de temporadas no Firestore.
  static Future<void> _persistRemote({bool rethrowErrors = false}) async {
    try {
      await _document.set({
        'items': campaignsNotifier.value
            .map((c) => _withoutImageData(c).toMap())
            .toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Erro ao publicar temporadas no Firestore: $e');
      if (rethrowErrors) rethrow;
    }
  }
}
