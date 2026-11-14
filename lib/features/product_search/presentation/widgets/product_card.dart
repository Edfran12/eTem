import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/product.dart';
import '../../../favorites/data/favorites_manager.dart';
import '../pages/product_detail_page.dart';
import '../product_search_styles.dart';
import 'sneaker_illustration.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({required this.product, super.key});

  final Product product;

  void _openDetail(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailPage(product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productColor = _productColor(product.category);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(productCardRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetail(context),
        child: Container(
          decoration: productCardDecoration(),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product.store,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkPetrol,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  ListenableBuilder(
                    listenable: FavoritesManager.instance,
                    builder: (context, _) {
                      final isFav = FavoritesManager.instance.isFavorite(
                        product,
                      );
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            final added = FavoritesManager.instance.toggle(
                              product,
                            );
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  added
                                      ? '${product.name} adicionado aos favoritos!'
                                      : '${product.name} removido dos favoritos.',
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          customBorder: const CircleBorder(),
                          child: Tooltip(
                            message: isFav
                                ? 'Remover dos favoritos'
                                : 'Favoritar',
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                isFav
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 18,
                                color: isFav
                                    ? const Color(0xFFE46E4E)
                                    : productSearchMuted,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: proximityChipDecoration,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.near_me_rounded,
                        size: 12,
                        color: Color(0xFF15966F),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          product.hasDistance
                              ? '${product.neighborhood} · ${product.distanceInKm.toStringAsFixed(1)} km'
                              : '${product.neighborhood} · ${product.city}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF15966F),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color.lerp(
                          const Color(0xFFF0F2F1),
                          productColor,
                          0.08,
                        ),
                        borderRadius: BorderRadius.circular(
                          productCardVitrineRadius,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          productCardVitrineRadius,
                        ),
                        child: product.imageUrl.isNotEmpty
                            ? Image.network(
                                product.imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _ProductPlaceholder(
                                  category: product.category,
                                  color: productColor,
                                ),
                              )
                            : _ProductPlaceholder(
                                category: product.category,
                                color: productColor,
                              ),
                      ),
                    ),
                    if (product.discount > 0)
                      Positioned(
                        left: 7,
                        bottom: 7,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEEE8),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '-${product.discount}%',
                            style: const TextStyle(
                              color: Color(0xFFE46E4E),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.darkPetrol,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    product.price,
                    style: const TextStyle(
                      color: Color(0xFF15966F),
                      fontSize: 16,
                      height: 1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (product.oldPrice.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        product.oldPrice,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF9AA5A3),
                          fontSize: 10,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 34,
                child: FilledButton.tonalIcon(
                  onPressed: () => _openDetail(context),
                  icon: const Icon(Icons.chat_outlined, size: 14),
                  label: const Text('Perguntar na loja'),
                  style: FilledButton.styleFrom(
                    foregroundColor: const Color(0xFF279C78),
                    backgroundColor: productSearchSoftGreen,
                    padding: EdgeInsets.zero,
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductPlaceholder extends StatelessWidget {
  const _ProductPlaceholder({required this.category, required this.color});

  final String category;
  final Color color;

  @override
  Widget build(BuildContext context) => Center(
    child: category == 'Moda'
        ? const SneakerIllustration()
        : Icon(
            _productIcon(category),
            size: 64,
            color: color.withValues(alpha: 0.8),
          ),
  );
}

Color _productColor(String category) => switch (category) {
  'Eletrônicos' => const Color(0xFF5476D8),
  'Casa' => const Color(0xFF8F6651),
  _ => const Color(0xFF78948E),
};

IconData _productIcon(String category) => switch (category) {
  'Eletrônicos' => Icons.headphones_rounded,
  'Casa' => Icons.coffee_maker_outlined,
  _ => Icons.shopping_bag_outlined,
};
