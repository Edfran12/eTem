import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/campaign.dart';
import 'prebuilt_seasonal_campaigns.dart';

/// Gerenciador de estado reativo e persistência local para temporadas e campanhas.
class CampaignsStore {
  CampaignsStore._();

  static const String _prefsKey = 'etem_seasonal_campaigns_v1';

  static final ValueNotifier<List<Campaign>> campaignsNotifier =
      ValueNotifier<List<Campaign>>(_initialCampaigns());

  static bool _initialized = false;

  static List<Campaign> _initialCampaigns() {
    // Inclui a campanha Consciência Negra como destaque principal da home,
    // além das temporadas sazonais (Verão, Inverno, Natal).
    return List<Campaign>.from(PrebuiltSeasonalCampaigns.all);
  }

  /// Inicializa o repositório carregando do SharedPreferences.
  static Future<void> init() async {
    if (_initialized) return;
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
    } finally {
      _initialized = true;
    }
  }

  /// Retorna apenas as temporadas ativas no momento para a vitrine pública.
  static List<Campaign> get activeCampaigns {
    return campaignsNotifier.value.where((c) => c.isActive).toList();
  }

  /// Cria ou adiciona uma nova temporada.
  static Future<void> addCampaign(Campaign campaign) async {
    final current = List<Campaign>.from(campaignsNotifier.value);
    // Remove se já existir com mesmo ID
    current.removeWhere((c) => c.id == campaign.id);
    current.insert(0, campaign);
    campaignsNotifier.value = current;
    await _persist();
  }

  /// Atualiza uma temporada existente.
  static Future<void> updateCampaign(Campaign campaign) async {
    final current = List<Campaign>.from(campaignsNotifier.value);
    final index = current.indexWhere((c) => c.id == campaign.id);
    if (index != -1) {
      current[index] = campaign;
    } else {
      current.add(campaign);
    }
    campaignsNotifier.value = current;
    await _persist();
  }

  /// Ativa ou desativa uma temporada com 1 toque.
  static Future<void> toggleActive(String id, bool isActive) async {
    final current = List<Campaign>.from(campaignsNotifier.value);
    final index = current.indexWhere((c) => c.id == id);
    if (index != -1) {
      current[index] = current[index].copyWith(isActive: isActive);
      campaignsNotifier.value = current;
      await _persist();
    }
  }

  /// Exclui uma temporada.
  static Future<void> deleteCampaign(String id) async {
    final current = List<Campaign>.from(campaignsNotifier.value);
    current.removeWhere((c) => c.id == id);
    campaignsNotifier.value = current;
    await _persist();
  }

  /// Restaura as campanhas padrão originais (Consciência Negra, Verão, Inverno, Natal).
  static Future<void> resetToDefaults() async {
    campaignsNotifier.value = _initialCampaigns();
    await _persist();
  }

  static Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        campaignsNotifier.value.map((c) => c.toMap()).toList(),
      );
      await prefs.setString(_prefsKey, encoded);
    } catch (e) {
      debugPrint('Erro ao persistir campanhas: $e');
    }
  }
}

