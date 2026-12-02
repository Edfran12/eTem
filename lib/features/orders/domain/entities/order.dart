import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../cart/data/cart_manager.dart';

enum OrderFulfillmentType {
  pickup('pickup', 'Retirar na loja'),
  delivery('delivery', 'Receber por entrega');

  const OrderFulfillmentType(this.value, this.label);

  final String value;
  final String label;

  static OrderFulfillmentType fromValue(String? raw) {
    return raw == 'delivery'
        ? OrderFulfillmentType.delivery
        : OrderFulfillmentType.pickup;
  }
}

/// Formas de pagamento disponíveis nesta primeira versão (exclusivamente Pix e Boleto).
enum OrderPaymentMethod {
  pix('pix', 'Pix'),
  boleto('boleto', 'Boleto bancário');

  const OrderPaymentMethod(this.value, this.label);

  final String value;
  final String label;

  static OrderPaymentMethod fromValue(String? raw) {
    return raw == 'boleto'
        ? OrderPaymentMethod.boleto
        : OrderPaymentMethod.pix;
  }
}

/// Situação financeira do pagamento — alterada exclusivamente pelo backend/webhook.
enum PaymentStatus {
  awaitingPayment('awaiting_payment', 'Aguardando pagamento'),
  confirmed('confirmed', 'Pagamento confirmado'),
  expired('expired', 'Pagamento vencido'),
  canceled('canceled', 'Pagamento cancelado');

  const PaymentStatus(this.value, this.label);

  final String value;
  final String label;

  static PaymentStatus fromValue(String? raw) {
    for (final item in PaymentStatus.values) {
      if (item.value == raw) return item;
    }
    return PaymentStatus.awaitingPayment;
  }
}

/// Situação operacional do pedido na loja — independente do status financeiro.
enum OrderOperationalStatus {
  received('received', 'Pedido recebido'),
  preparing('preparing', 'Em preparação'),
  readyForPickup('ready_for_pickup', 'Disponível para retirada'),
  outForDelivery('out_for_delivery', 'Em entrega'),
  completed('completed', 'Concluído'),
  canceled('canceled', 'Cancelado');

  const OrderOperationalStatus(this.value, this.label);

  final String value;
  final String label;

  static OrderOperationalStatus fromValue(String? raw) {
    for (final item in OrderOperationalStatus.values) {
      if (item.value == raw) return item;
    }
    return OrderOperationalStatus.received;
  }
}

class OrderStatusHistoryEntry {
  const OrderStatusHistoryEntry({
    required this.kind,
    required this.toStatus,
    required this.source,
    required this.at,
    this.fromStatus = '',
    this.note = '',
  });

  /// `'payment'` ou `'operational'`
  final String kind;
  final String fromStatus;
  final String toStatus;

  /// `'checkout'`, `'webhook'`, `'merchant'` ou `'system'`
  final String source;
  final String note;
  final DateTime at;

  Map<String, dynamic> toMap() => {
    'kind': kind,
    'fromStatus': fromStatus,
    'toStatus': toStatus,
    'source': source,
    'note': note,
    'at': at.toIso8601String(),
  };

  factory OrderStatusHistoryEntry.fromMap(Map<String, dynamic> map) {
    return OrderStatusHistoryEntry(
      kind: map['kind'] as String? ?? 'payment',
      fromStatus: map['fromStatus'] as String? ?? '',
      toStatus: map['toStatus'] as String? ?? '',
      source: map['source'] as String? ?? 'system',
      note: map['note'] as String? ?? '',
      at: _parseOrderDate(map['at']) ?? DateTime.now(),
    );
  }
}

class OrderItem {
  const OrderItem({
    required this.productId,
    required this.name,
    required this.unitPriceCents,
    required this.quantity,
    this.imageUrl = '',
  });

  final String productId;
  final String name;
  final String imageUrl;
  final int unitPriceCents;
  final int quantity;

  int get subtotalCents => unitPriceCents * quantity;

  String get formattedUnitPrice =>
      CartManager.formatPriceReais(unitPriceCents / 100.0);

  String get formattedSubtotal =>
      CartManager.formatPriceReais(subtotalCents / 100.0);

