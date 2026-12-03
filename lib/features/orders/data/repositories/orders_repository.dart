import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../domain/entities/order.dart';

class CheckoutOrderRequest {
  const CheckoutOrderRequest({
    required this.idempotencyKey,
    required this.storeOwnerUid,
    required this.storeName,
    required this.items,
    required this.fulfillmentType,
    required this.paymentMethod,
    required this.payerName,
    required this.payerEmail,
    required this.payerCpf,
    this.deliveryAddress,
  });

  final String idempotencyKey;
  final String storeOwnerUid;
  final String storeName;
  final List<({String productId, int quantity})> items;
  final OrderFulfillmentType fulfillmentType;
  final OrderPaymentMethod paymentMethod;
  final String payerName;
  final String payerEmail;
  final String payerCpf;
  final OrderDeliveryAddress? deliveryAddress;

  Map<String, dynamic> toMap() => {
    'idempotencyKey': idempotencyKey,
    'storeOwnerUid': storeOwnerUid,
    'storeName': storeName,
    'items': items
        .map((item) => {'productId': item.productId, 'quantity': item.quantity})
        .toList(),
    'fulfillmentType': fulfillmentType.value,
    'paymentMethod': paymentMethod.value,
    'payer': {
      'name': payerName.trim(),
      'email': payerEmail.trim(),
      'cpf': payerCpf.replaceAll(RegExp(r'\D'), ''),
    },
    if (deliveryAddress != null) 'deliveryAddress': deliveryAddress!.toMap(),
  };
}

class CheckoutException implements Exception {
  const CheckoutException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class OrdersDataSource {
  Future<MarketplaceOrder> createCheckoutOrder(CheckoutOrderRequest request);

  Stream<List<MarketplaceOrder>> watchCustomerOrders(String customerUid);

  Stream<MarketplaceOrder?> watchOrder(String orderId);

  Stream<List<MarketplaceOrder>> watchStoreOrders(String storeOwnerUid);

  Future<void> updateOperationalStatus({
    required String orderId,
    required OrderOperationalStatus nextStatus,
    String note = '',
  });

  Future<MarketplaceOrder?> syncOrderPaymentStatus(String orderId);
}

/// Repositório oficial de pedidos e checkout do eTem.
///
/// Toda criação de pedido, cálculo financeiro e geração de cobrança Pix/Boleto
/// acontece no backend (Cloud Functions + Mercado Pago), nunca no cliente.
class FirebaseOrdersRepository implements OrdersDataSource {
  FirebaseOrdersRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    http.Client? httpClient,
    String? apiBaseUrl,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _httpClient = httpClient ?? http.Client(),
       _apiBaseUrl = apiBaseUrl ?? _resolveDefaultApiBaseUrl();

  static const String _envApiBaseUrl = String.fromEnvironment(
    'ETEM_CHECKOUT_API_BASE_URL',
    defaultValue: '',
  );

  static String _resolveDefaultApiBaseUrl() {
    if (_envApiBaseUrl.trim().isNotEmpty) return _envApiBaseUrl.trim();
    if (kIsWeb) {
      final host = Uri.base.host.toLowerCase();
      if (host == 'localhost' || host == '127.0.0.1') {
        return 'http://localhost:8787';
      }
      // Em produção Web (ex.: Vercel), usa a Serverless Function no mesmo domínio.
      return '${Uri.base.origin}/api';
    }
    if (kDebugMode) {
      if (defaultTargetPlatform == TargetPlatform.android) {
        return 'http://10.0.2.2:8787';
      }
      return 'http://localhost:8787';
    }
    return 'https://us-central1-etem-f60dc.cloudfunctions.net';
  }

  static final StreamController<void> _localRefreshController =
      StreamController<void>.broadcast();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final http.Client _httpClient;
  final String _apiBaseUrl;

  CollectionReference<Map<String, dynamic>> get _ordersRef =>
      _firestore.collection('orders');

  @override
  Future<MarketplaceOrder> createCheckoutOrder(
    CheckoutOrderRequest request,
  ) async {
    if (Firebase.apps.isEmpty) {
      throw const CheckoutException(
        'Serviço de pagamento indisponível no modo offline.',
      );
    }
    final user = _auth.currentUser;
    if (user == null) {
      throw const CheckoutException(
        'Faça login para finalizar sua compra com segurança.',
      );
    }
    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw const CheckoutException(
        'Não foi possível validar sua sessão. Faça login novamente.',
      );
    }

    final base = _apiBaseUrl.endsWith('/')
        ? _apiBaseUrl.substring(0, _apiBaseUrl.length - 1)
        : _apiBaseUrl;
    final uri = Uri.parse('$base/createOrderCheckout');

