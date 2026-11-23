import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../campaigns/data/datasources/campaigns_store.dart';
import '../../../campaigns/data/datasources/prebuilt_seasonal_campaigns.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../campaigns/presentation/pages/campaign_page.dart';
import '../../../campaigns/presentation/widgets/campaign_hero_banner.dart';
import '../../../campaigns/presentation/widgets/seasonal_campaigns_section.dart';
import '../../domain/entities/product.dart';
import '../../../profile/data/repositories/store_repository.dart';
import 'product_detail_page.dart';
import '../widgets/etem_drawer.dart';
import '../widgets/etem_top_bar.dart';
import '../widgets/featured_offers_section.dart';
import '../widgets/location_filter_sheet.dart';
import '../widgets/nearby_stores_carousel.dart';

class MainPage extends StatefulWidget {
  const MainPage({
    super.key,
    this.loadPublishedPromos = false,
    this.onNavigateToSearch,
    this.onNavigateToFavorites,
    this.onNavigateToProfile,
    this.onNavigateToOffers,
  });

  final bool loadPublishedPromos;
  final VoidCallback? onNavigateToSearch;
  final VoidCallback? onNavigateToFavorites;
  final VoidCallback? onNavigateToProfile;
  final VoidCallback? onNavigateToOffers;

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _nearbyStoresKey = GlobalKey();
  final GlobalKey _featuredOffersKey = GlobalKey();
  final PageController _heroPageController = PageController();
  final _cityController = TextEditingController(text: 'Feira de Santana - BA');
  final _postalCodeController = TextEditingController();

  int _heroPage = 0;
  Stream<List<Product>>? _publishedProductsStream;

  @override
  void initState() {
    super.initState();
    if (widget.loadPublishedPromos) {
      _publishedProductsStream = StoreRepository().watchPublishedProducts();
    }
  }

  void _openLocationRadiusPicker() {
    final options = [
      'Feira de Santana - BA',
      'Centro • 2 km',
      'Centro • 5 km',
      'Toda a cidade',
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Raio de busca local',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.darkTeal,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Mostrando lojas e preços próximos a você',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              ...options.map(
                (opt) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.location_on_rounded,
                    color: _cityController.text == opt
                        ? AppColors.primaryGreen
                        : AppColors.textMuted,
                  ),
                  title: Text(
                    opt,
                    style: TextStyle(
                      fontWeight: _cityController.text == opt
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: AppColors.darkTeal,
                    ),
                  ),
                  trailing: _cityController.text == opt
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.primaryGreen,
                        )
                      : null,
                  onTap: () {
                    setState(() => _cityController.text = opt);
                    Navigator.pop(ctx);
                  },
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _openAdvancedLocationFilters();
                  },
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: const Text('Filtro detalhado por cidade/CEP'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.darkTeal,
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openAdvancedLocationFilters() async {
    await showLocationFilterSheet(
      context: context,
      cityController: _cityController,
      postalCodeController: _postalCodeController,
    );
    if (mounted) setState(() {});
  }

  void _scrollToSection(GlobalKey key) {
    final targetContext = key.currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
      alignment: 0.04,
    );
  }

  Widget _buildNearbyStoresSection() {
    final stream = _publishedProductsStream;
    if (stream == null) return _buildNearbyStoresCarousel(const []);

    return StreamBuilder<List<Product>>(
      key: _nearbyStoresKey,
      stream: stream,
      builder: (context, snapshot) {
        final products = snapshot.hasData
            ? _productsInSelectedRegion(snapshot.data!)
            : const <Product>[];
        return _buildNearbyStoresCarousel(products);
      },
    );
  }

  NearbyStoresCarousel _buildNearbyStoresCarousel(List<Product> products) =>
      NearbyStoresCarousel(
        products: products,
        city: _cityController.text,
        onMapTap: _openAdvancedLocationFilters,
      );

  Widget _buildFeaturedOffersSection() {
    final stream = _publishedProductsStream;
    if (stream == null) {
      return FeaturedOffersSection(
        products: const [],
        onTapProduct: _onProductTapped,
        onTapViewAll: widget.onNavigateToSearch,
      );
    }

    return StreamBuilder<List<Product>>(
      stream: stream,
      builder: (context, snapshot) => FeaturedOffersSection(
        products: snapshot.hasData
            ? _productsInSelectedRegion(snapshot.data!)
            : const [],
        onTapProduct: _onProductTapped,
        onTapViewAll: widget.onNavigateToSearch,
      ),
    );
  }

