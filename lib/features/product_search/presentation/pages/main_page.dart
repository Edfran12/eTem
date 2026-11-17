import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../campaigns/data/datasources/campaigns_store.dart';
import '../../../campaigns/data/datasources/prebuilt_seasonal_campaigns.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../campaigns/presentation/pages/campaign_page.dart';
import '../../../campaigns/presentation/widgets/campaign_hero_banner.dart';
import '../../../campaigns/presentation/widgets/seasonal_campaigns_section.dart';
import '../../data/datasources/demo_products.dart';
import '../../data/datasources/promo_banner_settings_store.dart';
import '../../domain/entities/store_profile.dart';
import 'product_detail_page.dart';
import 'store_profile_page.dart';
import '../widgets/etem_drawer.dart';
import '../widgets/etem_masonry_grid.dart';
import '../widgets/etem_tabs_and_filter_bar.dart';
import '../widgets/etem_top_bar.dart';
import '../widgets/featured_offers_section.dart';
import '../widgets/location_filter_sheet.dart';
import '../widgets/promo_banner_data.dart';

class MainPage extends StatefulWidget {
  const MainPage({
    super.key,
    this.loadPublishedPromos = false,
    this.onNavigateToSearch,
    this.onNavigateToFavorites,
    this.onNavigateToProfile,
  });

  final bool loadPublishedPromos;
  final VoidCallback? onNavigateToSearch;
  final VoidCallback? onNavigateToFavorites;
  final VoidCallback? onNavigateToProfile;

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final _cityController = TextEditingController(text: 'Feira de Santana - BA');
  final _postalCodeController = TextEditingController();

  int _selectedTabIndex = 0;
  final List<String> _sortOptions = [
    'Menor preço',
    'Mais próximo',
    'Melhor avaliado',
  ];
  int _sortIndex = 0;

  String get _currentSortLabel => _sortOptions[_sortIndex];

  @override
  void initState() {
    super.initState();
    PromoBannerSettingsStore.settings.addListener(_onPromoSettingsChanged);
  }

  void _onPromoSettingsChanged() {
    if (mounted) setState(() {});
  }

  void _cycleSort() {
    setState(() {
      _sortIndex = (_sortIndex + 1) % _sortOptions.length;
    });
  }

