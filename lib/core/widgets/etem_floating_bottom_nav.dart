import 'package:flutter/material.dart';

import '../../features/cart/data/cart_manager.dart';
import '../theme/app_colors.dart';

/// Menu flutuante inferior padrão do eTem (com tema esmeralda no modo escuro,
/// aba Buscar com lupa e aba Carrinho com contador ao vivo), reutilizado nas
/// páginas de campanhas/coleções para manter a navegação sempre acessível.
class EtemFloatingBottomNav extends StatelessWidget {
  const EtemFloatingBottomNav({
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.isMerchant = false,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final bool isMerchant;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark ? const Color(0xFF06241D) : Colors.white;
    final barBorder = isDark
        ? const Color(0xFF195848)
        : const Color(0xFFE6EEEB);
    final activeColor = isDark
        ? const Color(0xFF00E699)
        : const Color(0xFF0EA96B);
    final activeTextColor = isDark
        ? const Color(0xFF00E699)
        : const Color(0xFF066D50);
    final indicatorBg = isDark
        ? const Color(0xFF00E699).withValues(alpha: 0.16)
        : AppColors.primaryGreen.withValues(alpha: 0.14);
    final inactiveColor = isDark
        ? const Color(0xFFC2DCDA)
        : const Color(0xFF475569);

    return SafeArea(
      top: false,
      child: Align(
        heightFactor: 1.0,
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            height: 66,
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            decoration: BoxDecoration(
              color: isDark ? null : barBg,
              gradient: isDark
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF082C24), Color(0xFF041A15)],
                    )
                  : null,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: barBorder, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.11),
                  blurRadius: 22,
                  offset: const Offset(0, 6),
                ),
                if (isDark)
                  BoxShadow(
                    color: const Color(0xFF00E699).withValues(alpha: 0.08),
                    blurRadius: 18,
                    offset: const Offset(0, -2),
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: NavigationBarTheme(
                data: NavigationBarThemeData(
                  height: 66,
                  backgroundColor: Colors.transparent,
                  indicatorColor: indicatorBg,
                  indicatorShape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                  iconTheme: WidgetStateProperty.resolveWith((states) {
                    final selected = states.contains(WidgetState.selected);
                    return IconThemeData(
                      color: selected ? activeColor : inactiveColor,
                      size: selected ? 24.5 : 23,
                    );
                  }),
                  labelTextStyle: WidgetStateProperty.resolveWith((states) {
                    final selected = states.contains(WidgetState.selected);
                    return TextStyle(
                      color: selected ? activeTextColor : inactiveColor,
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    );
                  }),
                ),
                child: ListenableBuilder(
                  listenable: CartManager.instance,
                  builder: (context, _) {
                    final cartCount = CartManager.instance.totalItemsCount;
                    return NavigationBar(
                      selectedIndex: selectedIndex,
                      animationDuration: const Duration(milliseconds: 280),
                      onDestinationSelected: onDestinationSelected,
                      height: 66,
                      backgroundColor: Colors.transparent,
                      surfaceTintColor: Colors.transparent,
                      indicatorColor: indicatorBg,
                      indicatorShape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                      labelBehavior:
                          NavigationDestinationLabelBehavior.alwaysShow,
                      destinations: [
                        const NavigationDestination(
                          icon: Icon(Icons.home_outlined),
                          selectedIcon: Icon(Icons.home_rounded),
                          label: 'Início',
                        ),
                        const NavigationDestination(
                          icon: Icon(Icons.search_outlined),
                          selectedIcon: Icon(Icons.search_rounded),
                          label: 'Buscar',
                        ),
                        if (isMerchant)
                          const NavigationDestination(
                            icon: Icon(Icons.storefront_outlined),
                            selectedIcon: Icon(Icons.storefront_rounded),
                            label: 'Vitrine',
                          )
                        else
                          const NavigationDestination(
                            icon: Icon(Icons.favorite_border_rounded),
                            selectedIcon: Icon(Icons.favorite_rounded),
                            label: 'Favoritos',
                          ),
                        NavigationDestination(
                          icon: _FloatingCartIcon(
                            icon: Icons.shopping_cart_outlined,
                            count: cartCount,
                          ),
                          selectedIcon: _FloatingCartIcon(
                            icon: Icons.shopping_cart_rounded,
                            count: cartCount,
                          ),
                          label: 'Carrinho',
                        ),
                        const NavigationDestination(
                          icon: Icon(Icons.person_outline_rounded),
                          selectedIcon: Icon(Icons.person_rounded),
                          label: 'Perfil',
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingCartIcon extends StatelessWidget {
  const _FloatingCartIcon({required this.icon, required this.count});

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return Icon(icon);
    return Badge(
      backgroundColor: AppColors.primaryGreen,
      textColor: Colors.white,
      label: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800),
      ),
      child: Icon(icon),
    );
  }
}
