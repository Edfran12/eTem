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
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: Color(0xFFF1F5F9), width: 1.5)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() => _currentIndex = index);
          },
          backgroundColor: AppColors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: AppColors.softMint,
          elevation: 0,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, color: AppColors.textMuted),
              selectedIcon: Icon(
                Icons.home_rounded,
                color: AppColors.primaryGreen,
              ),
              label: 'Início',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view_rounded, color: AppColors.textMuted),
              selectedIcon: Icon(
                Icons.grid_view_rounded,
                color: AppColors.primaryGreen,
              ),
              label: 'Categorias',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.favorite_border_rounded,
                color: AppColors.textMuted,
              ),
              selectedIcon: Icon(
                Icons.favorite_rounded,
                color: AppColors.primaryGreen,
              ),
              label: 'Favoritos',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.local_offer_outlined,
                color: AppColors.textMuted,
              ),
              selectedIcon: Icon(
                Icons.local_offer_rounded,
                color: AppColors.primaryGreen,
              ),
              label: 'Ofertas',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.person_outline_rounded,
                color: AppColors.textMuted,
              ),
              selectedIcon: Icon(
                Icons.person_rounded,
                color: AppColors.primaryGreen,
              ),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}