  void _openLocationRadiusPicker() {
    final options = ['Feira de Santana - BA', 'Centro • 2 km', 'Centro • 5 km', 'Toda a cidade'];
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

  void _onProductTapped(String productName) {
    final search = productName.toLowerCase();
    final matched = demoProducts.firstWhere(
      (p) =>
          p.name.toLowerCase().contains(search) ||
          search.contains(p.name.toLowerCase()),
      orElse: () => demoProducts.first,
    );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProductDetailPage(product: matched)),
    );
  }

  @override
  void dispose() {
    PromoBannerSettingsStore.settings.removeListener(_onPromoSettingsChanged);
    _cityController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  void _openSideMenu() {
    abrirMenuEtem(
      context,
      sponsoredAd: _buildSponsoredAd(),
      onNavigateToAccount: widget.onNavigateToProfile,
      onNavigateToComparisons: widget.onNavigateToFavorites,
      onNavigateToStores: () {
        setState(() => _selectedTabIndex = 2);
      },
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

  EtemSponsoredAd _buildSponsoredAd() {
    final settings = PromoBannerSettingsStore.settings.value;
    final stores = StoreProfile.fromProducts(demoProducts);
    final bannerIds = settings.allBannerIds.toList()
      ..sort(
        (first, second) => settings
            .prioritySlotFor(first)
            .compareTo(settings.prioritySlotFor(second)),
      );

    for (final bannerId in bannerIds) {
      if (!settings.isScheduledActive(bannerId)) continue;

      final storeName = settings.clientStoreNameFor(bannerId).trim();
      if (storeName.isEmpty) continue;
      final matchingStores = stores
          .where((store) => store.name.toLowerCase() == storeName.toLowerCase())
          .toList();
      if (matchingStores.isEmpty) continue;

      final imageUrl = settings.imageUrlFor(bannerId);
      final imageData = settings.imageFor(bannerId);
      final storeLogoUrl = settings.storeLogoUrlFor(bannerId);
      final storeLogoData = settings.storeLogoFor(bannerId);

      final store = matchingStores.first;
      final configuredTitle = settings
          .titleFor(bannerId, _defaultPromoTitle(settings, bannerId))
          .trim();
      return EtemSponsoredAd(
        initials: _storeInitials(store.name),
        storeName: store.name,
        distance: '${store.distanceInKm.toStringAsFixed(1)} km',
        title: configuredTitle.isEmpty
            ? 'Ofertas incríveis para você!'
            : configuredTitle,
        offerText: settings.descriptionFor(
          bannerId,
          _defaultPromoDescription(settings, bannerId),
        ),
        actionLabel: settings.actionLabelFor(bannerId),
        storeLogoUrl: storeLogoUrl,
        storeLogoData: storeLogoData,
        imageUrl: imageUrl,
        imageData: imageData,
        onTap: () => _openSponsoredStore(store),
      );
    }

    final store = stores.first;
    return EtemSponsoredAd(
      initials: _storeInitials(store.name),
      storeName: store.name,
      distance: '${store.distanceInKm.toStringAsFixed(1)} km',
      title: 'Ofertas incríveis para você!',
      offerText: 'Tudo o que você precisa, em um só lugar.',
      onTap: () => _openSponsoredStore(store),
    );
  }

  String _defaultPromoTitle(PromoBannerSettings settings, String bannerId) {
    for (final banner in promoBannerItems) {
      if (banner.id == bannerId) return banner.title;
    }
    for (final banner in settings.customBanners) {
      if (banner.id == bannerId) return banner.title;
    }
    return 'Ofertas incríveis para você!';
  }

  String _defaultPromoDescription(
    PromoBannerSettings settings,
    String bannerId,
  ) {
    for (final banner in promoBannerItems) {
      if (banner.id == bannerId) return banner.description;
    }
    for (final banner in settings.customBanners) {
      if (banner.id == bannerId) return banner.description;
    }
    return 'Tudo o que você precisa, em um só lugar.';
  }

  String _storeInitials(String storeName) {
    return storeName
        .split(' ')
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
  }

  void _openSponsoredStore(StoreProfile store) {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => StoreProfilePage(store: store)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      drawer: EtemSideMenu(
        sponsoredAd: _buildSponsoredAd(),
        onNavigateToAccount: widget.onNavigateToProfile,
        onNavigateToComparisons: widget.onNavigateToFavorites,
        onNavigateToStores: () {
          setState(() => _selectedTabIndex = 2);
        },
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
          padding: const EdgeInsets.only(bottom: 28),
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
                compareCount: 2,
                cartCount: 2,
                onTapCompare: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Você tem 2 itens no seu carrinho de compras.',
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
                      content: const Text(
                        'Carrinho de compras: 2 itens prontos para retirada local.',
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

              const SizedBox(height: 6),

              // 2. Campo de Busca Estilo Cápsula
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onNavigateToSearch,
                    borderRadius: BorderRadius.circular(26),
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.search_rounded,
                            color: Color(0xFF0F5A56),
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Buscar produtos, lojas ou categorias...',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: Color(0xFF94A3B8),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // 3. Hero Banner (campanha ativa em destaque — imagem editável)
              ValueListenableBuilder<List<Campaign>>(
                valueListenable: CampaignsStore.campaignsNotifier,
                builder: (context, campaigns, _) {
                  final active = campaigns
                      .where((c) => c.isActive)
                      .toList()
                    ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
                  // Prioriza a campanha Consciência Negra quando ativa;
                  // senão usa a primeira campanha ativa por ordem de exibição.
                  final featured = active.firstWhere(
                    (c) => c.id == PrebuiltSeasonalCampaigns.conscienciaNegra.id,
                    orElse: () =>
                        active.isNotEmpty
                            ? active.first
                            : PrebuiltSeasonalCampaigns.conscienciaNegra,
                  );
                  return CampaignHeroBanner(
                    campaign: featured,
                    onTapExplore: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CampaignPage(campaign: featured),
                        ),
                      );
                    },
                  );
                },
              ),

              const SizedBox(height: 18),

              // 4. Seção "Explore as Temporadas" (Verão, Inverno, Natal)
              SeasonalCampaignsSection(
                onTapCampaign: (camp) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CampaignPage(campaign: camp),
                    ),
                  );
                },
                onTapViewAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CampaignPage(
                        campaign: PrebuiltSeasonalCampaigns.verao,
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 22),

              // 5. Seção "Ofertas em Destaque" (Fone Bluetooth & Smartwatch Esportivo)
              FeaturedOffersSection(
                onTapProduct: _onProductTapped,
                onTapViewAll: widget.onNavigateToSearch,
              ),

              const SizedBox(height: 24),

              // 6. Abas e Catálogo de Produtos do Marketplace
              EtemTabsAndFilterBar(
                selectedTabIndex: _selectedTabIndex,
                onTabSelected: (index) =>
                    setState(() => _selectedTabIndex = index),
                currentSortLabel: _currentSortLabel,
                onCycleSort: _cycleSort,
                onOpenFilters: _openLocationRadiusPicker,
              ),

              const SizedBox(height: 14),

              // 7. Grid de Produtos
              EtemMasonryGrid(onTapProduct: _onProductTapped),
            ],
          ),
        ),
      ),
    );
  }
}
