import 'package:flutter/foundation.dart';

import '../../product_search/domain/entities/product.dart';

class FavoritesManager extends ChangeNotifier {
  FavoritesManager._();
  static final instance = FavoritesManager._();

  final List<Product> _items = [];

  List<Product> get items => List.unmodifiable(_items);

  bool isFavorite(Product product) {
    return _items.any((item) => item.name == product.name && item.store == product.store);
  }

  bool toggle(Product product) {
    final index = _items.indexWhere(
      (item) => item.name == product.name && item.store == product.store,
    );

    final isNowFavorited = index == -1;
    if (isNowFavorited) {
      _items.add(product);
    } else {
      _items.removeAt(index);
    }

    notifyListeners();
    return isNowFavorited;
  }

  void remove(Product product) {
    _items.removeWhere(
      (item) => item.name == product.name && item.store == product.store,
    );
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}

