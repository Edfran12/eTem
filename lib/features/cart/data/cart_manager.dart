import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../product_search/domain/entities/product.dart';

/// Item individual armazenado no carrinho de compras com quantidade.
class CartItem {
  const CartItem({
    required this.product,
    required this.quantity,
  });

  final Product product;
  final int quantity;

  String get key => CartManager.productKey(product);

  double get unitPriceValue => CartManager.parsePriceReais(product.price);

  double get subtotalValue => unitPriceValue * quantity;

  String get formattedSubtotal =>
      subtotalValue > 0 ? CartManager.formatPriceReais(subtotalValue) : product.price;

  CartItem copyWith({Product? product, int? quantity}) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }

  Map<String, dynamic> toMap() => {
    'product': {...product.toMap(), 'id': product.id},
    'quantity': quantity,
  };

  factory CartItem.fromMap(Map<String, dynamic> data) {
    final rawProduct = data['product'];
    final quantity = (data['quantity'] as num?)?.toInt() ?? 1;
    if (rawProduct is! Map) {
      throw const FormatException('Item do carrinho sem dados do produto.');
    }
    final productMap = Map<String, dynamic>.from(rawProduct);
    final id = productMap['id'] as String? ?? '';
    return CartItem(
      product: Product.fromMap(id, productMap),
      quantity: quantity < 1 ? 1 : (quantity > 99 ? 99 : quantity),
    );
  }
}

/// Agrupamento de itens do carrinho pertencentes à mesma loja.
class CartStoreGroup {
  const CartStoreGroup({
    required this.storeKey,
    required this.storeName,
    required this.ownerUid,
    required this.storeLogoUrl,
    required this.storePhone,
    required this.neighborhood,
    required this.city,
    required this.items,
  });

  final String storeKey;
  final String storeName;
  final String ownerUid;
  final String storeLogoUrl;
  final String storePhone;
  final String neighborhood;
  final String city;
  final List<CartItem> items;

  int get totalQuantity => items.fold(0, (acc, item) => acc + item.quantity);

  double get subtotalValue =>
      items.fold(0.0, (acc, item) => acc + item.subtotalValue);

  String get formattedSubtotal => CartManager.formatPriceReais(subtotalValue);
}

/// Gerencia o carrinho de compras do eTem com atualização imediata em memória,
/// persistência local (`SharedPreferences`) e sincronização opcional por usuário.
class CartManager extends ChangeNotifier {
  CartManager._();
  static final CartManager instance = CartManager._();

  static const String _prefsKey = 'etem_cart_items_v1';
  static const int maxQuantityPerItem = 99;

  final List<CartItem> _items = [];
  bool _loaded = false;

  List<CartItem> get items => List.unmodifiable(_items);

  int get totalItemsCount => _items.fold(0, (acc, item) => acc + item.quantity);

  int get uniqueProductsCount => _items.length;

  bool get isEmpty => _items.isEmpty;

  double get totalValue =>
      _items.fold(0.0, (acc, item) => acc + item.subtotalValue);

  String get formattedTotal => formatPriceReais(totalValue);

  /// Chave estável para identificar unicamente cada produto no carrinho.
  static String productKey(Product product) {
    final trimmedId = product.id.trim();
    if (trimmedId.isNotEmpty) {
      return 'id:$trimmedId';
    }
    return 'name:${product.ownerUid.trim().toLowerCase()}|'
        '${product.store.trim().toLowerCase()}|'
        '${product.name.trim().toLowerCase()}';
  }

  /// Chave de agrupamento por loja no carrinho.
  static String storeKeyFor(Product product) {
    final owner = product.ownerUid.trim();
    if (owner.isNotEmpty) return 'owner:$owner';
    return 'store:${product.store.trim().toLowerCase()}';
  }

  /// Converte preços em formato brasileiro (ex: "R$ 1.299,90") para `double`.
  static double parsePriceReais(String rawPrice) {
    var cleaned = rawPrice.trim().replaceAll(RegExp(r'[^0-9,\.]'), '');
    if (cleaned.isEmpty) return 0.0;
    if (cleaned.contains(',')) {
      cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
    } else {
      final dotCount = '.'.allMatches(cleaned).length;
      if (dotCount > 1) {
        cleaned = cleaned.replaceAll('.', '');
      }
    }
    return double.tryParse(cleaned) ?? 0.0;
  }

  /// Formata valores numéricos para moeda brasileira ("R$ 1.299,90").
  static String formatPriceReais(double value) {
    final clamped = value < 0 ? 0.0 : value;
    final fixed = clamped.toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final decPart = parts[1];
    final buffer = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      final reverseIndex = intPart.length - i;
      if (i > 0 && reverseIndex % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(intPart[i]);
    }
    return 'R\$ ${buffer.toString()},$decPart';
  }

