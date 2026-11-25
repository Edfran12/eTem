import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../campaigns/data/datasources/campaigns_store.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../campaigns/presentation/pages/campaign_page.dart';
import '../../../cart/data/cart_manager.dart';
import '../../../cart/presentation/widgets/cart_feedback.dart';
import '../../../product_search/data/services/cep_location_service.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../../product_search/domain/entities/store_profile.dart';
import '../../../product_search/presentation/pages/product_detail_page.dart';
import '../../../product_search/presentation/widgets/etem_top_bar.dart';
import '../../../product_search/presentation/widgets/location_filter_sheet.dart';
import '../../../product_search/presentation/widgets/product_card.dart';
import '../../../profile/data/repositories/store_repository.dart';

enum _OfferSortMode { highestDiscount, lowestPrice, nearest }

/// Aba dedicada a **Ofertas**: exibe apenas produtos com desconto real,
/// destaca economia em R$, faixas de % OFF, ordenação promocional e temporadas ativas.
class OffersPage extends StatefulWidget {
  const OffersPage({
    super.key,
    this.loadPublishedProducts = false,
    this.initialProducts,
    this.onOpenCategories,
    this.onOpenMenu,
  });

  final bool loadPublishedProducts;
  final List<Product>? initialProducts;
  final VoidCallback? onOpenCategories;
  final VoidCallback? onOpenMenu;

  static int effectiveDiscountPercent(Product product) {
    if (product.discount > 0) return product.discount;
    final oldVal = CartManager.parsePriceReais(product.oldPrice);
    final newVal = CartManager.parsePriceReais(product.price);
    if (oldVal > newVal && oldVal > 0) {
      return (((oldVal - newVal) / oldVal) * 100).round();
    }
    return 0;
  }

  static double savingsReais(Product product) {
    final oldVal = CartManager.parsePriceReais(product.oldPrice);
    final newVal = CartManager.parsePriceReais(product.price);
    if (oldVal > newVal && newVal > 0) {
      return oldVal - newVal;
    }
    return 0;
  }

  static bool isOfferProduct(Product product) =>
      effectiveDiscountPercent(product) > 0;

  @override
  State<OffersPage> createState() => _OffersPageState();
}

class _OffersPageState extends State<OffersPage> {
  final _cityController = TextEditingController();
  final _postalCodeController = TextEditingController();

  int _minDiscount = 0;
  bool _nearbyOnly = false;
  String _selectedCategory = 'Todas';
  _OfferSortMode _sortMode = _OfferSortMode.highestDiscount;
  Stream<List<Product>>? _publishedProductsStream;

  @override
  void initState() {
    super.initState();
    _syncLocationControllers();
    UserLocationStore.locationNotifier.addListener(_onLocationChanged);
    if (widget.initialProducts == null && widget.loadPublishedProducts) {
      _publishedProductsStream = StoreRepository().watchPublishedProducts();
    }
  }

  void _syncLocationControllers() {
    final loc = UserLocationStore.locationNotifier.value;
    _cityController.text = loc.allCities
        ? ''
        : (loc.state.isEmpty ? loc.city : '${loc.city} - ${loc.state}');
    _postalCodeController.text = loc.formattedCep;
  }

  void _onLocationChanged() {
    if (!mounted) return;
    setState(_syncLocationControllers);
  }

