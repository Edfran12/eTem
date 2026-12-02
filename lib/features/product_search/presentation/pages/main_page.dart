import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../authentication/data/auth_gateway.dart';
import '../../../campaigns/data/datasources/campaigns_store.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../campaigns/presentation/pages/admin_season_review_page.dart';
import '../../../campaigns/presentation/pages/campaign_page.dart';
import '../../../campaigns/presentation/pages/merchant_seasons_page.dart';
import '../../../campaigns/presentation/pages/seasonal_campaigns_management_page.dart';
import '../../../campaigns/presentation/widgets/campaign_hero_banner.dart';
import '../../../campaigns/presentation/widgets/seasonal_campaigns_section.dart';
import '../../../cart/data/cart_manager.dart';
import '../../../cart/presentation/pages/cart_page.dart';
import '../../../chat/presentation/pages/conversations_list_page.dart';
import '../../../communication/presentation/pages/admin_announcements_page.dart';
import '../../../communication/presentation/pages/notifications_center_page.dart';
import '../../../comparisons/presentation/pages/saved_comparisons_page.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../../profile/data/repositories/store_reviews_store.dart';
import '../../../profile/domain/entities/store_account_profile.dart';
import '../../../profile/presentation/pages/admin_users_stores_page.dart';
import '../../../profile/presentation/pages/store_management_page.dart';
import '../../../profile/presentation/pages/storefront_preview_page.dart';
import '../../../profile/presentation/widgets/merchant_home_dashboard.dart';
import '../../../sponsors/domain/entities/sponsor.dart';
import '../../../sponsors/presentation/pages/admin_sponsors_page.dart';
import '../../../sponsors/presentation/pages/sponsor_profile_page.dart';
import '../../../suppliers/presentation/pages/admin_suppliers_page.dart';
import '../../../suppliers/presentation/pages/suppliers_catalog_page.dart';
import '../../data/datasources/demo_products.dart';
import '../../data/services/cep_location_service.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/store_profile.dart';
import 'product_detail_page.dart';
import 'search_explore_page.dart';
import 'store_profile_page.dart';
import '../widgets/etem_drawer.dart';
import '../widgets/etem_top_bar.dart';
import '../widgets/location_filter_sheet.dart';
import '../widgets/nearby_stores_carousel.dart';
import '../widgets/store_card_visual.dart';

class MainPage extends StatefulWidget {
  const MainPage({
    super.key,
    this.user,
    this.userRole = 'customer',
    this.loadPublishedPromos = false,
    this.onNavigateToHome,
    this.onNavigateToSearch,
    this.onNavigateToCategories,
    this.onNavigateToFavorites,
    this.onNavigateToProfile,
    this.onNavigateToOffers,
    this.onNavigateToStorefront,
  });

  final AuthenticatedUser? user;
  final String userRole;
  final bool loadPublishedPromos;
  final VoidCallback? onNavigateToHome;
  final VoidCallback? onNavigateToSearch;
  final VoidCallback? onNavigateToCategories;
  final VoidCallback? onNavigateToFavorites;
  final VoidCallback? onNavigateToProfile;
  final VoidCallback? onNavigateToOffers;
  final VoidCallback? onNavigateToStorefront;

  @override
  State<MainPage> createState() => MainPageState();
}

