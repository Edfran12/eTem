import 'product.dart';

const featuredProductCategories = [
  'Mercado',
  'Farmácia',
  'Eletrônicos',
  'Casa',
];

List<String> productCategories(Iterable<Product> products) {
  final additionalCategories =
      products
          .map((product) => product.category)
          .where((category) => !featuredProductCategories.contains(category))
          .toSet()
          .toList()
        ..sort();

  return ['Todos', ...featuredProductCategories, ...additionalCategories];
}
