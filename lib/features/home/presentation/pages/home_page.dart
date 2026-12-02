import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../authentication/data/auth_gateway.dart';
import '../../../cart/data/cart_manager.dart';
import '../../../cart/presentation/pages/cart_page.dart';
import '../../../comparisons/data/comparisons_manager.dart';
import '../../../favorites/presentation/pages/favorites_page.dart';
import '../../../product_search/presentation/pages/main_page.dart';
import '../../../product_search/presentation/pages/search_explore_page.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../profile/presentation/pages/storefront_preview_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.initialIndex = 0,
    this.initialSearchCategory,
    this.authGateway,
    this.user,
    this.userRole = 'customer',
    this.storeRepository,
  });

  final int initialIndex;
  final String? initialSearchCategory;
  final AuthGateway? authGateway;
  final AuthenticatedUser? user;
  final String userRole;
  final StoreManagementRepository? storeRepository;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GlobalKey<MainPageState> _mainPageKey = GlobalKey<MainPageState>();
  late int _currentIndex;

  bool get _isMerchant => widget.userRole == 'advertiser';

  void _openSharedSideMenu() {
    _mainPageKey.currentState?.openSideMenu();
  }

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    ComparisonsManager.instance.init();
    CartManager.instance.init();
  }

  List<Widget> _buildPages() {
    final merchantName = widget.user?.displayName.trim().isNotEmpty == true
        ? widget.user!.displayName.trim()
        : 'Minha Loja';
    return [
      MainPage(
        key: _mainPageKey,
        loadPublishedPromos: widget.authGateway is FirebaseAuthGateway,
        user: widget.user,
        userRole: widget.userRole,
        onNavigateToHome: () => setState(() => _currentIndex = 0),
        onNavigateToSearch: () => setState(() => _currentIndex = 1),
        onNavigateToCategories: () => setState(() => _currentIndex = 1),
        onNavigateToFavorites: () => setState(() => _currentIndex = 2),
        onNavigateToProfile: () => setState(() => _currentIndex = 4),
        onNavigateToOffers: () => setState(() => _currentIndex = 3),
        onNavigateToStorefront: _isMerchant
            ? () => setState(() => _currentIndex = 2)
            : null,
      ),
      SearchExplorePage(
        initialCategory: widget.initialSearchCategory,
        loadPublishedProducts: widget.authGateway is FirebaseAuthGateway,
        onOpenMenu: _openSharedSideMenu,
        onBackToHome: () => setState(() => _currentIndex = 0),
        onNavigateToFavorites: () => setState(() => _currentIndex = 2),
        onNavigateToProfile: () => setState(() => _currentIndex = 4),
      ),
      if (_isMerchant)
        StorefrontPreviewPage(
          ownerUid: widget.user?.uid ?? '',
          accountName: merchantName,
          repository: widget.storeRepository,
          embeddedInTab: true,
          onOpenMenu: _openSharedSideMenu,
        )
      else
        const FavoritesPage(),
      CartPage(
        embeddedInTab: true,
        onOpenMenu: _openSharedSideMenu,
        onExploreProducts: () => setState(() => _currentIndex = 1),
      ),
      ProfilePage(
        authGateway: widget.authGateway,
        user: widget.user,
        userRole: widget.userRole,
        onOpenMenu: _openSharedSideMenu,
      ),
    ];
  }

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
    final scaffoldBg = isDark ? AppColors.darkBg : AppColors.iceBackground;

    return Scaffold(
      extendBody: false,
      backgroundColor: scaffoldBg,
      body: _SmoothTabView(index: _currentIndex, children: _buildPages()),
      bottomNavigationBar: SafeArea(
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
                    selectedIndex: _currentIndex,
                    animationDuration: const Duration(milliseconds: 280),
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
                      if (_isMerchant)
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
                        icon: _CartNavIcon(
                          icon: Icons.shopping_cart_outlined,
                          count: cartCount,
                        ),
                        selectedIcon: _CartNavIcon(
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
      ),
    );
  }
}

class _SmoothTabView extends StatefulWidget {
  const _SmoothTabView({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_SmoothTabView> createState() => _SmoothTabViewState();
}

class _SmoothTabViewState extends State<_SmoothTabView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;
  late final Animation<double> _fadeOut;
  late final Animation<Offset> _slideIn;
  int? _exitingIndex;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1.0,
    );
    _fadeIn = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _fadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _slideIn = Tween<Offset>(
      begin: const Offset(0, 0.014),
      end: Offset.zero,
    ).animate(_fadeIn);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && _exitingIndex != null) {
        setState(() => _exitingIndex = null);
      }
    });
  }

  @override
  void didUpdateWidget(covariant _SmoothTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _exitingIndex = oldWidget.index;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _buildTabChild(i, widget.children[i]),
      ],
    );
  }

  Widget _buildTabChild(int i, Widget child) {
    final isActive = i == widget.index;
    final isExiting = i == _exitingIndex && !isActive;
    final isVisible = isActive || isExiting;

    Widget content = child;
    if (isActive && _exitingIndex != null) {
      content = FadeTransition(
        opacity: _fadeIn,
        child: SlideTransition(position: _slideIn, child: child),
      );
    } else if (isExiting) {
      content = FadeTransition(opacity: _fadeOut, child: child);
    }

    return Offstage(
      offstage: !isVisible,
      child: TickerMode(
        enabled: isActive,
        child: IgnorePointer(ignoring: !isActive, child: content),
      ),
    );
  }
}

class _CartNavIcon extends StatelessWidget {
  const _CartNavIcon({required this.icon, required this.count});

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
