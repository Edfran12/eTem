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
        : Colors.white.withValues(alpha: 0.92);
    final pillBorder = isDark
        ? const Color(0xFF1B4B4F)
        : const Color(0xFFD9EFE6);
    final themeCircleColor = isDark
        ? const Color(0xFF0E2E31)
        : const Color(0xFFE6F7F0);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;

    final isCompact = MediaQuery.sizeOf(context).width < 375;
    final horizontalInset = isCompact ? 12.0 : 16.0;
    final actionGap = isCompact ? 6.0 : 8.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalInset, 6, horizontalInset, 6),
      child: Row(
        children: [
          // Hambúrguer
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onOpenMenu,
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 36,
                height: 36,
                child: Icon(
                  Icons.menu_rounded,
                  color: fgColor,
                  size: 23,
                ),
              ),
            ),
          ),

          SizedBox(width: isCompact ? 4 : 6),

          // Logo eT eTem
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/logo/etem-logo.png',
                width: isCompact ? 28 : 30,
                height: isCompact ? 28 : 30,
                fit: BoxFit.contain,
                semanticLabel: 'Logo eTem',
              ),
              const SizedBox(width: 5),
              Text(
                'eTem',
                style: TextStyle(
                  fontSize: isCompact ? 17.5 : 19,
                  fontWeight: FontWeight.w900,
                  color: fgColor,
                  letterSpacing: -0.8,
                ),
              ),
            ],
          ),

          // Localização centralizada com folga para diferentes larguras de tela
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: isCompact ? 6 : 10),
              child: Center(
                child: Material(
                  color: pillColor,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: onSelectLocation,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 8 : 11,
                        vertical: 6,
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
                            size: 13.5,
                            color: accentGreen,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              locationLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isCompact ? 11 : 11.5,
                                fontWeight: FontWeight.w700,
                                color: fgColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 15,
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
            color: themeCircleColor,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: AppTheme.toggleThemeMode,
              customBorder: const CircleBorder(),
              child: Tooltip(
                message: isDark ? 'Ativar tema claro' : 'Ativar tema escuro',
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(
                    isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                    color: accentGreen,
                    size: 19,
                  ),
                ),
              ),
            ),
          ),

          SizedBox(width: actionGap),

          // Carrinho de Compras com Badge Verde
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTapCart ?? onTapCompare,
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 36,
                height: 36,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.shopping_cart_outlined,
                      color: fgColor,
                      size: 22.5,
                    ),
                    if (effectiveCartCount > 0)
                      Positioned(
                        top: 1,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: accentGreen,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            effectiveCartCount.toString(),
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFF03211E)
                                  : Colors.white,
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
