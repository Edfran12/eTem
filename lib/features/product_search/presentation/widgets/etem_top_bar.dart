import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

class EtemTopBar extends StatelessWidget {
  const EtemTopBar({
    super.key,
    required this.onOpenMenu,
    required this.locationLabel,
    required this.onSelectLocation,
    this.compareCount = 2,
    required this.onTapCompare,
    this.cartCount = 2,
    this.onTapCart,
  });

  final VoidCallback onOpenMenu;
  final String locationLabel;
  final VoidCallback onSelectLocation;
  final int compareCount;
  final VoidCallback onTapCompare;
  final int cartCount;
  final VoidCallback? onTapCart;

  @override
  Widget build(BuildContext context) {
    final effectiveCartCount = cartCount > 0 ? cartCount : compareCount;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fgColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal;
    final pillColor = isDark
        ? const Color(0xFF0E2E31)
        : const Color(0xFFF2F9F6);
    final pillBorder = isDark
        ? const Color(0xFF1B4B4F)
        : const Color(0xFFD9EFE6);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        children: [
          // Hambúrguer
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onOpenMenu,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Icon(
                  Icons.menu_rounded,
                  color: fgColor,
                  size: 24,
                ),
              ),
            ),
          ),

          const SizedBox(width: 4),

          // Logo eT eTem
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/logo/etem-logo.png',
                width: 30,
                height: 30,
                fit: BoxFit.contain,
                semanticLabel: 'Logo eTem',
              ),
              const SizedBox(width: 5),
              Text(
                'eTem',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: fgColor,
                  letterSpacing: -0.8,
                ),
              ),
            ],
          ),

          // Localização centralizada com flexibilidade para telas estreitas
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Center(
                child: Material(
                  color: pillColor,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: onSelectLocation,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: pillBorder),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on_rounded,
                            size: 13,
                            color: accentGreen,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              locationLabel.contains('Centro')
                                  ? 'Feira de Santana - BA'
                                  : locationLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: fgColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 14,
                            color: fgColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Alternância de tema claro/escuro
          Material(
            color: pillColor,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: AppTheme.toggleThemeMode,
              customBorder: const CircleBorder(),
              child: Tooltip(
                message: isDark ? 'Ativar tema claro' : 'Ativar tema escuro',
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                    color: accentGreen,
                    size: 19,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 2),

          // Carrinho de Compras com Badge Vermelho
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTapCart ?? onTapCompare,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      Icons.shopping_cart_outlined,
                      color: fgColor,
                      size: 23,
                    ),
                    if (effectiveCartCount > 0)
                      Positioned(
                        top: -4,
                        right: -6,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444),
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            effectiveCartCount.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
