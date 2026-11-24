import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../authentication/data/auth_gateway.dart';
import '../../../comparisons/data/comparisons_manager.dart';
import '../../../favorites/presentation/pages/favorites_page.dart';
import '../../../product_search/presentation/pages/main_page.dart';
import '../../../product_search/presentation/pages/search_explore_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.initialIndex = 0,
    this.initialSearchCategory,
    this.authGateway,
    this.user,
    this.userRole = 'customer',
  });

  final int initialIndex;
  final String? initialSearchCategory;
  final AuthGateway? authGateway;
  final AuthenticatedUser? user;
  final String userRole;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late int _currentIndex;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    ComparisonsManager.instance.init();
    _pages = [
      MainPage(
        loadPublishedPromos: widget.authGateway is FirebaseAuthGateway,
        user: widget.user,
        userRole: widget.userRole,
        onNavigateToSearch: () => setState(() => _currentIndex = 1),
        onNavigateToCategories: () => setState(() => _currentIndex = 1),
        onNavigateToFavorites: () => setState(() => _currentIndex = 2),
        onNavigateToProfile: () => setState(() => _currentIndex = 4),
        onNavigateToOffers: () => setState(() => _currentIndex = 3),
      ),
      SearchExplorePage(
        initialCategory: widget.initialSearchCategory,
        loadPublishedProducts: widget.authGateway is FirebaseAuthGateway,
        onBackToHome: () => setState(() => _currentIndex = 0),
        onNavigateToFavorites: () => setState(() => _currentIndex = 2),
        onNavigateToProfile: () => setState(() => _currentIndex = 4),
      ),
      const FavoritesPage(),
      SearchExplorePage(
        initialCategory: 'Todos',
        loadPublishedProducts: widget.authGateway is FirebaseAuthGateway,
        onBackToHome: () => setState(() => _currentIndex = 0),
        onNavigateToFavorites: () => setState(() => _currentIndex = 2),
        onNavigateToProfile: () => setState(() => _currentIndex = 4),
      ),
      ProfilePage(
        authGateway: widget.authGateway,
        user: widget.user,
        userRole: widget.userRole,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark ? const Color(0xFF092427) : Colors.white;
    final barBorder = isDark
        ? const Color(0xFF174549)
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
    final scaffoldBg = switch (_currentIndex) {
      0 => isDark ? const Color(0xFF051F20) : Colors.white,
      2 || 4 => const Color(0xFFF7F9F8),
      _ => AppColors.iceBackground,
    };

    return Scaffold(
      extendBody: false,
      backgroundColor: scaffoldBg,
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 66,
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          decoration: BoxDecoration(
            color: barBg,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: barBorder, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.11),
                blurRadius: 20,
                offset: const Offset(0, 6),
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
              child: NavigationBar(
                selectedIndex: _currentIndex,
                onDestinationSelected: (index) {
                  setState(() => _currentIndex = index);
                },
                height: 66,
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                indicatorColor: indicatorBg,
                indicatorShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'Início',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.grid_view_outlined),
                    selectedIcon: Icon(Icons.grid_view_rounded),
                    label: 'Categorias',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.favorite_border_rounded),
                    selectedIcon: Icon(Icons.favorite_rounded),
                    label: 'Favoritos',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.local_offer_outlined),
                    selectedIcon: Icon(Icons.local_offer_rounded),
                    label: 'Ofertas',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    selectedIcon: Icon(Icons.person_rounded),
                    label: 'Perfil',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
