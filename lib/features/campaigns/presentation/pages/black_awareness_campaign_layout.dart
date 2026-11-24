import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../product_search/domain/entities/product.dart';
import '../../../product_search/domain/entities/store_profile.dart';
import '../../../product_search/presentation/pages/store_profile_page.dart';
import '../../../product_search/presentation/widgets/etem_top_bar.dart';
import '../../../product_search/presentation/widgets/product_card.dart';
import '../../../product_search/presentation/widgets/store_card_visual.dart';
import '../../domain/entities/campaign.dart';
import '../widgets/campaign_visual_style.dart';

class BlackAwarenessCampaignLayout extends StatefulWidget {
  const BlackAwarenessCampaignLayout({
    super.key,
    required this.campaign,
    required this.products,
    this.onOpenMenu,
    this.onSelectLocation,
    this.onNavigateToSearch,
    this.onNavigateToFavorites,
    this.onNavigateToOffers,
    this.onNavigateToProfile,
  });

  final Campaign campaign;
  final List<Product> products;
  final VoidCallback? onOpenMenu;
  final VoidCallback? onSelectLocation;
  final VoidCallback? onNavigateToSearch;
  final VoidCallback? onNavigateToFavorites;
  final VoidCallback? onNavigateToOffers;
  final VoidCallback? onNavigateToProfile;

  @override
  State<BlackAwarenessCampaignLayout> createState() =>
      _BlackAwarenessCampaignLayoutState();
}

