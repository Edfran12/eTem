import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../authentication/data/auth_gateway.dart';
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
    _pages = [
      MainPage(
        loadPublishedPromos: widget.authGateway is FirebaseAuthGateway,
        onNavigateToSearch: () => setState(() => _currentIndex = 1),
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
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 76,
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0C2E31) : Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isDark ? const Color(0xFF1A474B) : const Color(0xFFF1F5F9),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12073B3A),
                blurRadius: 18,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              height: 76,
              backgroundColor: Colors.transparent,
              indicatorColor: Colors.transparent,
              elevation: 0,
              iconTheme: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return IconThemeData(
                  color: selected
                      ? (isDark
                            ? const Color(0xFF00E699)
                            : AppColors.primaryGreen)
                      : (isDark
                            ? const Color(0xFF8FB0B0)
                            : const Color(0xFF64748B)),
                  size: 27,
                );
              }),
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return TextStyle(
                  color: selected
                      ? (isDark
                            ? const Color(0xFF00E699)
                            : const Color(0xFF087456))
                      : (isDark
                            ? const Color(0xFF8FB0B0)
                            : const Color(0xFF64748B)),
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                );
              }),
            ),
            child: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (index) {
                setState(() => _currentIndex = index);
              },
              height: 76,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              indicatorColor: Colors.transparent,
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
    );
  }
}
