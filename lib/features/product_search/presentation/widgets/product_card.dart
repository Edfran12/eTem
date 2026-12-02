import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../domain/entities/product.dart';
import '../../../cart/data/cart_manager.dart';
import '../../../cart/presentation/widgets/cart_feedback.dart';
import '../../../favorites/data/favorites_manager.dart';
import '../pages/product_detail_page.dart';
import '../product_search_styles.dart';
import 'sneaker_illustration.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    required this.product,
    this.campaign,
    this.surfaceColorOverride,
    this.borderColorOverride,
    this.subtleColorOverride,
    this.accentColorOverride,
    this.titleColorOverride,
    this.mutedColorOverride,
    super.key,
  });

  final Product product;
  final Campaign? campaign;
  final Color? surfaceColorOverride;
  final Color? borderColorOverride;
  final Color? subtleColorOverride;
  final Color? accentColorOverride;
  final Color? titleColorOverride;
  final Color? mutedColorOverride;

  void _openDetail(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailPage(
          product: product,
          campaign: campaign,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productColor = _productColor(product.category);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceBg =
        surfaceColorOverride ??
        (isDark ? const Color(0xFF0C2E31) : Colors.white);
    final borderColor =
        borderColorOverride ??
        (isDark ? const Color(0xFF174549) : productSearchBorder);
    final accentGreen =
        accentColorOverride ??
        (isDark ? const Color(0xFF00E699) : const Color(0xFF15966F));
    final softGreenBg =
        subtleColorOverride ??
        (isDark ? const Color(0xFF0D3D38) : productSearchSoftGreen);
    final softGreenBorder =
        borderColorOverride ??
        (isDark ? const Color(0xFF1B5E54) : productSearchSoftGreenBorder);
    final titleColor =
        titleColorOverride ??
        (isDark ? const Color(0xFFF1F8F7) : AppColors.darkPetrol);
    final mutedColor =
        mutedColorOverride ??
        (isDark ? const Color(0xFF9BB8B8) : productSearchMuted);
    final imgBg = subtleColorOverride != null
        ? Color.lerp(subtleColorOverride, productColor, isDark ? 0.12 : 0.06)
        : (isDark
              ? Color.lerp(const Color(0xFF10393D), productColor, 0.14)
              : Color.lerp(const Color(0xFFF0F2F1), productColor, 0.08));
    final discountBg = isDark
        ? const Color(0xFF3E1E2B)
        : const Color(0xFFFFEEE8);
    final discountText = isDark
        ? const Color(0xFFFF8AA8)
        : const Color(0xFFE46E4E);
    final cartActiveBg = accentColorOverride ?? AppColors.primaryGreen;
    final cartActiveFg =
        ThemeData.estimateBrightnessForColor(cartActiveBg) == Brightness.light
        ? const Color(0xFF0B1540)
        : Colors.white;

    return Material(
      color: surfaceBg,
      borderRadius: BorderRadius.circular(productCardRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetail(context),
        child: Container(
          decoration: productCardDecoration(borderColor: borderColor),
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
                      style: TextStyle(
                        color: titleColor,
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
                                    : mutedColor,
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
                  decoration: BoxDecoration(
                    color: softGreenBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: softGreenBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.near_me_rounded,
                        size: 12,
                        color: accentGreen,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          product.hasDistance
                              ? '${product.neighborhood} · ${product.distanceInKm.toStringAsFixed(1)} km'
                              : '${product.neighborhood} · ${product.city}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: accentGreen,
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
                        color: imgBg,
                        borderRadius: BorderRadius.circular(
                          productCardVitrineRadius,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          productCardVitrineRadius,
                        ),
                        child: product.imageUrl.isNotEmpty
                            ? (product.imageUrl.trim().startsWith('assets/')
                                  ? Image.asset(
                                      product.imageUrl.trim(),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) =>
                                          _ProductPlaceholder(
                                            category: product.category,
                                            color: productColor,
                                          ),
                                    )
                                  : Image.network(
                                      product.imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) =>
                                          _ProductPlaceholder(
                                            category: product.category,
                                            color: productColor,
                                          ),
                                    ))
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
                            color: discountBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '-${product.discount}%',
                            style: TextStyle(
                              color: discountText,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      right: 7,
                      bottom: 7,
                      child: ListenableBuilder(
                        listenable: CartManager.instance,
                        builder: (context, _) {
                          final qty = CartManager.instance.quantityFor(product);
                          return Material(
                            color: qty > 0
                                ? cartActiveBg
                                : (surfaceColorOverride ??
                                          (isDark
                                              ? const Color(0xFF0A2A2D)
                                              : Colors.white))
                                      .withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(999),
                            elevation: 2,
                            shadowColor: const Color(0x22073B3A),
                            child: InkWell(
                              onTap: () => addProductToCartWithFeedback(
                                context,
                                product,
                              ),
                              borderRadius: BorderRadius.circular(999),
                              child: Tooltip(
                                message: 'Adicionar ao carrinho',
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: qty > 0 ? 8 : 7,
                                    vertical: 6,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        qty > 0
                                            ? Icons.shopping_cart_checkout_rounded
                                            : Icons.add_shopping_cart_rounded,
                                        size: 15,
                                        color: qty > 0
                                            ? cartActiveFg
                                            : accentGreen,
                                      ),
                                      if (qty > 0) ...[
                                        const SizedBox(width: 3),
                                        Text(
                                          '$qty',
                                          style: TextStyle(
                                            color: cartActiveFg,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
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
                style: TextStyle(
                  color: titleColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    flex: 2,
                    child: Text(
                      product.price,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: accentGreen,
                        fontSize: 16,
                        height: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (product.oldPrice.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        product.oldPrice,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: mutedColor,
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
                    foregroundColor: accentGreen,
                    backgroundColor: softGreenBg,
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