  List<Product> _productsInSelectedRegion(Iterable<Product> products) {
    final selection = _cityController.text.trim().toLowerCase();
    if (selection.isEmpty || selection.contains('toda')) {
      return products
          .where((product) => product.ownerUid.trim().isNotEmpty)
          .toList();
    }

    final region = selection.split('•').first.trim();
    final cityOrNeighborhood = region.split(' - ').first.trim();
    final radiusMatch = RegExp(r'(\d+(?:[.,]\d+)?)\s*km').firstMatch(selection);
    final radius = radiusMatch == null
        ? null
        : double.tryParse(radiusMatch.group(1)!.replaceAll(',', '.'));

    return products.where((product) {
      if (product.ownerUid.trim().isEmpty) return false;
      final city = product.city.trim().toLowerCase();
      final neighborhood = product.neighborhood.trim().toLowerCase();
      final matchesRegion =
          city.contains(cityOrNeighborhood) ||
          cityOrNeighborhood.contains(city) ||
          neighborhood.contains(cityOrNeighborhood);
      final matchesRadius =
          radius == null ||
          (product.hasDistance && product.distanceInKm <= radius);
      return matchesRegion && matchesRadius;
    }).toList();
  }

  void _onProductTapped(Product product) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProductDetailPage(product: product)),
    );
  }

  void _openCampaignPage(Campaign campaign) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CampaignPage(
          campaign: campaign,
          onOpenMenu: () async {
            await Navigator.of(context).maybePop();
            _openSideMenu();
          },
          onSelectLocation: _openAdvancedLocationFilters,
          onNavigateToSearch: widget.onNavigateToSearch,
          onNavigateToFavorites: widget.onNavigateToFavorites,
          onNavigateToOffers: widget.onNavigateToOffers,
          onNavigateToProfile: widget.onNavigateToProfile,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _heroPageController.dispose();
    _cityController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  void _openSideMenu() {
    abrirMenuEtem(
      context,
      sponsoredAd: null,
      onNavigateToAccount: widget.onNavigateToProfile,
      onNavigateToComparisons: widget.onNavigateToFavorites,
      onNavigateToStores: () => _scrollToSection(_nearbyStoresKey),
      onNavigateToAlerts: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Você tem 3 alertas de queda de preço ativos.'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            backgroundColor: AppColors.darkTeal,
          ),
        );
      },
      onNavigateToSupport: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Central de suporte e ajuda do eTem!'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            backgroundColor: AppColors.darkTeal,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: isDark ? const Color(0xFF051F20) : Colors.white,
      drawer: EtemSideMenu(
        sponsoredAd: null,
        onNavigateToAccount: widget.onNavigateToProfile,
        onNavigateToComparisons: widget.onNavigateToFavorites,
        onNavigateToStores: () => _scrollToSection(_nearbyStoresKey),
        onNavigateToAlerts: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Você tem 3 alertas de queda de preço ativos.',
              ),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              backgroundColor: AppColors.darkTeal,
            ),
          );
        },
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.only(bottom: 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Top Bar com Hambúrguer, Logo eT eTem, Localização e Carrinho com Badge
              EtemTopBar(
                onOpenMenu: _openSideMenu,
                locationLabel: _cityController.text.isEmpty
                    ? 'Feira de Santana - BA'
                    : _cityController.text,
                onSelectLocation: _openLocationRadiusPicker,
                compareCount: 0,
                cartCount: 0,
                onTapCompare: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Adicione produtos para comparar preços.',
                      ),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      backgroundColor: AppColors.darkTeal,
                    ),
                  );
                },
                onTapCart: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Seu carrinho ainda está vazio.'),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      backgroundColor: AppColors.darkTeal,
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),

              // Busca e filtros em linha, como ponto principal de descoberta.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Material(
                        color: isDark
                            ? const Color(0xFF0C2E31)
                            : const Color(0xFFF4F8F6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                          side: BorderSide(
                            color: isDark
                                ? const Color(0xFF1A474B)
                                : const Color(0xFFDCECE5),
                          ),
                        ),
                        child: InkWell(
                          onTap: widget.onNavigateToSearch,
                          borderRadius: BorderRadius.circular(30),
                          child: SizedBox(
                            height: 54,
                            child: Row(
                              children: [
                                const SizedBox(width: 17),
                                Icon(
                                  Icons.search_rounded,
                                  color: isDark
                                      ? const Color(0xFF00E699)
                                      : AppColors.primaryGreen,
                                  size: 24,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Buscar produtos, lojas ou categorias...',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: isDark
                                          ? const Color(0xFF9BB8B8)
                                          : const Color(0xFF64748B),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Material(
                      color: isDark
                          ? const Color(0xFF0F383B)
                          : const Color(0xFFE6F7F0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isDark
                              ? const Color(0xFF1B4E52)
                              : const Color(0xFFCDEEE0),
                        ),
                      ),
                      child: InkWell(
                        onTap: _openAdvancedLocationFilters,
                        borderRadius: BorderRadius.circular(20),
                        child: SizedBox(
                          width: 54,
                          height: 54,
                          child: Icon(
                            Icons.tune_rounded,
                            color: isDark
                                ? const Color(0xFF00E699)
                                : const Color(0xFF07845E),
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(
                height: MediaQuery.sizeOf(context).width < 360 ? 12 : 16,
              ),

              _HomeQuickActions(
                onNearbyStores: () => _scrollToSection(_nearbyStoresKey),
                onComparePrices: () => _scrollToSection(_featuredOffersKey),
                onSpecialOffers: () {
                  if (widget.onNavigateToOffers != null) {
                    widget.onNavigateToOffers!();
                  } else {
                    _scrollToSection(_featuredOffersKey);
                  }
                },
                onCategories: widget.onNavigateToSearch,
                onFavorites: widget.onNavigateToFavorites,
              ),

              SizedBox(
                height: MediaQuery.sizeOf(context).width < 360 ? 12 : 18,
              ),

              // Campanhas em destaque em carrossel horizontal.
              ValueListenableBuilder<List<Campaign>>(
                valueListenable: CampaignsStore.campaignsNotifier,
                builder: (context, campaigns, _) {
                  final active = campaigns.where((c) => c.isActive).toList()
                    ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
                  final slides = active.isEmpty
                      ? [PrebuiltSeasonalCampaigns.conscienciaNegra]
                      : active;
                  if (_heroPage >= slides.length) _heroPage = 0;

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final availableWidth = constraints.maxWidth;
                      final bannerWidth = (availableWidth - 32)
                          .clamp(0.0, availableWidth)
                          .toDouble();
                      final bannerHeight = campaignHeroBannerHeight(
                        context,
                        availableWidth: bannerWidth,
                      );

                      return SizedBox(
                        height: bannerHeight,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: PageView.builder(
                            controller: _heroPageController,
                            itemCount: slides.length,
                            onPageChanged: (index) =>
                                setState(() => _heroPage = index),
                            itemBuilder: (context, index) {
                              final campaign = slides[index];
                              return CampaignHeroBannerCard(
                                campaign: campaign,
                                pageCount: slides.length,
                                pageIndex: index,
                                onTapExplore: () => _openCampaignPage(campaign),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  );
                },
              ),

              SizedBox(
                height: MediaQuery.sizeOf(context).width < 360 ? 14 : 20,
              ),

              // Temporadas sazonais editáveis.
              SeasonalCampaignsSection(
                showAdminManageButton: false,
                onTapCampaign: _openCampaignPage,
                onTapViewAll: () =>
                    _openCampaignPage(PrebuiltSeasonalCampaigns.verao),
              ),

              SizedBox(
                height: MediaQuery.sizeOf(context).width < 360 ? 14 : 20,
              ),

              _buildNearbyStoresSection(),

              const SizedBox(height: 22),

              // Mantém a descoberta de produtos e a comparação de ofertas.
              KeyedSubtree(
                key: _featuredOffersKey,
                child: _buildFeaturedOffersSection(),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeQuickActions extends StatelessWidget {
  const _HomeQuickActions({
    required this.onNearbyStores,
    required this.onComparePrices,
    required this.onSpecialOffers,
    required this.onCategories,
    required this.onFavorites,
  });

  final VoidCallback onNearbyStores;
  final VoidCallback onComparePrices;
  final VoidCallback? onSpecialOffers;
  final VoidCallback? onCategories;
  final VoidCallback? onFavorites;

  static const _items = [
    (Icons.location_on_rounded, 'Lojas\npróximas'),
    (Icons.sell_outlined, 'Comparar\npreços'),
    (Icons.workspace_premium_rounded, 'Ofertas\nespeciais'),
    (Icons.storefront_rounded, 'Categorias'),
    (Icons.favorite_border_rounded, 'Favoritos'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompact = MediaQuery.sizeOf(context).width < 360;
    final tileHeight = isCompact ? 78.0 : 98.0;
    final iconSize = isCompact ? 35.0 : 42.0;

    final callbacks = [
      onNearbyStores,
      onComparePrices,
      onSpecialOffers,
      onCategories,
      onFavorites,
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 13),
      child: Row(
        children: List.generate(_items.length, (index) {
          final item = _items[index];
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Material(
                color: isDark
                    ? const Color(0xFF0C2E31)
                    : const Color(0xFFF5F9F8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isDark
                        ? const Color(0xFF1A474B)
                        : const Color(0xFFE5F0EC),
                  ),
                ),
                child: InkWell(
                  onTap: callbacks[index],
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    height: tileHeight,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: iconSize,
                          height: iconSize,
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF123F43)
                                : const Color(0xFFE0F6EC),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            item.$1,
                            color: isDark
                                ? const Color(0xFF00E699)
                                : const Color(0xFF07845E),
                            size: isCompact ? 21 : 25,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          item.$2,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isDark
                                ? const Color(0xFFEBF7F6)
                                : AppColors.darkTeal,
                            fontSize: isCompact ? 9.5 : 10.5,
                            height: 1.12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
