import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../cart/data/cart_manager.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../../product_search/domain/entities/store_profile.dart';
import '../../../product_search/presentation/pages/product_detail_page.dart';
import '../../../product_search/presentation/pages/store_profile_page.dart';
import '../../../product_search/presentation/widgets/etem_top_bar.dart';
import '../../../product_search/presentation/widgets/store_card_visual.dart';
import '../../data/datasources/curated_campaign_products.dart';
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

  static final _nonWordRegex = RegExp(r'[^a-z0-9à-ÿ]+');

  List<Product> get _allCampaignProducts {
    final ids = {
      ...widget.campaign.participantProductIds,
      ...widget.campaign.featuredProductIds,
    };
    final publishedProducts = widget.products.where(
      (product) => product.ownerUid.trim().isNotEmpty,
    );
    final liveProducts = ids.isEmpty
        ? publishedProducts.toList()
        : publishedProducts
              .where((product) => ids.contains(product.id))
              .toList();

    // Garante produtos temáticos da Consciência Negra (Zumbi dos Palmares,
    // André Rebouças, Dandara, etc.) organizados por loja quando ainda não
    // estiverem publicados no Firestore, evitando duplicar itens já criados
    // pelas contas reais das lojas (ex.: Raízes Afro Moda).
    final seenIds = liveProducts.map((p) => p.id).toSet();
    final seenNameStore = liveProducts
        .map(
          (p) =>
              '${p.name.trim().toLowerCase()}|${p.store.trim().toLowerCase()}',
        )
        .toSet();
    final merged = <Product>[
      ...liveProducts,
      for (final curated in CuratedCampaignProducts.conscienciaNegraProducts)
        if (!seenIds.contains(curated.id) &&
            !seenNameStore.contains(
              '${curated.name.trim().toLowerCase()}|${curated.store.trim().toLowerCase()}',
            ))
          curated,
    ];
    return merged;
  }

  bool _matchesAnyKeyword(String text, List<String> keywords) {
    final lower = text.toLowerCase();
    final tokens = lower
        .split(_nonWordRegex)
        .where((token) => token.isNotEmpty)
        .toList();
    for (final keyword in keywords) {
      final kw = keyword.toLowerCase();
      if (kw.contains(' ')) {
        if (lower.contains(kw)) return true;
      } else if (tokens.any((token) => token.startsWith(kw))) {
        return true;
      }
    }
    return false;
  }

  bool _matchesCategory(Product product, _CampaignCategory category) {
    final normalizedCat = product.category.toLowerCase().trim();
    // 1. Se a categoria do produto identifica diretamente uma das 5 categorias
    // da campanha, respeita essa classificação estritamente.
    for (final candidate in _categories) {
      if (normalizedCat == candidate.title.toLowerCase() ||
          _matchesAnyKeyword(normalizedCat, candidate.keywords)) {
        return candidate.title == category.title;
      }
    }
    // 2. Fallback por palavra inteira/início de palavra apenas em categoria e
    // nome (nunca substring solta na descrição, evitando "bolo" em "símbolo").
    return _matchesAnyKeyword(
      '$normalizedCat ${product.name}',
      category.keywords,
    );
  }

  List<Product> get _products {
    final campaignProducts = _allCampaignProducts;
    final selectedCategory = _selectedCategory;
    if (selectedCategory == null) return campaignProducts;

    final category = _categories.firstWhere(
      (item) => item.title == selectedCategory,
    );
    return campaignProducts
        .where((product) => _matchesCategory(product, category))
        .toList();
  }

  List<StoreProfile> get _stores {
    return StoreProfile.fromProducts(_allCampaignProducts);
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
                padding: const EdgeInsets.only(bottom: 24),
                child: ResponsiveContentContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      _buildHeroBanner(stores.length, _products.length, palette),
                      const SizedBox(height: 14),
                      _buildCategoryTiles(
                        screenWidth.clamp(0.0, 1180.0).toDouble(),
                        palette,
                      ),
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
                        title: 'Produtos em Destaque & Homenagens',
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
            ),
          ],
        ),
      ),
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
                    baseColor: palette.bannerTextColor,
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
                      color: palette.bannerTextColor.withValues(alpha: 0.92),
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 1040
              ? 3
              : constraints.maxWidth >= 640
              ? 2
              : 1;
          if (columns == 1) {
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _HistoricalProductCard(
                product: products[index],
                campaign: widget.campaign,
                palette: palette,
              ),
            );
          }
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: 342,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) => _HistoricalProductCard(
              product: products[index],
              campaign: widget.campaign,
              palette: palette,
              compactGrid: true,
            ),
          );
        },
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
}

/// Card editorial para produtos da campanha Consciência Negra, destacando a
/// loja responsável e um resumo educativo sobre a personalidade homenageada.
class _HistoricalProductCard extends StatelessWidget {
  const _HistoricalProductCard({
    required this.product,
    required this.campaign,
    required this.palette,
    this.compactGrid = false,
  });

  final Product product;
  final Campaign campaign;
  final CampaignVisualPalette palette;
  final bool compactGrid;

  Widget _buildImage() {
    final url = product.imageUrl.trim();
    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackImage(),
      );
    }
    if (url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackImage(),
      );
    }
    return _fallbackImage();
  }

  Widget _fallbackImage() => Container(
    color: palette.subtleBg,
    alignment: Alignment.center,
    child: Icon(
      Icons.checkroom_rounded,
      color: palette.accentOnSurface,
      size: 34,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final tribute = CuratedCampaignProducts.tributeFor(product);
    final isDark = palette.isDark;

    return Material(
      color: palette.surfaceBg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ProductDetailPage(
                product: product,
                campaign: campaign,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.borderColor),
            boxShadow: isDark
                ? const []
                : const [
                    BoxShadow(
                      color: Color(0x0A073B3A),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Identificação clara da loja responsável pelo produto
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: palette.subtleBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: palette.borderColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.storefront_rounded,
                          size: 13,
                          color: palette.accentOnSurface,
                        ),
                        const SizedBox(width: 5),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 165),
                          child: Text(
                            product.store,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: palette.titleColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (product.discount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '-${product.discount}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              // Imagem + Nome + Preço
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      width: compactGrid ? 88 : 96,
                      height: compactGrid ? 96 : 104,
                      child: _buildImage(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.titleColor,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${product.neighborhood} · ${product.city}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.mutedColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (product.oldPrice.isNotEmpty)
                          Text(
                            product.oldPrice,
                            style: TextStyle(
                              color: palette.mutedColor,
                              fontSize: 11,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                product.price,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: palette.accentOnSurface,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                CartManager.instance.addProduct(product);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${product.name} adicionado ao carrinho!',
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: AppColors.primaryGreen,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGreen,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.add_shopping_cart_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              // Bloco educativo com resumo histórico da personalidade homenageada
              if (tribute != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: palette.calloutGradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: palette.calloutBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.auto_stories_rounded,
                            size: 13.5,
                            color: palette.calloutSubtitleColor,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'Quem foi ${tribute.personName} (${tribute.period})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.calloutTitleColor,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tribute.summary,
                        maxLines: compactGrid ? 4 : 5,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.calloutTitleColor.withValues(
                            alpha: 0.90,
                          ),
                          fontSize: 11.5,
                          height: 1.32,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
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