class MainPageState extends State<MainPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _nearbyStoresKey = GlobalKey();
  final PageController _heroPageController = PageController();
  late final TextEditingController _cityController;
  late final TextEditingController _postalCodeController;

  static const _heroAutoPlayInterval = Duration(seconds: 4);

  int _heroPage = 0;
  Timer? _heroAutoPlayTimer;
  Stream<List<Product>>? _publishedProductsStream;
  Stream<Map<String, StoreAccountProfile>>? _storeProfilesStream;

  @override
  void initState() {
    super.initState();
    final initialLoc = UserLocationStore.locationNotifier.value;
    _cityController = TextEditingController(
      text: initialLoc.city.isEmpty
          ? 'Feira de Santana - BA'
          : (initialLoc.state.isEmpty
                ? initialLoc.city
                : '${initialLoc.city} - ${initialLoc.state}'),
    );
    _postalCodeController = TextEditingController(text: initialLoc.formattedCep);
    UserLocationStore.locationNotifier.addListener(_onUserLocationChanged);
    if (widget.loadPublishedPromos) {
      final repo = StoreRepository();
      _publishedProductsStream = repo.watchPublishedProducts();
      _storeProfilesStream = repo.watchStoreProfiles();
    }
    CampaignsStore.campaignsNotifier.addListener(_onCampaignsChanged);
    CartManager.instance.init();
    _scheduleHeroAutoPlay();
  }

  void _onUserLocationChanged() {
    if (!mounted) return;
    final loc = UserLocationStore.locationNotifier.value;
    final cityText = loc.allCities
        ? 'Todas as cidades'
        : (loc.state.isEmpty ? loc.city : '${loc.city} - ${loc.state}');
    if (_cityController.text != cityText) {
      _cityController.text = cityText;
    }
    if (_postalCodeController.text != loc.formattedCep) {
      _postalCodeController.text = loc.formattedCep;
    }
  }

  List<Campaign> _activeHeroSlides([List<Campaign>? source]) {
    final campaigns = source ?? CampaignsStore.campaignsNotifier.value;
    final activeFeatured =
        campaigns
            .where((c) => c.isPubliclyVisible() && c.showInHeroCarousel)
            .toList()
          ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    return activeFeatured;
  }

  void _onCampaignsChanged() {
    if (!mounted) return;
    final slides = _activeHeroSlides();
    if (_heroPage >= slides.length) {
      _heroPage = 0;
      if (_heroPageController.hasClients) {
        _heroPageController.animateToPage(
          0,
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
        );
      }
    }
    _scheduleHeroAutoPlay();
  }

  void _scheduleHeroAutoPlay() {
    _heroAutoPlayTimer?.cancel();
    final slides = _activeHeroSlides();
    if (slides.length < 2) return;

    _heroAutoPlayTimer = Timer(_heroAutoPlayInterval, () {
      if (!mounted || !_heroPageController.hasClients) return;
      final currentSlides = _activeHeroSlides();
      if (currentSlides.length < 2) return;

      final isLastSlide = _heroPage >= currentSlides.length - 1;
      final nextPage = isLastSlide ? 0 : _heroPage + 1;

      _heroPageController.animateToPage(
        nextPage,
        duration: isLastSlide
            ? const Duration(milliseconds: 900)
            : const Duration(milliseconds: 520),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  Future<void> _openAdvancedLocationFilters() async {
    await showLocationFilterSheet(
      context: context,
      cityController: _cityController,
      postalCodeController: _postalCodeController,
    );
    if (mounted) setState(() {});
  }

  void _openNearbyStoresSheet(
    List<StoreProfile> stores,
    UserLocationState location,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF092427) : Colors.white;
    final titleColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal;
    final mutedColor = isDark
        ? const Color(0xFF9BB8B8)
        : const Color(0xFF64748B);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;
    final borderColor = isDark
        ? const Color(0xFF174549)
        : const Color(0xFFE5E7EB);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        var sortByTopRated = false;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final sortedStores = List<StoreProfile>.from(stores)
              ..sort((a, b) {
                if (sortByTopRated) {
                  final ratingCmp = b.rating.compareTo(a.rating);
                  if (ratingCmp != 0) return ratingCmp;
                  final countCmp = b.reviewCount.compareTo(a.reviewCount);
                  if (countCmp != 0) return countCmp;
                }
                if (a.hasDistance != b.hasDistance) {
                  return a.hasDistance ? -1 : 1;
                }
                return a.distanceInKm.compareTo(b.distanceInKm);
              });

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.62,
              maxChildSize: 0.9,
              minChildSize: 0.4,
              builder: (ctx, scrollController) => Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: borderColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Lojas próximas de você',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: titleColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                location.hasCep
                                    ? 'Ordenadas por distância do CEP ${location.formattedCep}'
                                    : 'Referência: ${location.topBarLabel}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: mutedColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _openAdvancedLocationFilters();
                          },
                          icon: Icon(
                            Icons.pin_drop_outlined,
                            size: 16,
                            color: accentGreen,
                          ),
                          label: Text(
                            location.hasCep ? 'Alterar CEP' : 'Usar CEP',
                            style: TextStyle(
                              color: accentGreen,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Mais próximas'),
                          selected: !sortByTopRated,
                          onSelected: (_) =>
                              setSheetState(() => sortByTopRated = false),
                          selectedColor: accentGreen,
                          backgroundColor: isDark
                              ? const Color(0xFF0E3437)
                              : const Color(0xFFF4F8F6),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: !sortByTopRated ? Colors.white : titleColor,
                          ),
                        ),
                        ChoiceChip(
                          avatar: Icon(
                            Icons.star_rounded,
                            size: 15,
                            color: sortByTopRated
                                ? Colors.white
                                : const Color(0xFFF59E0B),
                          ),
                          label: const Text('Mais bem avaliadas'),
                          selected: sortByTopRated,
                          onSelected: (_) =>
                              setSheetState(() => sortByTopRated = true),
                          selectedColor: const Color(0xFFF59E0B),
                          backgroundColor: isDark
                              ? const Color(0xFF0E3437)
                              : const Color(0xFFF4F8F6),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: sortByTopRated ? Colors.white : titleColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (sortedStores.isEmpty)
                      Expanded(
                        child: Center(
                          child: Text(
                            'Nenhuma loja encontrada nessa localização.',
                            style: TextStyle(
                              color: mutedColor,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          itemCount: sortedStores.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final store = sortedStores[index];
                            final summary = StoreReviewsStore.summaryFor(store);
                            return Material(
                              color: isDark
                                  ? const Color(0xFF0E3437)
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(16),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () {
                                  Navigator.pop(ctx);
                                  Navigator.of(this.context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          StoreProfilePage(store: store),
                                    ),
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: SizedBox(
                                          width: 62,
                                          height: 62,
                                          child: StoreCardVisual(
                                            store: store,
                                            compact: true,
                                            placeholderIconSize: 22,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    store.name,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 14.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: titleColor,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Icon(
                                                  summary.reviewCount > 0
                                                      ? Icons.star_rounded
                                                      : Icons
                                                            .star_outline_rounded,
                                                  size: 13.5,
                                                  color: const Color(
                                                    0xFFF59E0B,
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                                Text(
                                                  summary.reviewCount > 0
                                                      ? '${summary.rating.toStringAsFixed(1)} (${summary.reviewCount})'
                                                      : 'Nova',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w800,
                                                    color:
                                                        summary.reviewCount > 0
                                                        ? titleColor
                                                        : mutedColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              [
                                                if (store
                                                    .neighborhood
                                                    .isNotEmpty)
                                                  store.neighborhood,
                                                if (store.city.isNotEmpty)
                                                  store.city,
                                              ].join(' • '),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: mutedColor,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                Icon(
                                                  Icons.location_on_rounded,
                                                  size: 13,
                                                  color: accentGreen,
                                                ),
                                                const SizedBox(width: 3),
                                                Expanded(
                                                  child: Text(
                                                    store.hasDistance
                                                        ? '${store.distanceInKm.toStringAsFixed(1)} km até a loja'
                                                        : 'Localização aproximada',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: accentGreen,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        color: mutedColor,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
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

  Widget _buildNearbyStoresSection(UserLocationState userLocation) {
    final stream = _publishedProductsStream;
    if (stream == null) {
      return KeyedSubtree(
        key: _nearbyStoresKey,
        child: _buildNearbyStoresCarousel(const [], userLocation),
      );
    }

    return StreamBuilder<Map<String, StoreAccountProfile>>(
      stream: _storeProfilesStream,
      builder: (context, profilesSnapshot) {
        final profilesByOwner = profilesSnapshot.data ?? const {};
        return StreamBuilder<List<Product>>(
          key: _nearbyStoresKey,
          stream: stream,
          builder: (context, snapshot) {
            final products = snapshot.hasData
                ? snapshot.data!
                      .where((p) => p.ownerUid.trim().isNotEmpty)
                      .map((p) {
                        final profile = profilesByOwner[p.ownerUid];
                        if (profile == null) return p;
                        return p.copyWith(
                          store: profile.name.trim().isNotEmpty
                              ? profile.name.trim()
                              : p.store,
                          neighborhood: profile.neighborhood.trim().isNotEmpty
                              ? profile.neighborhood.trim()
                              : p.neighborhood,
                          city: profile.city.trim().isNotEmpty
                              ? profile.city.trim()
                              : p.city,
                          storeLogoUrl: profile.logoUrl.trim().isNotEmpty
                              ? profile.logoUrl.trim()
                              : p.storeLogoUrl,
                          storeCoverPhotoUrl:
                              profile.coverPhotoUrl.trim().isNotEmpty
                              ? profile.coverPhotoUrl.trim()
                              : p.storeCoverPhotoUrl,
                          storeImageKind:
                              profile.imageKind.trim().isNotEmpty &&
                                  profile.imageKind != 'auto'
                              ? profile.imageKind
                              : p.storeImageKind,
                          storePostalCode: profile.postalCode.trim().isNotEmpty
                              ? profile.postalCode.trim()
                              : p.storePostalCode,
                          storeLatitude: profile.latitude ?? p.storeLatitude,
                          storeLongitude: profile.longitude ?? p.storeLongitude,
                          storeRating: profile.reviewCount > p.storeReviewCount
                              ? profile.rating
                              : p.storeRating,
                          storeReviewCount:
                              profile.reviewCount > p.storeReviewCount
                              ? profile.reviewCount
                              : p.storeReviewCount,
                          storePrimaryColorValue: profile.primaryColorValue,
                          storeSecondaryColorValue: profile.secondaryColorValue,
                        );
                      })
                      .toList()
                : const <Product>[];
            return _buildNearbyStoresCarousel(products, userLocation);
          },
        );
      },
    );
  }

  NearbyStoresCarousel _buildNearbyStoresCarousel(
    List<Product> products,
    UserLocationState userLocation,
  ) => NearbyStoresCarousel(
    products: products,
    city: _cityController.text,
    userLocation: userLocation,
    onMapTap: _openAdvancedLocationFilters,
    onViewAllStoresTap: (stores) =>
        _openNearbyStoresSheet(stores, userLocation),
    onResetLocation: _openAdvancedLocationFilters,
  );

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
    _heroAutoPlayTimer?.cancel();
    UserLocationStore.locationNotifier.removeListener(_onUserLocationChanged);
    CampaignsStore.campaignsNotifier.removeListener(_onCampaignsChanged);
    _scrollController.dispose();
    _heroPageController.dispose();
    _cityController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  void _pushPage(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _showStatusSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: AppColors.darkTeal,
      ),
    );
  }

  void _openFeaturedSeason() {
    final slides = _activeHeroSlides();
    if (slides.isNotEmpty) {
      _openCampaignPage(slides.first);
    }
  }

  void _openMessagesPage() {
    final user = widget.user;
    if (user == null || user.uid.trim().isEmpty) {
      _showStatusSnackBar('Entre na sua conta para acessar suas mensagens.');
      return;
    }
    _pushPage(
      ConversationsListPage(
        currentUid: user.uid,
        currentUserName: user.displayName.isNotEmpty
            ? user.displayName
            : 'Usuário eTem',
        currentUserRole: widget.userRole,
      ),
    );
  }

  void _openNotificationsPage() {
    _pushPage(
      NotificationsCenterPage(
        userUid: widget.user?.uid ?? '',
        userRole: widget.userRole,
      ),
    );
  }

  void _handleSponsorTap(Sponsor sponsor) {
    _openSponsorProfile(sponsor);
  }

  void _openSponsorProfile(Sponsor? sponsor) {
    _pushPage(
      SponsorProfilePage(
        initialSponsor: sponsor,
        onTapSponsor: _openSponsorDestination,
        onOpenStoreProducts: _openSponsorStoreProducts,
      ),
    );
  }

  void _openSponsorStoreProducts(Sponsor target) {
    final uid = target.storeOwnerUid.trim();
    if (uid.isNotEmpty) {
      _openSponsorStoreByUid(target, uid);
      return;
    }
    _openSponsorDestination(target);
  }

  Future<void> _openSponsorDestination(Sponsor sponsor) async {
    switch (sponsor.targetType) {
      case SponsorTargetType.institutional:
        final storeUid = sponsor.storeOwnerUid.trim();
        if (storeUid.isNotEmpty) {
          await _openSponsorStoreByUid(sponsor, storeUid);
        } else if (sponsor.websiteUri != null) {
          _showStatusSnackBar('Site: ${sponsor.websiteUri}');
        }
      case SponsorTargetType.store:
        final ownerUid = sponsor.storeOwnerUid.trim();
        if (ownerUid.isNotEmpty) {
          await _openSponsorStoreByUid(sponsor, ownerUid);
        } else {
          _pushPage(
            SearchExplorePage(
              initialCategory: 'Todos',
              loadPublishedProducts: widget.loadPublishedPromos,
              onNavigateToFavorites: widget.onNavigateToFavorites,
              onNavigateToProfile: widget.onNavigateToProfile,
            ),
          );
        }
      case SponsorTargetType.category:
        final category = sponsor.targetValue.trim().isEmpty
            ? 'Todos'
            : sponsor.targetValue.trim();
        _pushPage(
          SearchExplorePage(
            initialCategory: category,
            loadPublishedProducts: widget.loadPublishedPromos,
            onNavigateToFavorites: widget.onNavigateToFavorites,
            onNavigateToProfile: widget.onNavigateToProfile,
          ),
        );
      case SponsorTargetType.product:
        final term = sponsor.targetValue.trim();
        final lower = term.toLowerCase();
        Product? exactProduct;
        if (lower.isNotEmpty) {
          for (final item in demoProducts) {
            if (item.id.toLowerCase() == lower ||
                item.name.toLowerCase().contains(lower)) {
              exactProduct = item;
              break;
            }
          }
        }
        if (exactProduct != null) {
          _pushPage(ProductDetailPage(product: exactProduct));
        } else {
          _pushPage(
            SearchExplorePage(
              initialCategory: 'Todos',
              initialQuery: term,
              loadPublishedProducts: widget.loadPublishedPromos,
              onNavigateToFavorites: widget.onNavigateToFavorites,
              onNavigateToProfile: widget.onNavigateToProfile,
            ),
          );
        }
      case SponsorTargetType.promotion:
      case SponsorTargetType.collection:
        _pushPage(
          SearchExplorePage(
            initialCategory: 'Todos',
            initialQuery: sponsor.targetValue.trim(),
            loadPublishedProducts: widget.loadPublishedPromos,
            onNavigateToFavorites: widget.onNavigateToFavorites,
            onNavigateToProfile: widget.onNavigateToProfile,
          ),
        );
      case SponsorTargetType.campaign:
        final target = sponsor.targetValue.trim().toLowerCase();
        final visible = _activeHeroSlides();
        final match = visible.cast<Campaign?>().firstWhere(
          (c) =>
              c != null &&
              (c.id.toLowerCase() == target ||
                  c.title.toLowerCase() == target),
          orElse: () => null,
        );
        if (match != null) {
          _openCampaignPage(match);
        } else {
          _openFeaturedSeason();
        }
      case SponsorTargetType.url:
        final link = sponsor.targetValue.trim();
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(sponsor.name),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (sponsor.offerText.trim().isNotEmpty) ...[
                  Text(sponsor.offerText),
                  const SizedBox(height: 12),
                ],
                SelectableText(
                  link.isEmpty ? 'Destino externo não informado.' : link,
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Fechar'),
              ),
                  if (link.isNotEmpty)
                    FilledButton(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: link));
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) _showStatusSnackBar('Link do patrocinador copiado!');
                      },
                      child: const Text('Copiar link'),
                    ),
                ],
              ),
            );
    }
  }

  Future<void> _openSponsorStoreByUid(Sponsor sponsor, String ownerUid) async {
    StoreAccountProfile? profile;
    if (Firebase.apps.isNotEmpty) {
      try {
        profile = await StoreRepository().getProfile(ownerUid);
      } catch (_) {}
    }
    if (!mounted) return;
    final store = StoreProfile(
      name: profile?.name.isNotEmpty == true ? profile!.name : sponsor.name,
      products: const [],
      neighborhood: profile?.neighborhood ?? '',
      city: profile?.city.isNotEmpty == true
          ? profile!.city
          : _cityController.text,
      distanceInKm: 0,
      hasDistance: false,
      description: profile?.description.isNotEmpty == true
          ? profile!.description
          : sponsor.effectiveDescription,
      storeStory: profile?.storeStory ?? '',
      phone: profile?.phone ?? '',
      address: profile?.address ?? '',
      postalCode: profile?.postalCode ?? '',
      latitude: profile?.latitude,
      longitude: profile?.longitude,
      logoUrl: profile?.logoUrl.isNotEmpty == true
          ? profile!.logoUrl
          : sponsor.logoUrl,
      coverPhotoUrl: profile?.coverPhotoUrl.isNotEmpty == true
          ? profile!.coverPhotoUrl
          : sponsor.bannerUrl,
      imageKind: profile?.imageKind ?? 'auto',
      ownerUid: ownerUid,
      primaryColorValue: profile?.primaryColorValue ?? 0xFF15B976,
      secondaryColorValue: profile?.secondaryColorValue ?? 0xFF073B3A,
      rating: profile?.rating ?? 0,
      reviewCount: profile?.reviewCount ?? 0,
    );
    _pushPage(
      StoreProfilePage(
        store: store,
        repository: Firebase.apps.isNotEmpty ? StoreRepository() : null,
      ),
    );
  }

  void _openMerchantPublishProduct() {
    _pushPage(
      StoreManagementPage(
        ownerUid: widget.user?.uid ?? '',
        accountName: widget.user?.displayName.isNotEmpty == true
            ? widget.user!.displayName
            : 'Minha Loja',
        openPublishOnStart: true,
      ),
    );
  }

  void _openMerchantStore() {
    _pushPage(
      StoreManagementPage(
        ownerUid: widget.user?.uid ?? '',
        accountName: widget.user?.displayName.isNotEmpty == true
            ? widget.user!.displayName
            : 'Minha Loja',
      ),
    );
  }

  void _openMerchantSeasons({String? initialSeasonId}) {
    _pushPage(
      MerchantSeasonsPage(
        ownerUid: widget.user?.uid ?? '',
        storeName: widget.user?.displayName.isNotEmpty == true
            ? widget.user!.displayName
            : 'Minha Loja',
        initialSeasonId: initialSeasonId,
      ),
    );
  }

  void _openMerchantStorefront() {
    if (widget.onNavigateToStorefront != null) {
      widget.onNavigateToStorefront!();
      return;
    }
    _pushPage(
      StorefrontPreviewPage(
        ownerUid: widget.user?.uid ?? '',
        accountName: widget.user?.displayName.isNotEmpty == true
            ? widget.user!.displayName
            : 'Minha Loja',
      ),
    );
  }

  void openSideMenu() => _openSideMenu();

  void _openSideMenu() {
    abrirMenuEtem(
      context,
      user: widget.user,
      userRole: widget.userRole,
      onNavigateToHome: widget.onNavigateToHome ?? () {},
      onNavigateToExplore: widget.onNavigateToSearch,
      onNavigateToCategories:
          widget.onNavigateToCategories ?? widget.onNavigateToSearch,
      onNavigateToStores: () => _scrollToSection(_nearbyStoresKey),
      onNavigateToSuppliers: () => _pushPage(
        SuppliersCatalogPage(isAdmin: widget.userRole == 'admin'),
      ),
      onNavigateToFeaturedSeason: _openFeaturedSeason,
      onNavigateToCart: () => _pushPage(
        CartPage(onExploreProducts: widget.onNavigateToSearch),
      ),
      onNavigateToFavorites: widget.onNavigateToFavorites,
      onNavigateToComparisons: () => _pushPage(const SavedComparisonsPage()),
      onNavigateToMessages: _openMessagesPage,
      onNavigateToAlerts: _openNotificationsPage,
      onNavigateToAccount: widget.onNavigateToProfile,
      onNavigateToSupport: () =>
          _showStatusSnackBar('Central de suporte e ajuda do eTem!'),
      onOpenMerchantPublishProduct: _openMerchantPublishProduct,
      onOpenMerchantStore: _openMerchantStore,
      onOpenMerchantSeasons: _openMerchantSeasons,
      onOpenMerchantMessages: _openMessagesPage,
      onOpenAdminSeasons: () => _pushPage(
        SeasonalCampaignsManagementPage(adminUid: widget.user?.uid ?? ''),
      ),
      onOpenAdminReview: () =>
          _pushPage(AdminSeasonReviewPage(adminUid: widget.user?.uid ?? '')),
      onOpenAdminSponsors: () => _pushPage(const AdminSponsorsPage()),
      onOpenAdminSuppliers: () => _pushPage(const AdminSuppliersPage()),
      onOpenAdminAnnouncements: () =>
          _pushPage(AdminAnnouncementsPage(adminUid: widget.user?.uid ?? '')),
      onOpenAdminUsers: () => _pushPage(const AdminUsersStoresPage()),
      onTapSponsor: _handleSponsorTap,
      onOpenSponsorsProfile: _openSponsorProfile,
    );
  }

  Widget _buildDrawerMenu() {
    return EtemSideMenu(
      user: widget.user,
      userRole: widget.userRole,
      onNavigateToHome: () {},
      onNavigateToExplore: widget.onNavigateToSearch,
      onNavigateToCategories:
          widget.onNavigateToCategories ?? widget.onNavigateToSearch,
      onNavigateToStores: () => _scrollToSection(_nearbyStoresKey),
      onNavigateToSuppliers: () => _pushPage(
        SuppliersCatalogPage(isAdmin: widget.userRole == 'admin'),
      ),
      onNavigateToFeaturedSeason: _openFeaturedSeason,
      onNavigateToCart: () => _pushPage(
        CartPage(onExploreProducts: widget.onNavigateToSearch),
      ),
      onNavigateToFavorites: widget.onNavigateToFavorites,
      onNavigateToComparisons: () => _pushPage(const SavedComparisonsPage()),
      onNavigateToMessages: _openMessagesPage,
      onNavigateToAlerts: _openNotificationsPage,
      onNavigateToAccount: widget.onNavigateToProfile,
      onNavigateToSupport: () =>
          _showStatusSnackBar('Central de suporte e ajuda do eTem!'),
      onOpenMerchantPublishProduct: _openMerchantPublishProduct,
      onOpenMerchantStore: _openMerchantStore,
      onOpenMerchantSeasons: _openMerchantSeasons,
      onOpenMerchantMessages: _openMessagesPage,
      onOpenAdminSeasons: () => _pushPage(
        SeasonalCampaignsManagementPage(adminUid: widget.user?.uid ?? ''),
      ),
      onOpenAdminReview: () =>
          _pushPage(AdminSeasonReviewPage(adminUid: widget.user?.uid ?? '')),
      onOpenAdminSponsors: () => _pushPage(const AdminSponsorsPage()),
      onOpenAdminSuppliers: () => _pushPage(const AdminSuppliersPage()),
      onOpenAdminAnnouncements: () =>
          _pushPage(AdminAnnouncementsPage(adminUid: widget.user?.uid ?? '')),
      onOpenAdminUsers: () => _pushPage(const AdminUsersStoresPage()),
      onTapSponsor: _handleSponsorTap,
      onOpenSponsorsProfile: _openSponsorProfile,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: isDark ? const Color(0xFF021612) : Colors.white,
      drawer: _buildDrawerMenu(),
      body: ValueListenableBuilder<UserLocationState>(
        valueListenable: UserLocationStore.locationNotifier,
        builder: (context, userLocation, _) {
          return Stack(
            children: [
              // Efeito verde orgânico suave na lateral do topo à direita (igual à referência)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _HomeTopRightGlowPainter(isDark: isDark),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.paddingOf(context).bottom + 24,
                  ),
                  child: ResponsiveContentContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                      // 1. Cabeçalho com logo, localização por CEP/cidade, tema e carrinho
                      EtemTopBar(
                        onOpenMenu: _openSideMenu,
                        locationLabel: userLocation.topBarLabel,
                        onSelectLocation: _openAdvancedLocationFilters,
                        compareCount: 0,
                        onTapCompare: () =>
                            _pushPage(const SavedComparisonsPage()),
                        onTapCart: () => _pushPage(
                          CartPage(onExploreProducts: widget.onNavigateToSearch),
                        ),
                      ),

                      SizedBox(
                        height: MediaQuery.sizeOf(context).width < 360
                            ? 14
                            : 18,
                      ),

                      if (widget.userRole == 'advertiser')
                        MerchantHomeDashboard(
                          storeName: widget.user?.displayName ?? 'Minha Loja',
                          onPublishProduct: _openMerchantPublishProduct,
                          onOpenStorefront: _openMerchantStorefront,
                          onOpenStoreManagement: _openMerchantStore,
                          onOpenMessages: _openMessagesPage,
                          onOpenSuppliers: () => _pushPage(
                            const SuppliersCatalogPage(isAdmin: false),
                          ),
                          onOpenAllSeasons: () => _openMerchantSeasons(),
                          onAddProductToCampaign: (campaign) =>
                              _openMerchantSeasons(
                                initialSeasonId: campaign.id,
                              ),
                        )
                      else
                        // 2. Banner promocional principal, 3. Lojas próximas, 4. Temporadas em destaque.
                        ValueListenableBuilder<List<Campaign>>(
                        valueListenable: CampaignsStore.campaignsNotifier,
                        builder: (context, campaigns, _) {
                          final slides = _activeHeroSlides(campaigns);
                          if (_heroPage >= slides.length) _heroPage = 0;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 2. Carrossel superior – Coleções em destaque
                              if (slides.isNotEmpty) ...[
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final availableWidth = constraints.maxWidth;
                                    const horizontalMargin = 16.0;
                                    final bannerWidth =
                                        (availableWidth -
                                                (horizontalMargin * 2))
                                            .clamp(0.0, availableWidth)
                                            .toDouble();
                                    final bannerHeight =
                                        campaignHeroBannerHeight(
                                          context,
                                          availableWidth: bannerWidth,
                                        );

                                    return SizedBox(
                                      height: bannerHeight,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: horizontalMargin,
                                        ),
                                        child: PageView.builder(
                                          controller: _heroPageController,
                                          itemCount: slides.length,
                                          physics:
                                              const BouncingScrollPhysics(),
                                          onPageChanged: (index) {
                                            setState(() => _heroPage = index);
                                            _scheduleHeroAutoPlay();
                                          },
                                          itemBuilder: (context, index) {
                                            final campaign = slides[index];
                                            return AnimatedBuilder(
                                              animation: _heroPageController,
                                              builder: (context, child) {
                                                double delta = 0;
                                                if (_heroPageController
                                                        .hasClients &&
                                                    _heroPageController
                                                        .position
                                                        .haveDimensions) {
                                                  final page =
                                                      _heroPageController
                                                          .page ??
                                                      _heroPage.toDouble();
                                                  delta = (page - index)
                                                      .abs()
                                                      .clamp(0.0, 1.0);
                                                }
                                                final scale =
                                                    1.0 - (delta * 0.025);
                                                final opacity =
                                                    1.0 - (delta * 0.12);
                                                return Opacity(
                                                  opacity: opacity,
                                                  child: Transform.scale(
                                                    scale: scale,
                                                    child: child,
                                                  ),
                                                );
                                              },
                                              child: CampaignHeroBannerCard(
                                                campaign: campaign,
                                                pageCount: slides.length,
                                                pageIndex: index,
                                                onTapExplore: () =>
                                                    _openCampaignPage(campaign),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 20),
                              ],

                              // 3. Lojas próximas de você (com distância em km baseada no CEP)
                              _buildNearbyStoresSection(userLocation),

                              SizedBox(
                                height: MediaQuery.sizeOf(context).width < 360
                                    ? 20
                                    : 22,
                              ),

                              // 4. Explore coleções (prioriza coleções fora do carrossel principal)
                              SeasonalCampaignsSection(
                                showAdminManageButton: false,
                                seasonalOnly: false,
                                prioritizeNonHero: true,
                                compactHomeCards: true,
                                showPageIndicators: false,
                                onTapCampaign: _openCampaignPage,
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HomeTopRightGlowPainter extends CustomPainter {
  const _HomeTopRightGlowPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (isDark) {
      // Fundo noturno esmeralda profundo em camadas (conforme referência visual)
      final fullBounds = Offset.zero & size;
      canvas.drawRect(
        fullBounds,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF021612),
              Color(0xFF04221B),
              Color(0xFF031A15),
              Color(0xFF02130F),
            ],
            stops: [0.0, 0.28, 0.68, 1.0],
          ).createShader(fullBounds),
      );

      final primarySweep = Path()
        ..moveTo(size.width * 0.63, 0)
        ..quadraticBezierTo(size.width * 0.46, 115, size.width * 0.94, 235)
        ..lineTo(size.width, 250)
        ..lineTo(size.width, 0)
        ..close();

      final sweepBounds = Rect.fromLTWH(
        size.width * 0.35,
        0,
        size.width * 0.65,
        260,
      );

      canvas.drawPath(
        primarySweep,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              const Color(0xFF0B4E3D).withValues(alpha: 0.78),
              const Color(0xFF083A2E).withValues(alpha: 0.48),
              Colors.transparent,
            ],
            stops: const [0.0, 0.56, 1.0],
          ).createShader(sweepBounds),
      );

      final arcStroke = Path()
        ..moveTo(size.width * 0.63, 0)
        ..quadraticBezierTo(size.width * 0.49, 102, size.width, 215);

      canvas.drawPath(
        arcStroke,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF1CE09A).withValues(alpha: 0.22),
              const Color(0xFF0D6E52).withValues(alpha: 0.08),
              Colors.transparent,
            ],
          ).createShader(sweepBounds),
      );

      final topGlowCenter = Offset(size.width * 0.88, 56);
      final topGlowRadius = size.width * 0.48;
      canvas.drawCircle(
        topGlowCenter,
        topGlowRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFF00E699).withValues(alpha: 0.16),
              const Color(0xFF0A4A3A).withValues(alpha: 0.06),
              Colors.transparent,
            ],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(
            Rect.fromCircle(center: topGlowCenter, radius: topGlowRadius),
          ),
      );

      final lowerGlowCenter = Offset(size.width * 0.24, size.height * 0.86);
      final lowerGlowRadius = size.width * 0.55;
      canvas.drawCircle(
        lowerGlowCenter,
        lowerGlowRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFF0A5240).withValues(alpha: 0.18),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(center: lowerGlowCenter, radius: lowerGlowRadius),
          ),
      );
      return;
    }

    final topRightWave = Path()
      ..moveTo(size.width * 0.40, 0)
      ..quadraticBezierTo(size.width * 0.64, 96, size.width, 185)
      ..lineTo(size.width, 0)
      ..close();

    final waveBounds = Rect.fromLTWH(
      size.width * 0.35,
      0,
      size.width * 0.65,
      200,
    );

    canvas.drawPath(
      topRightWave,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            const Color(0xFFD6F5E8).withValues(alpha: 0.88),
            const Color(0xFFE9FAF3).withValues(alpha: 0.50),
            Colors.transparent,
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(waveBounds),
    );

    final glowCenter = Offset(size.width * 0.92, 24);
    final glowRadius = size.width * 0.42;
    canvas.drawCircle(
      glowCenter,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF15B976).withValues(alpha: 0.11),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: glowCenter, radius: glowRadius)),
    );
  }

  @override
  bool shouldRepaint(covariant _HomeTopRightGlowPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