class _BlackAwarenessCampaignLayoutState
    extends State<BlackAwarenessCampaignLayout> {
  final ScrollController _storeScrollController = ScrollController();
  final ScrollController _productScrollController = ScrollController();
  String? _selectedCategory;

  static const _categories = [
    _CampaignCategory(
      title: 'Moda e Estilo',
      icon: Icons.checkroom_rounded,
      keywords: ['moda', 'estilo', 'roup', 'calç', 'sapato', 'tênis', 'tenis'],
    ),
    _CampaignCategory(
      title: 'Alimentação',
      icon: Icons.restaurant_menu_rounded,
      keywords: ['aliment', 'comida', 'doce', 'padaria', 'bolo', 'bebida'],
    ),
    _CampaignCategory(
      title: 'Beleza Afro',
      icon: Icons.spa_rounded,
      keywords: ['beleza', 'afro', 'cabelo', 'cosm', 'maqui', 'trança'],
    ),
    _CampaignCategory(
      title: 'Acessórios',
      icon: Icons.diamond_rounded,
      keywords: ['acess', 'biju', 'brinco', 'colar', 'bolsa', 'pulseira'],
    ),
    _CampaignCategory(
      title: 'Artesanato',
      icon: Icons.palette_rounded,
      keywords: ['artesan', 'cultura', 'feito à mão', 'feito a mão', 'arte'],
    ),
  ];

  @override
  void dispose() {
    _storeScrollController.dispose();
    _productScrollController.dispose();
    super.dispose();
  }

  List<Product> get _products {
    final ids = {
      ...widget.campaign.participantProductIds,
      ...widget.campaign.featuredProductIds,
    };
    final publishedProducts = widget.products.where(
      (product) => product.ownerUid.trim().isNotEmpty,
    );
    final campaignProducts = ids.isEmpty
        ? publishedProducts.toList()
        : publishedProducts
              .where((product) => ids.contains(product.id))
              .toList();
    final selectedCategory = _selectedCategory;
    if (selectedCategory == null) return campaignProducts;

    final category = _categories.firstWhere(
      (item) => item.title == selectedCategory,
    );
    return campaignProducts.where((product) {
      final searchable =
          '${product.name} ${product.category} ${product.description}'
              .toLowerCase();
      return category.keywords.any(searchable.contains);
    }).toList();
  }

  List<StoreProfile> get _stores {
    final ids = {
      ...widget.campaign.participantProductIds,
      ...widget.campaign.featuredProductIds,
    };
    final publishedProducts = widget.products.where(
      (product) => product.ownerUid.trim().isNotEmpty,
    );
    final campaignProducts = ids.isEmpty
        ? publishedProducts.toList()
        : publishedProducts
              .where((product) => ids.contains(product.id))
              .toList();
    return StoreProfile.fromProducts(campaignProducts);
  }

  Future<void> _scrollToEnd(ScrollController controller) async {
    if (!controller.hasClients) return;
    await controller.animateTo(
      controller.position.maxScrollExtent,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _navigate(VoidCallback? callback) async {
    await Navigator.of(context).maybePop();
    callback?.call();
  }

  @override
  Widget build(BuildContext context) {
    final campaignProducts = _products;
    final stores = _stores;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final palette = CampaignVisualPalette.resolve(
      widget.campaign,
      Theme.of(context).brightness,
    );

    return Scaffold(
      backgroundColor: palette.scaffoldBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            EtemTopBar(
              onOpenMenu: widget.onOpenMenu ?? () => _navigate(null),
              locationLabel: 'Feira de Santana - BA',
              onSelectLocation: widget.onSelectLocation ?? () {},
              compareCount: 0,
              onTapCompare: () {},
            ),
            _buildSearchBar(palette),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    _buildHeroBanner(stores.length, _products.length, palette),
                    const SizedBox(height: 14),
                    _buildCategoryTiles(screenWidth, palette),
                    const SizedBox(height: 16),
                    _buildCallout(palette),
                    const SizedBox(height: 20),
                    _buildSectionHeader(
                      icon: Icons.storefront_rounded,
                      title: 'Lojas Participantes',
                      count: stores.length,
                      palette: palette,
                      onViewAll: () => _scrollToEnd(_storeScrollController),
                    ),
                    const SizedBox(height: 10),
                    _buildStoreCarousel(stores, palette),
                    const SizedBox(height: 22),
                    _buildSectionHeader(
                      icon: Icons.sell_rounded,
                      title: 'Produtos em Destaque',
                      count: _products.length,
                      palette: palette,
                      onViewAll: () => _scrollToEnd(_productScrollController),
                    ),
                    const SizedBox(height: 10),
                    _buildProductCarousel(campaignProducts, palette),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(palette),
    );
  }

  Widget _buildSearchBar(CampaignVisualPalette palette) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: palette.subtleBg,
              borderRadius: BorderRadius.circular(30),
              child: InkWell(
                onTap: () => _navigate(widget.onNavigateToSearch),
                borderRadius: BorderRadius.circular(30),
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: palette.borderColor),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 16),
                      Icon(Icons.search_rounded, color: palette.accentOnSurface),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Buscar produtos, lojas ou categorias...',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.mutedColor,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: palette.accentOnSurface.withValues(
              alpha: palette.isDark ? 0.16 : 0.12,
            ),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: widget.onSelectLocation,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: palette.borderColor),
                ),
                child: Icon(Icons.tune_rounded, color: palette.accentOnSurface),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBanner(
    int storeCount,
    int productCount,
    CampaignVisualPalette palette,
  ) {
    final width = MediaQuery.sizeOf(context).width - 32;
    final height = (width / 2.12).clamp(210.0, 430.0).toDouble();

    return Container(
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: palette.bannerGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A073B3A),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _buildBannerImage(palette),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  palette.bannerGradient.first.withValues(alpha: 0.94),
                  palette.bannerGradient[1].withValues(alpha: 0.72),
                  palette.bannerGradient.last.withValues(alpha: 0.14),
                  Colors.transparent,
                ],
                stops: const [0, 0.36, 0.54, 0.70],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: palette.badgeBg.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              widget.campaign.tag.toLowerCase().contains(
                                    'temporada',
                                  )
                                  ? Icons.calendar_today_rounded
                                  : widget.campaign.iconData,
                              color: palette.badgeText,
                              size: 12,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                widget.campaign.tag.trim().isEmpty
                                    ? 'Temporada Especial'
                                    : widget.campaign.tag,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: palette.badgeText,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildEndDateBadge(
                      widget.campaign.endDate ??
                          DateTime(DateTime.now().year, 11, 30),
                      palette,
                    ),
                  ],
                ),
                const Spacer(),
                SizedBox(
                  width: width * 0.48,
                  child: CampaignStyledHeadline(
                    text: widget.campaign.title,
                    highlightColor: palette.headlineAccent,
                    baseFontSize: 17.5,
                    accentFontSize: 22.0,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: width * 0.48,
                  child: Text(
                    widget.campaign.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 11,
                      height: 1.22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _buildHeroMetric(
                      Icons.storefront_rounded,
                      '$storeCount lojas',
                    ),
                    Container(
                      height: 22,
                      width: 1,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      color: Colors.white70,
                    ),
                    _buildHeroMetric(
                      Icons.sell_rounded,
                      '$productCount ofertas',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerImage(CampaignVisualPalette palette) {
    final imageData = widget.campaign.bannerImageData;
    if (imageData != null && imageData.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(imageData),
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
          errorBuilder: (_, _, _) => _bannerFallback(palette),
        );
      } catch (_) {
        return _bannerFallback(palette);
      }
    }

    final imageUrl = resolveCampaignBannerSource(widget.campaign);
    if (imageUrl.startsWith('assets/') ||
        (widget.campaign.useBannerImage && imageUrl.isNotEmpty)) {
      return buildCampaignSourceImage(
        imageUrl,
        fit: BoxFit.cover,
        alignment: Alignment.centerRight,
        fallbackBuilder: (_) => _bannerFallback(palette),
      );
    }
    return _bannerFallback(palette);
  }

  Widget _bannerFallback(CampaignVisualPalette palette) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [palette.bannerGradient.first, palette.headlineAccent],
        begin: Alignment.centerLeft,
        end: Alignment.bottomRight,
      ),
    ),
  );

  Widget _buildEndDateBadge(DateTime date, CampaignVisualPalette palette) {
    const months = [
      'jan',
      'fev',
      'mar',
      'abr',
      'mai',
      'jun',
      'jul',
      'ago',
      'set',
      'out',
      'nov',
      'dez',
    ];
    final badgeSurface = palette.isDark
        ? palette.surfaceBg.withValues(alpha: 0.94)
        : Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: badgeSurface,
        borderRadius: BorderRadius.circular(20),
        border: palette.isDark ? Border.all(color: palette.borderColor) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.calendar_month_rounded,
            size: 15,
            color: palette.titleColor,
          ),
          const SizedBox(width: 4),
          Text(
            'Até ${date.day} ${months[date.month - 1]}',
            style: TextStyle(
              color: palette.titleColor,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroMetric(IconData icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: Colors.white, size: 17),
      const SizedBox(width: 5),
      Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );

  Widget _buildCategoryTiles(double screenWidth, CampaignVisualPalette palette) {
    final itemWidth = ((screenWidth - 56) / 5).clamp(118.0, 160.0).toDouble();
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final selected = _selectedCategory == category.title;
          return SizedBox(
            width: itemWidth,
            child: Material(
              color: selected
                  ? palette.accentOnSurface.withValues(
                      alpha: palette.isDark ? 0.22 : 0.14,
                    )
                  : palette.surfaceBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: selected
                      ? palette.accentOnSurface
                      : palette.borderColor,
                ),
              ),
              child: InkWell(
                onTap: () => setState(
                  () => _selectedCategory = selected ? null : category.title,
                ),
                borderRadius: BorderRadius.circular(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      category.icon,
                      size: 33,
                      color: palette.accentOnSurface,
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        category.title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.titleColor,
                          fontSize: 11.5,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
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
    );
  }

  Widget _buildCallout(CampaignVisualPalette palette) {
    final message = (widget.campaign.calloutMessage ?? '').trim().isNotEmpty
        ? widget.campaign.calloutMessage!.trim()
        : 'Consciência Negra é resistência, cultura e fortalecimento do nosso povo.';
    return Container(
      height: 112,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: palette.calloutGradient,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.calloutBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CampaignShapesBackdrop(
                shape: widget.campaign.effectiveVisualShape,
                primaryColor: palette.accentOnSurface,
                secondaryColor: palette.headlineAccent,
              ),
            ),
          ),
          const Positioned(
            left: 14,
            top: 14,
            bottom: 10,
            child: Center(child: Text('✊🏾', style: TextStyle(fontSize: 58))),
          ),
          Positioned(
            right: -20,
            top: -24,
            bottom: -24,
            child: Container(
              width: 66,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFFFFC928),
                    Color(0xFF0D8B54),
                    Color(0xFFE44D21),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(92, 16, 52, 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.calloutTitleColor,
                    fontSize: 14,
                    height: 1.15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Compre do comércio local e faça a diferença!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.calloutSubtitleColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required int count,
    required CampaignVisualPalette palette,
    required VoidCallback onViewAll,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: palette.accentOnSurface.withValues(
                alpha: palette.isDark ? 0.16 : 0.12,
              ),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: palette.accentOnSurface, size: 21),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.titleColor,
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
          ),
          TextButton(
            onPressed: onViewAll,
            style: TextButton.styleFrom(
              foregroundColor: palette.accentOnSurface,
              padding: const EdgeInsets.symmetric(horizontal: 3),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Ver todas',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
                Icon(Icons.chevron_right_rounded, size: 17),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreCarousel(
    List<StoreProfile> stores,
    CampaignVisualPalette palette,
  ) {
    if (stores.isEmpty) {
      return _buildEmptyMessage(
        'As lojas locais ainda não publicaram produtos para esta campanha.',
        palette,
      );
    }

    return SizedBox(
      height: 232,
      child: ListView.separated(
        controller: _storeScrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: stores.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) => _CampaignStoreCard(
          store: stores[index],
          palette: palette,
        ),
      ),
    );
  }

  Widget _buildProductCarousel(
    List<Product> products,
    CampaignVisualPalette palette,
  ) {
    if (products.isEmpty) {
      return _buildEmptyMessage(
        'Nenhum produto corresponde a esta categoria no momento.',
        palette,
      );
    }

    return SizedBox(
      height: 320,
      child: ListView.separated(
        controller: _productScrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: products.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) =>
            SizedBox(width: 224, child: ProductCard(product: products[index])),
      ),
    );
  }

  Widget _buildEmptyMessage(String message, CampaignVisualPalette palette) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surfaceBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.borderColor),
      ),
      child: Row(
        children: [
          Icon(
            Icons.store_mall_directory_outlined,
            color: palette.accentOnSurface,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: palette.mutedColor, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigationBar(CampaignVisualPalette palette) {
    return SafeArea(
      top: false,
      child: Container(
        height: 70,
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
        decoration: BoxDecoration(
          color: palette.surfaceBg,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: palette.borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: palette.isDark ? 0.35 : 0.08),
              blurRadius: 16,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            height: 70,
            backgroundColor: Colors.transparent,
            indicatorColor: Colors.transparent,
            elevation: 0,
            iconTheme: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return IconThemeData(
                color: selected
                    ? palette.accentOnSurface
                    : palette.mutedColor,
                size: 23,
              );
            }),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return TextStyle(
                color: selected
                    ? palette.accentOnSurface
                    : palette.mutedColor,
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              );
            }),
          ),
          child: NavigationBar(
            selectedIndex: 0,
            height: 70,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            indicatorColor: Colors.transparent,
            elevation: 0,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (index) {
              switch (index) {
                case 0:
                  _navigate(null);
                case 1:
                  _navigate(widget.onNavigateToSearch);
                case 2:
                  _navigate(widget.onNavigateToFavorites);
                case 3:
                  _navigate(widget.onNavigateToOffers);
                case 4:
                  _navigate(widget.onNavigateToProfile);
              }
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Início',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_rounded),
                label: 'Categorias',
              ),
              NavigationDestination(
                icon: Icon(Icons.favorite_border_rounded),
                label: 'Favoritos',
              ),
              NavigationDestination(
                icon: Icon(Icons.sell_outlined),
                label: 'Ofertas',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                label: 'Perfil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CampaignStoreCard extends StatelessWidget {
  const _CampaignStoreCard({required this.store, required this.palette});

  final StoreProfile store;
  final CampaignVisualPalette palette;

  @override
  Widget build(BuildContext context) {
    final hasStoreVisual =
        store.coverPhotoUrl.trim().isNotEmpty || store.logoUrl.trim().isNotEmpty;

    return Material(
      color: palette.surfaceBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => StoreProfilePage(store: store),
          ),
        ),
        child: SizedBox(
          width: 230,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 12,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (hasStoreVisual)
                      StoreCardVisual(store: store)
                    else
                      StorePlaceholderVisual(store: store, iconSize: 34),
                    if (store.hasDistance)
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xE6109A69),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            '${store.distanceInKm.toStringAsFixed(1).replaceAll('.', ',')} km',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 7,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            store.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.titleColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            store.categories.take(2).join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.mutedColor,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${store.products.length} produtos disponíveis',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.accentOnSurface,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CampaignCategory {
  const _CampaignCategory({
    required this.title,
    required this.icon,
    required this.keywords,
  });

  final String title;
  final IconData icon;
  final List<String> keywords;
}