  @override
  void dispose() {
    UserLocationStore.locationNotifier.removeListener(_onLocationChanged);
    _cityController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  Future<void> _openLocationFilters() async {
    await showLocationFilterSheet(
      context: context,
      cityController: _cityController,
      postalCodeController: _postalCodeController,
    );
    if (mounted) setState(() {});
  }

  List<Product> _eligibleOffersInLocation(
    Iterable<Product> availableProducts,
    UserLocationState userLocation,
  ) {
    final cityText = (userLocation.allCities
            ? ''
            : (userLocation.city.isNotEmpty
                  ? userLocation.city
                  : _cityController.text))
        .split(' - ')
        .first
        .trim()
        .toLowerCase();

    final storesByKey = <String, StoreProfile>{
      for (final store in StoreProfile.fromProducts(availableProducts))
        '${store.ownerUid}|${store.name.toLowerCase()}': store,
    };
    CepLocationService.ensureStoresGeocoded(storesByKey.values);

    final offers = <Product>[];
    for (final product in availableProducts) {
      if (!OffersPage.isOfferProduct(product)) continue;

      final productCity = product.city.trim().toLowerCase();
      final matchesCity =
          cityText.isEmpty ||
          cityText.contains('toda') ||
          productCity.contains(cityText) ||
          (productCity.isNotEmpty && cityText.contains(productCity));
      if (!matchesCity) continue;

      final storeKey = '${product.ownerUid}|${product.store.toLowerCase()}';
      final store = storesByKey[storeKey];
      final computedKm = store != null
          ? CepLocationService.distanceToStore(store, userLocation)
          : null;
      final resolved = computedKm != null
          ? product.copyWith(distanceInKm: computedKm, hasDistance: true)
          : product;

      final maxRadius = userLocation.maxDistanceKm;
      if (maxRadius != null &&
          (!resolved.hasDistance || resolved.distanceInKm > maxRadius)) {
        continue;
      }
      offers.add(resolved);
    }

    return offers;
  }

  List<Product> _applyOfferFiltersAndSort(List<Product> baseOffers) {
    final filtered = baseOffers.where((product) {
      final discount = OffersPage.effectiveDiscountPercent(product);
      if (discount < _minDiscount) return false;
      if (_nearbyOnly && (!product.hasDistance || product.distanceInKm > 2.0)) {
        return false;
      }
      if (_selectedCategory != 'Todas' &&
          product.category != _selectedCategory) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      switch (_sortMode) {
        case _OfferSortMode.highestDiscount:
          final discCmp = OffersPage.effectiveDiscountPercent(
            b,
          ).compareTo(OffersPage.effectiveDiscountPercent(a));
          if (discCmp != 0) return discCmp;
          final saveCmp = OffersPage.savingsReais(
            b,
          ).compareTo(OffersPage.savingsReais(a));
          if (saveCmp != 0) return saveCmp;
          return a.distanceInKm.compareTo(b.distanceInKm);
        case _OfferSortMode.lowestPrice:
          final priceA = CartManager.parsePriceReais(a.price);
          final priceB = CartManager.parsePriceReais(b.price);
          final priceCmp = priceA.compareTo(priceB);
          if (priceCmp != 0) return priceCmp;
          return OffersPage.effectiveDiscountPercent(
            b,
          ).compareTo(OffersPage.effectiveDiscountPercent(a));
        case _OfferSortMode.nearest:
          if (a.hasDistance != b.hasDistance) {
            return a.hasDistance ? -1 : 1;
          }
          return a.distanceInKm.compareTo(b.distanceInKm);
      }
    });

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.initialProducts != null) {
      return _buildReactiveScaffold(widget.initialProducts!);
    }
    final stream = _publishedProductsStream;
    if (stream == null) {
      return _buildReactiveScaffold(const []);
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark
        ? const Color(0xFF021612)
        : AppColors.iceBackground;

    return StreamBuilder<List<Product>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: scaffoldBg,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Não foi possível carregar as ofertas: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => setState(
                        () => _publishedProductsStream = StoreRepository()
                            .watchPublishedProducts(),
                      ),
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return Scaffold(
            backgroundColor: scaffoldBg,
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        return _buildReactiveScaffold(snapshot.data!);
      },
    );
  }

  Widget _buildReactiveScaffold(List<Product> availableProducts) {
    return ValueListenableBuilder<UserLocationState>(
      valueListenable: UserLocationStore.locationNotifier,
      builder: (context, userLocation, _) => ValueListenableBuilder<int>(
        valueListenable: UserLocationStore.storeCoordsRevision,
        builder: (context, _, _) =>
            _buildOffersScaffold(availableProducts, userLocation),
      ),
    );
  }