    http.Response response;
    try {
      response = await _httpClient
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
              'X-Idempotency-Key': request.idempotencyKey,
            },
            body: jsonEncode(request.toMap()),
          )
          .timeout(const Duration(seconds: 25));
    } catch (_) {
      throw const CheckoutException(
        'Não foi possível conectar ao servidor de pagamentos. '
        'Verifique sua conexão e tente novamente.',
      );
    }

    Map<String, dynamic> payload = const {};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        payload = decoded;
      }
    } catch (_) {}

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final serverMsg = (payload['error'] as String? ?? '').trim();
      throw CheckoutException(
        serverMsg.isNotEmpty
            ? serverMsg
            : 'Não foi possível gerar a cobrança (${response.statusCode}). '
                  'Tente novamente em instantes.',
      );
    }

    final rawOrder = payload['order'];
    final orderId = payload['orderId'] as String? ?? '';
    if (rawOrder is! Map<String, dynamic> || orderId.isEmpty) {
      throw const CheckoutException(
        'Resposta inválida do servidor de pagamentos.',
      );
    }
    final created = MarketplaceOrder.fromMap(orderId, rawOrder);
    _localRefreshController.add(null);
    return created;
  }

  Future<List<MarketplaceOrder>> _fetchServerOrders() async {
    if (Firebase.apps.isEmpty) return const [];
    final user = _auth.currentUser;
    if (user == null) return const [];
    try {
      final token = await user.getIdToken();
      if (token == null || token.isEmpty) return const [];
      final base = _apiBaseUrl.endsWith('/')
          ? _apiBaseUrl.substring(0, _apiBaseUrl.length - 1)
          : _apiBaseUrl;
      final resp = await _httpClient
          .get(
            Uri.parse('$base/orders'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode < 200 || resp.statusCode >= 300) return const [];
      final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
      final rawList = decoded is Map ? decoded['orders'] : null;
      if (rawList is! List) return const [];
      return rawList
          .whereType<Map>()
          .map((item) {
            final map = Map<String, dynamic>.from(item);
            final id = map['id'] as String? ?? '';
            return MarketplaceOrder.fromMap(id, map);
          })
          .where((o) => o.id.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<MarketplaceOrder?> _fetchServerOrder(String orderId) async {
    if (Firebase.apps.isEmpty) return null;
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      final token = await user.getIdToken();
      if (token == null || token.isEmpty) return null;
      final base = _apiBaseUrl.endsWith('/')
          ? _apiBaseUrl.substring(0, _apiBaseUrl.length - 1)
          : _apiBaseUrl;
      final resp = await _httpClient
          .get(
            Uri.parse('$base/orders/${Uri.encodeComponent(orderId)}'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode < 200 || resp.statusCode >= 300) return null;
      final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
      if (decoded is Map<String, dynamic> &&
          decoded['order'] is Map<String, dynamic>) {
        return MarketplaceOrder.fromMap(
          orderId,
          decoded['order'] as Map<String, dynamic>,
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<List<MarketplaceOrder>> watchCustomerOrders(String customerUid) {
    final trimmed = customerUid.trim();
    if (trimmed.isEmpty) return Stream.value(const <MarketplaceOrder>[]);
    if (_apiBaseUrl.contains('localhost') || _apiBaseUrl.contains('10.0.2.2')) {
      return (() async* {
        yield await _fetchServerOrders();
        await for (final _ in _localRefreshController.stream) {
          yield await _fetchServerOrders();
        }
      })();
    }
    return _ordersRef
        .where('customerUid', isEqualTo: trimmed)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => MarketplaceOrder.fromMap(doc.id, doc.data()))
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  @override
  Stream<MarketplaceOrder?> watchOrder(String orderId) {
    final trimmed = orderId.trim();
    if (trimmed.isEmpty) return Stream.value(null);
    if (_apiBaseUrl.contains('localhost') || _apiBaseUrl.contains('10.0.2.2')) {
      return (() async* {
        yield await _fetchServerOrder(trimmed);
        await for (final _ in _localRefreshController.stream) {
          yield await _fetchServerOrder(trimmed);
        }
      })();
    }
    return _ordersRef.doc(trimmed).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return MarketplaceOrder.fromMap(doc.id, data);
    });
  }

  @override
  Stream<List<MarketplaceOrder>> watchStoreOrders(String storeOwnerUid) {
    final trimmed = storeOwnerUid.trim();
    if (trimmed.isEmpty) return Stream.value(const <MarketplaceOrder>[]);
    return _ordersRef
        .where('storeOwnerUid', isEqualTo: trimmed)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => MarketplaceOrder.fromMap(doc.id, doc.data()))
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  @override
  Future<void> updateOperationalStatus({
    required String orderId,
    required OrderOperationalStatus nextStatus,
    String note = '',
  }) async {
    final docRef = _ordersRef.doc(orderId);
    final snap = await docRef.get();
    final currentData = snap.data();
    if (!snap.exists || currentData == null) {
      throw const CheckoutException('Pedido não encontrado.');
    }
    final previous = currentData['operationalStatus'] as String? ?? 'received';
    final entry = OrderStatusHistoryEntry(
      kind: 'operational',
      fromStatus: previous,
      toStatus: nextStatus.value,
      source: 'merchant',
      note: note.trim(),
      at: DateTime.now(),
    );
    await docRef.update({
      'operationalStatus': nextStatus.value,
      'statusHistory': FieldValue.arrayUnion([entry.toMap()]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<MarketplaceOrder?> syncOrderPaymentStatus(String orderId) async {
    if (Firebase.apps.isEmpty) return null;
    final user = _auth.currentUser;
    if (user == null) return null;
    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) return null;

    final base = _apiBaseUrl.endsWith('/')
        ? _apiBaseUrl.substring(0, _apiBaseUrl.length - 1)
        : _apiBaseUrl;
    final uri = Uri.parse('$base/syncOrderPaymentStatus');
    final response = await _httpClient
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
          },
          body: jsonEncode({'orderId': orderId}),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      return null;
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is Map<String, dynamic> &&
        decoded['order'] is Map<String, dynamic>) {
      final updated = MarketplaceOrder.fromMap(
        orderId,
        decoded['order'] as Map<String, dynamic>,
      );
      _localRefreshController.add(null);
      return updated;
    }
    return null;
  }
}
