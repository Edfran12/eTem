import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

/// Configuração de conexão de pagamento de uma loja (por padrão Asaas Sandbox).
///
/// Armazenada na coleção privada `storePaymentConfigs/{ownerUid}` — nunca
/// exposta em `storeProfiles` ou para consumidores.
class StorePaymentConfig {
  const StorePaymentConfig({
    this.provider = 'asaas',
    this.environment = 'sandbox',
    this.apiKey = '',
    this.useDefaultSandbox = true,
  });

  final String provider;
  final String environment;
  final String apiKey;
  final bool useDefaultSandbox;

  bool get hasCustomKey => apiKey.trim().isNotEmpty && !useDefaultSandbox;

  String get maskedApiKey {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.length <= 12) return '••••••••';
    return '${trimmed.substring(0, 10)}••••••${trimmed.substring(trimmed.length - 4)}';
  }

  Map<String, dynamic> toMap() => {
    'provider': provider,
    'environment': environment,
    'apiKey': useDefaultSandbox ? '' : apiKey.trim(),
    'useDefaultSandbox': useDefaultSandbox,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  factory StorePaymentConfig.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const StorePaymentConfig();
    final key = (map['apiKey'] as String? ?? '').trim();
    final env = (map['environment'] as String? ?? 'sandbox').trim();
    final useDefault = map['useDefaultSandbox'] as bool? ?? key.isEmpty;
    return StorePaymentConfig(
      provider: (map['provider'] as String? ?? 'asaas').trim(),
      environment: env == 'production' ? 'production' : 'sandbox',
      apiKey: key,
      useDefaultSandbox: useDefault,
    );
  }
}

abstract interface class StorePaymentConfigDataSource {
  Future<StorePaymentConfig> getConfig(String storeOwnerUid);

  Future<void> saveConfig({
    required String storeOwnerUid,
    required StorePaymentConfig config,
  });

  Future<int> applyDefaultAsaasSandboxToAllStores();
}

class StorePaymentConfigRepository implements StorePaymentConfigDataSource {
  StorePaymentConfigRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _configsRef =>
      _firestore.collection('storePaymentConfigs');

  @override
  Future<StorePaymentConfig> getConfig(String storeOwnerUid) async {
    if (Firebase.apps.isEmpty || storeOwnerUid.trim().isEmpty) {
      return const StorePaymentConfig();
    }
    final doc = await _configsRef.doc(storeOwnerUid.trim()).get();
    return StorePaymentConfig.fromMap(doc.data());
  }

  @override
  Future<void> saveConfig({
    required String storeOwnerUid,
    required StorePaymentConfig config,
  }) async {
    if (Firebase.apps.isEmpty || storeOwnerUid.trim().isEmpty) return;
    await _configsRef
        .doc(storeOwnerUid.trim())
        .set(config.toMap(), SetOptions(merge: true));
  }

  /// Garante que todas as lojas cadastradas em `storeProfiles` tenham
  /// configuração padrão Asaas Sandbox registrada (sem sobrescrever lojas que
  /// já conectaram sua própria chave API).
  @override
  Future<int> applyDefaultAsaasSandboxToAllStores() async {
    if (Firebase.apps.isEmpty) return 0;
    final stores = await _firestore.collection('storeProfiles').get();
    var updated = 0;
    for (final doc in stores.docs) {
      final cfgDoc = await _configsRef.doc(doc.id).get();
      final existing = StorePaymentConfig.fromMap(cfgDoc.data());
      if (!cfgDoc.exists || !existing.hasCustomKey) {
        await _configsRef.doc(doc.id).set(
          const StorePaymentConfig(
            provider: 'asaas',
            environment: 'sandbox',
            useDefaultSandbox: true,
          ).toMap(),
          SetOptions(merge: true),
        );
        updated++;
      }
    }
    return updated;
  }
}
