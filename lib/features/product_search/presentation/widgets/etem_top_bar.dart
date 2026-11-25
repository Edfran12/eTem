import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../cart/data/cart_manager.dart';
import '../../../cart/presentation/pages/cart_page.dart';

/// Bloco reutilizável de menu lateral (ícone hambúrguer) + logo oficial + nome eTem
/// para manter identidade visual consistente na parte superior das abas principais.
class EtemBrandMenuLeading extends StatelessWidget {
  const EtemBrandMenuLeading({
    super.key,
    this.onOpenMenu,
    this.compact = false,
  });

  final VoidCallback? onOpenMenu;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fgColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal;
    final isCompact = compact || MediaQuery.sizeOf(context).width < 375;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onOpenMenu ?? () => Scaffold.maybeOf(context)?.openDrawer(),
            borderRadius: BorderRadius.circular(12),
            child: Tooltip(
              message: 'Abrir menu lateral',
              child: SizedBox(
                width: isCompact ? 34 : 38,
                height: isCompact ? 36 : 40,
                child: Icon(
                  Icons.menu_rounded,
                  color: fgColor,
                  size: isCompact ? 25 : 27,
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: isCompact ? 4 : 5),
        Image.asset(
          'assets/logo/etem-logo.png',
          width: isCompact ? 30 : 34,
          height: isCompact ? 30 : 34,
          fit: BoxFit.contain,
          semanticLabel: 'Logo eTem',
        ),
        const SizedBox(width: 5),
        Text(
          'eTem',
          style: TextStyle(
            fontSize: isCompact ? 18.5 : 21.0,
            fontWeight: FontWeight.w900,
            color: fgColor,
            letterSpacing: -0.7,
          ),
        ),
      ],
    );
  }
}

class EtemTopBar extends StatelessWidget {
  const EtemTopBar({
    super.key,
    required this.onOpenMenu,
    required this.locationLabel,
    required this.onSelectLocation,
    this.compareCount = 0,
    required this.onTapCompare,
    this.cartCount,
    this.onTapCart,
  });

  final VoidCallback onOpenMenu;
  final String locationLabel;
  final VoidCallback onSelectLocation;
  final int compareCount;
  final VoidCallback onTapCompare;
  final int? cartCount;
  final VoidCallback? onTapCart;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fgColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal;
    final pillColor = isDark
        ? const Color(0xFF072922)
        : Colors.white.withValues(alpha: 0.92);
    final pillBorder = isDark
        ? const Color(0xFF175545)
        : const Color(0xFFD9EFE6);
    final themeCircleColor = isDark
        ? const Color(0xFF082E25)
        : const Color(0xFFE6F7F0);
    final themeCircleBorder = isDark
        ? const Color(0xFF175847)
        : Colors.transparent;
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;

    final isCompact = MediaQuery.sizeOf(context).width < 375;
    final horizontalInset = isCompact ? 10.0 : 12.0;
    final actionGap = isCompact ? 5.0 : 6.0;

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
                width: isCompact ? 34 : 38,
                height: isCompact ? 38 : 42,
                child: Icon(
                  Icons.menu_rounded,
                  color: fgColor,
                  size: isCompact ? 26 : 28.5,
                ),
              ),
            ),
          ),

          SizedBox(width: isCompact ? 4 : 5),

          // Logo eT eTem
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/logo/etem-logo.png',
                width: isCompact ? 33 : 37,
                height: isCompact ? 33 : 37,
                fit: BoxFit.contain,
                semanticLabel: 'Logo eTem',
              ),
              const SizedBox(width: 5),
              Text(
                'eTem',
                style: TextStyle(
                  fontSize: isCompact ? 19.5 : 22.0,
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
              padding: EdgeInsets.symmetric(horizontal: isCompact ? 4 : 6),
              child: Center(
                child: Material(
                  color: pillColor,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: onSelectLocation,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompact ? 7 : 9,
                        vertical: 5.5,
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
                              locationLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isCompact ? 10.0 : 10.8,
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
            color: themeCircleColor,
            shape: CircleBorder(
              side: BorderSide(color: themeCircleBorder),
            ),
            child: InkWell(
              onTap: AppTheme.toggleThemeMode,
              customBorder: const CircleBorder(),
              child: Tooltip(
                message: isDark ? 'Ativar tema claro' : 'Ativar tema escuro',
                child: SizedBox(
                  width: isCompact ? 37 : 41,
                  height: isCompact ? 37 : 41,
                  child: Icon(
                    isDark ? Icons.nightlight_round : Icons.dark_mode_rounded,
                    color: accentGreen,
                    size: isCompact ? 21.5 : 24,
                  ),
                ),
              ),
            ),
          ),

          SizedBox(width: actionGap),

          // Carrinho de Compras com Badge Verde
          ListenableBuilder(
            listenable: CartManager.instance,
            builder: (context, _) {
              final effectiveCartCount =
                  cartCount ?? CartManager.instance.totalItemsCount;
              return Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: onTapCart ??
                      () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const CartPage(),
                        ),
                      ),
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: isCompact ? 37 : 40,
                    height: isCompact ? 38 : 41,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          Icons.shopping_cart_outlined,
                          color: fgColor,
                          size: isCompact ? 25 : 27.5,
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
                                minWidth: 18,
                                minHeight: 18,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                effectiveCartCount > 99
                                    ? '99+'
                                    : effectiveCartCount.toString(),
                                style: TextStyle(
                                  color: isDark
                                      ? const Color(0xFF03211E)
                                      : Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
