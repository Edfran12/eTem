import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../product_search/domain/entities/product.dart';

/// Gerencia produtos salvos para comparação lado a lado com persistência local
/// e sincronização opcional no perfil do usuário autenticado.
class ComparisonsManager extends ChangeNotifier {
  ComparisonsManager._();
  static final ComparisonsManager instance = ComparisonsManager._();

  static const String _prefsKey = 'etem_saved_comparisons_v1';
  static const int maxItems = 12;

  final List<Product> _items = [];
  bool _loaded = false;

  List<Product> get items => List.unmodifiable(_items);

  Future<void> init() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _items
            ..clear()
            ..addAll(
              decoded.whereType<Map<String, dynamic>>().map(
                (item) => Product.fromMap(
                  item['id'] as String? ?? '',
                  item,
                ),
              ),
            );
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  bool isCompared(Product product) {
    return _items.any((item) => _sameProduct(item, product));
  }

  bool toggle(Product product) {
    final index = _items.indexWhere((item) => _sameProduct(item, product));
    final added = index == -1;
    if (added) {
      if (_items.length >= maxItems) {
        _items.removeLast();
      }
      _items.insert(0, product);
    } else {
      _items.removeAt(index);
    }
    notifyListeners();
    _persist();
    return added;
  }

  void remove(Product product) {
    _items.removeWhere((item) => _sameProduct(item, product));
    notifyListeners();
    _persist();
  }

  void clear() {
    _items.clear();
    notifyListeners();
    _persist();
  }

  bool _sameProduct(Product a, Product b) {
    if (a.id.isNotEmpty && b.id.isNotEmpty) {
      return a.id == b.id;
    }
    return a.name == b.name && a.store == b.store;
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = _items.map((p) => {...p.toMap(), 'id': p.id}).toList();
      await prefs.setString(_prefsKey, jsonEncode(payload));
    } catch (_) {}

    if (Firebase.apps.isNotEmpty) {
      try {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null && uid.isNotEmpty) {
          await FirebaseFirestore.instance.collection('users').doc(uid).set({
            'savedComparisons': _items
                .map((p) => {...p.toMap(), 'id': p.id})
                .toList(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      } catch (_) {}
    }
  }
}