  List<CartStoreGroup> get storeGroups {
    final grouped = <String, List<CartItem>>{};
    for (final item in _items) {
      final key = storeKeyFor(item.product);
      grouped.putIfAbsent(key, () => []).add(item);
    }
    return grouped.entries.map((entry) {
      final storeItems = entry.value;
      final first = storeItems.first.product;
      return CartStoreGroup(
        storeKey: entry.key,
        storeName: first.store.trim().isEmpty ? 'Loja local' : first.store.trim(),
        ownerUid: first.ownerUid.trim(),
        storeLogoUrl: first.storeLogoUrl.trim(),
        storePhone: first.storePhone.trim(),
        neighborhood: first.neighborhood.trim(),
        city: first.city.trim(),
        items: List.unmodifiable(storeItems),
      );
    }).toList();
  }

  int quantityFor(Product product) {
    final targetKey = productKey(product);
    for (final item in _items) {
      if (item.key == targetKey) return item.quantity;
    }
    return 0;
  }

  bool contains(Product product) => quantityFor(product) > 0;

  Future<void> init({bool forceRemoteSync = false}) async {
    if (_loaded && !forceRemoteSync) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          final loadedItems = <CartItem>[];
          for (final entry in decoded) {
            if (entry is Map) {
              try {
                loadedItems.add(
                  CartItem.fromMap(Map<String, dynamic>.from(entry)),
                );
              } catch (_) {}
            }
          }
          if (_items.isEmpty && loadedItems.isNotEmpty) {
            _items.addAll(loadedItems);
            notifyListeners();
          }
        }
      }
    } catch (_) {}

    if (Firebase.apps.isNotEmpty && _items.isEmpty) {
      try {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null && uid.isNotEmpty) {
          final snap = await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('cart')
              .doc('default')
              .get();
          final data = snap.data();
          final rawList = data?['items'];
          if (rawList is List && _items.isEmpty) {
            final remoteItems = <CartItem>[];
            for (final entry in rawList) {
              if (entry is Map) {
                try {
                  remoteItems.add(
                    CartItem.fromMap(Map<String, dynamic>.from(entry)),
                  );
                } catch (_) {}
              }
            }
            if (remoteItems.isNotEmpty) {
              _items.addAll(remoteItems);
              notifyListeners();
              _persistLocalOnly();
            }
          }
        }
      } catch (_) {}
    }
  }

  /// Adiciona um produto (ou soma à quantidade existente) e retorna a nova quantidade.
  int addProduct(Product product, {int quantity = 1}) {
    final safeDelta = quantity < 1 ? 1 : quantity;
    final key = productKey(product);
    final index = _items.indexWhere((item) => item.key == key);
    final int nextQty;
    if (index == -1) {
      nextQty = safeDelta.clamp(1, maxQuantityPerItem);
      _items.insert(0, CartItem(product: product, quantity: nextQty));
    } else {
      final current = _items[index];
      nextQty = (current.quantity + safeDelta).clamp(1, maxQuantityPerItem);
      _items[index] = current.copyWith(product: product, quantity: nextQty);
    }
    notifyListeners();
    _persist();
    return nextQty;
  }

  void increment(Product product) => addProduct(product, quantity: 1);

  void decrement(Product product) {
    final current = quantityFor(product);
    if (current <= 0) return;
    setQuantity(product, current - 1);
  }

  void setQuantity(Product product, int quantity) {
    final key = productKey(product);
    final index = _items.indexWhere((item) => item.key == key);
    if (index == -1) {
      if (quantity > 0) {
        addProduct(product, quantity: quantity);
      }
      return;
    }
    if (quantity <= 0) {
      _items.removeAt(index);
    } else {
      final clamped = quantity.clamp(1, maxQuantityPerItem);
      _items[index] = _items[index].copyWith(quantity: clamped);
    }
    notifyListeners();
    _persist();
  }

  void removeProduct(Product product) {
    final key = productKey(product);
    _items.removeWhere((item) => item.key == key);
    notifyListeners();
    _persist();
  }

  /// Remove do carrinho os produtos cujos IDs tiveram pagamento confirmado.
  void removeProductsByIds(Iterable<String> productIds) {
    final idSet = productIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet();
    if (idSet.isEmpty) return;
    final before = _items.length;
    _items.removeWhere((item) => idSet.contains(item.product.id.trim()));
    if (_items.length != before) {
      notifyListeners();
      _persist();
    }
  }

  void removeStoreGroup(String storeKey) {
    _items.removeWhere((item) => storeKeyFor(item.product) == storeKey);
    notifyListeners();
    _persist();
  }

  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
    _persist();
  }

  Future<void> _persistLocalOnly() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = _items.map((item) => item.toMap()).toList();
      await prefs.setString(_prefsKey, jsonEncode(payload));
    } catch (_) {}
  }

  Future<void> _persist() async {
    await _persistLocalOnly();

    if (Firebase.apps.isNotEmpty) {
      try {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null && uid.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('cart')
              .doc('default')
              .set({
                'items': _items.map((item) => item.toMap()).toList(),
                'updatedAt': FieldValue.serverTimestamp(),
              });
        }
      } catch (_) {}
    }
  }
}