  Widget _buildOffersScaffold(
    List<Product> availableProducts,
    UserLocationState userLocation,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark
        ? const Color(0xFF021612)
        : AppColors.iceBackground;
    final surfaceBg = isDark ? const Color(0xFF06251E) : Colors.white;
    final subtleBg = isDark
        ? const Color(0xFF093127)
        : const Color(0xFFF4F8F6);
    final borderColor = isDark
        ? const Color(0xFF144C3E)
        : const Color(0xFFE2E8F0);
    final titleColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal;
    final mutedColor = isDark ? const Color(0xFF9BB8B8) : AppColors.textMuted;
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;
    const promoHighlight = Color(0xFFFF6B35);

    final baseOffers = _eligibleOffersInLocation(
      availableProducts,
      userLocation,
    );
    final offerCategories = <String>{
      'Todas',
      ...baseOffers
          .map((p) => p.category.trim())
          .where((c) => c.isNotEmpty),
    }.toList();
    if (!offerCategories.contains(_selectedCategory)) {
      _selectedCategory = 'Todas';
    }

    final filteredOffers = _applyOfferFiltersAndSort(baseOffers);
    final topHighlights = List<Product>.from(baseOffers)
      ..sort(
        (a, b) => OffersPage.effectiveDiscountPercent(
          b,
        ).compareTo(OffersPage.effectiveDiscountPercent(a)),
      );
    final featuredOffers = topHighlights.take(5).toList();

    final maxDiscount = baseOffers.isEmpty
        ? 0
        : baseOffers
              .map(OffersPage.effectiveDiscountPercent)
              .reduce((a, b) => a > b ? a : b);
    final storeCount = baseOffers
        .map((p) => '${p.ownerUid}|${p.store.toLowerCase()}')
        .toSet()
        .length;
    final cityLabel = userLocation.topBarLabel;
    final hasActiveFilters =
        _minDiscount > 0 || _nearbyOnly || _selectedCategory != 'Todas';

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cabeçalho exclusivo da aba Ofertas com menu lateral e marca eTem
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 14, 10),
              decoration: BoxDecoration(
                color: surfaceBg,
                border: Border(
                  bottom: BorderSide(color: borderColor, width: 1.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      EtemBrandMenuLeading(onOpenMenu: widget.onOpenMenu),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: promoHighlight.withValues(
                            alpha: isDark ? 0.22 : 0.14,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_offer_rounded,
                              color: promoHighlight,
                              size: 13,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Ofertas',
                              style: TextStyle(
                                color: promoHighlight,
                                fontWeight: FontWeight.w800,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Descontos reais em $cityLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                  InkWell(
                    onTap: _openLocationFilters,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: subtleBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on_rounded,
                            size: 13.5,
                            color: accentGreen,
                          ),
                          const SizedBox(width: 3),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 88),
                            child: Text(
                              cityLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: titleColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: AppTheme.toggleThemeMode,
                    borderRadius: BorderRadius.circular(18),
                    child: Tooltip(
                      message: isDark
                          ? 'Ativar tema claro'
                          : 'Ativar tema escuro',
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: subtleBg,
                          shape: BoxShape.circle,
                          border: Border.all(color: borderColor),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          isDark
                              ? Icons.nightlight_round
                              : Icons.dark_mode_rounded,
                          size: 18,
                          color: accentGreen,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  CartIconBadgeButton(
                    size: 34,
                    iconSize: 20,
                    iconColor: titleColor,
                  ),
                    ],
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom + 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Banner compacto de economia do dia
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isDark
                                ? const [
                                    Color(0xFF063B2C),
                                    Color(0xFF0A4F3B),
                                    Color(0xFF422114),
                                  ]
                                : const [
                                    Color(0xFF063B34),
                                    Color(0xFF0B684E),
                                    Color(0xFFC2410C),
                                  ],
                          ),
                          border: Border.all(
                            color: accentGreen.withValues(
                              alpha: isDark ? 0.28 : 0.14,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.bolt_rounded,
                                    size: 13,
                                    color: Color(0xFFFFD166),
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'ECONOMIA DO DIA',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              maxDiscount > 0
                                  ? 'Até $maxDiscount% OFF perto de você'
                                  : 'Ofertas locais com desconto real',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                height: 1.15,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              baseOffers.isEmpty
                                  ? 'Assim que as lojas publicarem promoções, elas aparecem aqui.'
                                  : '${baseOffers.length} ${baseOffers.length == 1 ? 'oferta ativa' : 'ofertas ativas'} em $storeCount ${storeCount == 1 ? 'loja' : 'lojas'}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.90),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // 2. Faixas de desconto & proximidade
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          _buildFilterPill(
                            label: 'Todas',
                            selected: _minDiscount == 0 && !_nearbyOnly,
                            surfaceBg: surfaceBg,
                            borderColor: borderColor,
                            accentGreen: accentGreen,
                            mutedColor: mutedColor,
                            onTap: () => setState(() {
                              _minDiscount = 0;
                              _nearbyOnly = false;
                            }),
                          ),
                          const SizedBox(width: 8),
                          _buildFilterPill(
                            label: '20%+ OFF',
                            selected: _minDiscount == 20,
                            surfaceBg: surfaceBg,
                            borderColor: borderColor,
                            accentGreen: promoHighlight,
                            mutedColor: mutedColor,
                            onTap: () => setState(
                              () => _minDiscount = _minDiscount == 20 ? 0 : 20,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildFilterPill(
                            label: '30%+ OFF',
                            selected: _minDiscount == 30,
                            surfaceBg: surfaceBg,
                            borderColor: borderColor,
                            accentGreen: promoHighlight,
                            mutedColor: mutedColor,
                            onTap: () => setState(
                              () => _minDiscount = _minDiscount == 30 ? 0 : 30,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildFilterPill(
                            label: 'Perto (≤ 2 km)',
                            icon: Icons.near_me_rounded,
                            selected: _nearbyOnly,
                            surfaceBg: surfaceBg,
                            borderColor: borderColor,
                            accentGreen: accentGreen,
                            mutedColor: mutedColor,
                            onTap: () =>
                                setState(() => _nearbyOnly = !_nearbyOnly),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // 3. Ordenação orientada a economia
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Text(
                              'Ordenar:',
                              style: TextStyle(
                                color: mutedColor,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildSortPill(
                              label: 'Maior desconto',
                              selected:
                                  _sortMode == _OfferSortMode.highestDiscount,
                              subtleBg: subtleBg,
                              accentGreen: accentGreen,
                              titleColor: titleColor,
                              onTap: () => setState(
                                () => _sortMode =
                                    _OfferSortMode.highestDiscount,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _buildSortPill(
                              label: 'Menor preço',
                              selected: _sortMode == _OfferSortMode.lowestPrice,
                              subtleBg: subtleBg,
                              accentGreen: accentGreen,
                              titleColor: titleColor,
                              onTap: () => setState(
                                () => _sortMode = _OfferSortMode.lowestPrice,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _buildSortPill(
                              label: 'Mais próximas',
                              selected: _sortMode == _OfferSortMode.nearest,
                              subtleBg: subtleBg,
                              accentGreen: accentGreen,
                              titleColor: titleColor,
                              onTap: () => setState(
                                () => _sortMode = _OfferSortMode.nearest,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    if (offerCategories.length > 2) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 32,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: offerCategories.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 6),
                          itemBuilder: (context, index) {
                            final cat = offerCategories[index];
                            final selected = _selectedCategory == cat;
                            return ChoiceChip(
                              showCheckmark: false,
                              label: Text(cat),
                              selected: selected,
                              onSelected: (_) =>
                                  setState(() => _selectedCategory = cat),
                              backgroundColor: surfaceBg,
                              selectedColor: accentGreen.withValues(
                                alpha: isDark ? 0.20 : 0.14,
                              ),
                              side: BorderSide(
                                color: selected ? accentGreen : borderColor,
                              ),
                              labelStyle: TextStyle(
                                fontSize: 11,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: selected ? accentGreen : mutedColor,
                              ),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            );
                          },
                        ),
                      ),
                    ],

                    // 4. Carrossel "Melhores descontos de hoje"
                    if (featuredOffers.isNotEmpty && !hasActiveFilters) ...[
                      const SizedBox(height: 18),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.local_fire_department_rounded,
                              color: promoHighlight,
                              size: 19,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Melhores descontos de hoje',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: titleColor,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 126,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: featuredOffers.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 12),
                          itemBuilder: (context, index) => _FeaturedOfferCard(
                            product: featuredOffers[index],
                            surfaceBg: surfaceBg,
                            subtleBg: subtleBg,
                            borderColor: borderColor,
                            titleColor: titleColor,
                            mutedColor: mutedColor,
                            accentGreen: accentGreen,
                          ),
                        ),
                      ),
                    ],

                    // 5. Atalho rápido para temporadas promocionais ativas
                    ValueListenableBuilder<List<Campaign>>(
                      valueListenable: CampaignsStore.campaignsNotifier,
                      builder: (context, allCampaigns, _) {
                        final visibleCampaigns = allCampaigns
                            .where((c) => c.isPubliclyVisible())
                            .toList();
                        if (visibleCampaigns.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Text(
                                  'Temporadas em promoção',
                                  style: TextStyle(
                                    color: titleColor,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 38,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  itemCount: visibleCampaigns.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (context, index) {
                                    final campaign = visibleCampaigns[index];
                                    return ActionChip(
                                      avatar: Text(
                                        campaign.iconEmoji,
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                      label: Text(
                                        campaign.title,
                                        style: TextStyle(
                                          color: titleColor,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      backgroundColor: surfaceBg,
                                      side: BorderSide(color: borderColor),
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => CampaignPage(
                                              campaign: campaign,
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 18),

                    // 6. Grade de ofertas filtradas
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Todas as ofertas (${filteredOffers.length})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: titleColor,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (hasActiveFilters)
                            TextButton(
                              onPressed: () => setState(() {
                                _minDiscount = 0;
                                _nearbyOnly = false;
                                _selectedCategory = 'Todas';
                              }),
                              child: Text(
                                'Limpar',
                                style: TextStyle(
                                  color: accentGreen,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    if (filteredOffers.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: surfaceBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.local_offer_outlined,
                                size: 40,
                                color: mutedColor,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                hasActiveFilters
                                    ? 'Nenhuma oferta encontrada para esse filtro'
                                    : 'Nenhuma oferta com desconto ativa no momento',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: titleColor,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                hasActiveFilters
                                    ? 'Tente reduzir o desconto mínimo ou ampliar a distância.'
                                    : 'Explore todas as categorias para ver o catálogo completo das lojas.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: mutedColor,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 14),
                              if (hasActiveFilters)
                                FilledButton(
                                  onPressed: () => setState(() {
                                    _minDiscount = 0;
                                    _nearbyOnly = false;
                                    _selectedCategory = 'Todas';
                                  }),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.primaryGreen,
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Limpar filtros'),
                                )
                              else if (widget.onOpenCategories != null)
                                OutlinedButton(
                                  onPressed: widget.onOpenCategories,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: accentGreen,
                                    side: BorderSide(color: borderColor),
                                  ),
                                  child: const Text('Explorar categorias'),
                                ),
                            ],
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          shrinkWrap: true,
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 220,
                                mainAxisExtent: 320,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                          itemCount: filteredOffers.length,
                          itemBuilder: (context, index) =>
                              ProductCard(product: filteredOffers[index]),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterPill({
    required String label,
    required bool selected,
    required Color surfaceBg,
    required Color borderColor,
    required Color accentGreen,
    required Color mutedColor,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return ChoiceChip(
      showCheckmark: false,
      avatar: icon == null
          ? null
          : Icon(
              icon,
              size: 14,
              color: selected ? accentGreen : mutedColor,
            ),
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      backgroundColor: surfaceBg,
      selectedColor: accentGreen.withValues(alpha: 0.16),
      side: BorderSide(color: selected ? accentGreen : borderColor),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        color: selected ? accentGreen : mutedColor,
      ),
      shape: const StadiumBorder(),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  Widget _buildSortPill({
    required String label,
    required bool selected,
    required Color subtleBg,
    required Color accentGreen,
    required Color titleColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? accentGreen.withValues(alpha: 0.16) : subtleBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? accentGreen.withValues(alpha: 0.65)
                : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? accentGreen : titleColor,
          ),
        ),
      ),
    );
  }
}

class _FeaturedOfferCard extends StatelessWidget {
  const _FeaturedOfferCard({
    required this.product,
    required this.surfaceBg,
    required this.subtleBg,
    required this.borderColor,
    required this.titleColor,
    required this.mutedColor,
    required this.accentGreen,
  });

  final Product product;
  final Color surfaceBg;
  final Color subtleBg;
  final Color borderColor;
  final Color titleColor;
  final Color mutedColor;
  final Color accentGreen;

  @override
  Widget build(BuildContext context) {
    final discount = OffersPage.effectiveDiscountPercent(product);
    final savings = OffersPage.savingsReais(product);

    return SizedBox(
      width: 256,
      child: Material(
        color: surfaceBg,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ProductDetailPage(product: product),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 84,
                        height: double.infinity,
                        color: subtleBg,
                        child: product.imageUrl.trim().isNotEmpty
                            ? Image.network(
                                product.imageUrl.trim(),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.local_offer_rounded,
                                  color: accentGreen,
                                  size: 28,
                                ),
                              )
                            : Icon(
                                Icons.local_offer_rounded,
                                color: accentGreen,
                                size: 28,
                              ),
                      ),
                    ),
                    Positioned(
                      top: 5,
                      left: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE11D48),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '-$discount%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: titleColor,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            product.store,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: mutedColor,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (savings > 0.01)
                                  Text(
                                    'Economize ${CartManager.formatPriceReais(savings)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: accentGreen,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                Text(
                                  product.price,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: titleColor,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            onTap: () =>
                                addProductToCartWithFeedback(context, product),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.add_shopping_cart_rounded,
                                size: 15,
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
          ),
        ),
      ),
    );
  }
}
