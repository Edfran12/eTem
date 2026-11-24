import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../data/cart_manager.dart';
import '../pages/cart_page.dart';

/// Adiciona [product] ao carrinho imediatamente e exibe feedback com atalho
/// para abrir o [CartPage].
void addProductToCartWithFeedback(
  BuildContext context,
  Product product, {
  int quantity = 1,
}) {
  final newQty = CartManager.instance.addProduct(product, quantity: quantity);
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.darkTeal,
      duration: const Duration(seconds: 3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      content: Text(
        '${product.name} no carrinho ($newQty un.)',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      ),
      action: SnackBarAction(
        label: 'Ver carrinho',
        textColor: const Color(0xFF00E699),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const CartPage()),
          );
        },
      ),
    ),
  );
}

/// Botão de carrinho reativo com contador de itens para cabeçalhos e barras.
class CartIconBadgeButton extends StatelessWidget {
  const CartIconBadgeButton({
    super.key,
    this.onTap,
    this.iconColor,
    this.backgroundColor,
    this.borderColor,
    this.size = 38,
    this.iconSize = 20,
    this.showShadow = false,
  });

  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final double size;
  final double iconSize;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedIconColor =
        iconColor ?? (isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal);
    final badgeBg = isDark ? const Color(0xFF00E699) : AppColors.primaryGreen;
    final badgeFg = isDark ? const Color(0xFF03211E) : Colors.white;

    return ListenableBuilder(
      listenable: CartManager.instance,
      builder: (context, _) {
        final count = CartManager.instance.totalItemsCount;
        return Material(
          color: backgroundColor ?? Colors.transparent,
          shape: backgroundColor != null
              ? const CircleBorder()
              : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
          child: InkWell(
            onTap: onTap ??
                () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const CartPage()),
                ),
            customBorder: backgroundColor != null ? const CircleBorder() : null,
            borderRadius: backgroundColor != null
                ? null
                : BorderRadius.circular(12),
            child: Tooltip(
              message: count > 0
                  ? 'Abrir carrinho ($count)'
                  : 'Abrir carrinho',
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: backgroundColor != null
                      ? BoxShape.circle
                      : BoxShape.rectangle,
                  borderRadius: backgroundColor != null
                      ? null
                      : BorderRadius.circular(12),
                  border: borderColor != null
                      ? Border.all(color: borderColor!)
                      : null,
                  boxShadow: showShadow
                      ? const [
                          BoxShadow(
                            color: Color(0x18073B3A),
                            blurRadius: 10,
                            offset: Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.shopping_cart_outlined,
                      size: iconSize,
                      color: resolvedIconColor,
                    ),
                    if (count > 0)
                      Positioned(
                        top: 1,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            count > 99 ? '99+' : count.toString(),
                            style: TextStyle(
                              color: badgeFg,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