  Map<String, dynamic> toMap() => {
    'productId': productId,
    'name': name,
    'imageUrl': imageUrl,
    'unitPriceCents': unitPriceCents,
    'quantity': quantity,
    'subtotalCents': subtotalCents,
  };

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: map['productId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
      unitPriceCents: (map['unitPriceCents'] as num?)?.toInt() ?? 0,
      quantity: ((map['quantity'] as num?)?.toInt() ?? 1).clamp(1, 99),
    );
  }
}

class OrderDeliveryAddress {
  const OrderDeliveryAddress({
    required this.street,
    required this.number,
    required this.neighborhood,
    required this.city,
    required this.state,
    required this.postalCode,
    this.complement = '',
    this.reference = '',
  });

  final String street;
  final String number;
  final String complement;
  final String neighborhood;
  final String city;
  final String state;
  final String postalCode;
  final String reference;

  String get formattedSingleLine {
    final parts = [
      if (street.trim().isNotEmpty)
        number.trim().isNotEmpty
            ? '${street.trim()}, ${number.trim()}'
            : street.trim(),
      if (complement.trim().isNotEmpty) complement.trim(),
      if (neighborhood.trim().isNotEmpty) neighborhood.trim(),
      if (city.trim().isNotEmpty)
        state.trim().isNotEmpty
            ? '${city.trim()} - ${state.trim()}'
            : city.trim(),
      if (postalCode.trim().isNotEmpty) 'CEP ${postalCode.trim()}',
    ];
    return parts.join(', ');
  }

  Map<String, dynamic> toMap() => {
    'street': street,
    'number': number,
    'complement': complement,
    'neighborhood': neighborhood,
    'city': city,
    'state': state,
    'postalCode': postalCode,
    'reference': reference,
  };

  factory OrderDeliveryAddress.fromMap(Map<String, dynamic> map) {
    return OrderDeliveryAddress(
      street: map['street'] as String? ?? '',
      number: map['number'] as String? ?? '',
      complement: map['complement'] as String? ?? '',
      neighborhood: map['neighborhood'] as String? ?? '',
      city: map['city'] as String? ?? '',
      state: map['state'] as String? ?? '',
      postalCode: map['postalCode'] as String? ?? '',
      reference: map['reference'] as String? ?? '',
    );
  }
}

class OrderPaymentCharge {
  const OrderPaymentCharge({
    required this.provider,
    required this.chargeId,
    required this.amountCents,
    this.qrCodePayload = '',
    this.qrCodeBase64 = '',
    this.boletoDigitableLine = '',
    this.boletoPdfUrl = '',
    this.expiresAt,
  });

  final String provider;
  final String chargeId;
  final int amountCents;
  final String qrCodePayload;
  final String qrCodeBase64;
  final String boletoDigitableLine;
  final String boletoPdfUrl;
  final DateTime? expiresAt;

  String get formattedAmount =>
      CartManager.formatPriceReais(amountCents / 100.0);

  Map<String, dynamic> toMap() => {
    'provider': provider,
    'chargeId': chargeId,
    'amountCents': amountCents,
    'qrCodePayload': qrCodePayload,
    'qrCodeBase64': qrCodeBase64,
    'boletoDigitableLine': boletoDigitableLine,
    'boletoPdfUrl': boletoPdfUrl,
    if (expiresAt != null) 'expiresAt': expiresAt!.toIso8601String(),
  };

  factory OrderPaymentCharge.fromMap(Map<String, dynamic> map) {
    return OrderPaymentCharge(
      provider: map['provider'] as String? ?? 'mercadopago',
      chargeId: map['chargeId']?.toString() ?? '',
      amountCents: (map['amountCents'] as num?)?.toInt() ?? 0,
      qrCodePayload: map['qrCodePayload'] as String? ?? '',
      qrCodeBase64: map['qrCodeBase64'] as String? ?? '',
      boletoDigitableLine: map['boletoDigitableLine'] as String? ?? '',
      boletoPdfUrl: map['boletoPdfUrl'] as String? ?? '',
      expiresAt: _parseOrderDate(map['expiresAt']),
    );
  }
}

