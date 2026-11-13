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
        onProfileTap: _goToProfile,
        authGateway: widget.authGateway,
        user: widget.user,
        userRole: widget.userRole,
        loadPublishedPromos: widget.authGateway is FirebaseAuthGateway,
      ),
      SearchExplorePage(initialCategory: widget.initialSearchCategory),
      const FavoritesPage(),
      ProfilePage(
        authGateway: widget.authGateway,
        user: widget.user,
        userRole: widget.userRole,
      ),
    ];
  }

  void _goToProfile() {
    setState(() => _currentIndex = 3);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFE9EFED), width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() => _currentIndex = index);
          },
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: const Color(0xFFD6F5E8),
          elevation: 0,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(
                Icons.home_rounded,
                color: AppColors.primaryGreen,
              ),
              label: 'Início',
            ),
            NavigationDestination(
              icon: Icon(Icons.search_rounded),
              selectedIcon: Icon(
                Icons.search_rounded,
                color: AppColors.primaryGreen,
              ),
              label: 'Busca',
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_border_rounded),
              selectedIcon: Icon(
                Icons.favorite_rounded,
                color: AppColors.primaryGreen,
              ),
              label: 'Favoritos',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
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