/// Pedido operacional de um único estabelecimento no marketplace eTem.
class MarketplaceOrder {
  const MarketplaceOrder({
    required this.id,
    required this.orderNumber,
    required this.customerUid,
    required this.customerName,
    required this.customerEmail,
    required this.storeOwnerUid,
    required this.storeName,
    required this.items,
    required this.subtotalCents,
    required this.deliveryFeeCents,
    required this.totalCents,
    required this.fulfillmentType,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.operationalStatus,
    required this.createdAt,
    this.storeAddress = '',
    this.storePhone = '',
    this.storeLogoUrl = '',
    this.pickupInstructions = '',
    this.deliveryAddress,
    this.charge,
    this.statusHistory = const [],
    this.updatedAt,
  });

  final String id;
  final String orderNumber;
  final String customerUid;
  final String customerName;
  final String customerEmail;
  final String storeOwnerUid;
  final String storeName;
  final String storeAddress;
  final String storePhone;
  final String storeLogoUrl;
  final List<OrderItem> items;
  final int subtotalCents;
  final int deliveryFeeCents;
  final int totalCents;
  final OrderFulfillmentType fulfillmentType;
  final String pickupInstructions;
  final OrderDeliveryAddress? deliveryAddress;
  final OrderPaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final OrderOperationalStatus operationalStatus;
  final OrderPaymentCharge? charge;
  final List<OrderStatusHistoryEntry> statusHistory;
  final DateTime createdAt;
  final DateTime? updatedAt;

  String get formattedSubtotal =>
      CartManager.formatPriceReais(subtotalCents / 100.0);

  String get formattedDeliveryFee => deliveryFeeCents <= 0
      ? 'Grátis'
      : CartManager.formatPriceReais(deliveryFeeCents / 100.0);

  String get formattedTotal =>
      CartManager.formatPriceReais(totalCents / 100.0);

  int get totalItemsCount => items.fold(0, (acc, item) => acc + item.quantity);

  factory MarketplaceOrder.fromMap(String id, Map<String, dynamic> data) {
    final rawItems = data['items'] as List? ?? const [];
    final rawHistory = data['statusHistory'] as List? ?? const [];
    final rawAddress = data['deliveryAddress'];
    final rawCharge = data['charge'];
    return MarketplaceOrder(
      id: id,
      orderNumber: data['orderNumber'] as String? ??
          '#${id.length >= 6 ? id.substring(0, 6).toUpperCase() : id.toUpperCase()}',
      customerUid: data['customerUid'] as String? ?? '',
      customerName: data['customerName'] as String? ?? '',
      customerEmail: data['customerEmail'] as String? ?? '',
      storeOwnerUid: data['storeOwnerUid'] as String? ?? '',
      storeName: data['storeName'] as String? ?? 'Loja local',
      storeAddress: data['storeAddress'] as String? ?? '',
      storePhone: data['storePhone'] as String? ?? '',
      storeLogoUrl: data['storeLogoUrl'] as String? ?? '',
      items: rawItems
          .whereType<Map>()
          .map((item) => OrderItem.fromMap(Map<String, dynamic>.from(item)))
          .toList(),
      subtotalCents: (data['subtotalCents'] as num?)?.toInt() ?? 0,
      deliveryFeeCents: (data['deliveryFeeCents'] as num?)?.toInt() ?? 0,
      totalCents: (data['totalCents'] as num?)?.toInt() ?? 0,
      fulfillmentType: OrderFulfillmentType.fromValue(
        data['fulfillmentType'] as String?,
      ),
      pickupInstructions: data['pickupInstructions'] as String? ?? '',
      deliveryAddress: rawAddress is Map
          ? OrderDeliveryAddress.fromMap(Map<String, dynamic>.from(rawAddress))
          : null,
      paymentMethod: OrderPaymentMethod.fromValue(
        data['paymentMethod'] as String?,
      ),
      paymentStatus: PaymentStatus.fromValue(data['paymentStatus'] as String?),
      operationalStatus: OrderOperationalStatus.fromValue(
        data['operationalStatus'] as String?,
      ),
      charge: rawCharge is Map
          ? OrderPaymentCharge.fromMap(Map<String, dynamic>.from(rawCharge))
          : null,
      statusHistory: rawHistory
          .whereType<Map>()
          .map(
            (entry) => OrderStatusHistoryEntry.fromMap(
              Map<String, dynamic>.from(entry),
            ),
          )
          .toList(),
      createdAt: _parseOrderDate(data['createdAt']) ?? DateTime.now(),
      updatedAt: _parseOrderDate(data['updatedAt']),
    );
  }
}

DateTime? _parseOrderDate(Object? value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value);
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  return null;
}
