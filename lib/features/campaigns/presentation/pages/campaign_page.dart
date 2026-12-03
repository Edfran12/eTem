import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../cart/presentation/widgets/cart_feedback.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../../product_search/domain/entities/store_profile.dart';
import '../../../product_search/presentation/pages/product_detail_page.dart';
import '../../../product_search/presentation/pages/store_profile_page.dart';
import '../../../product_search/presentation/widgets/product_card.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../data/datasources/curated_campaign_products.dart';
import '../../domain/entities/campaign.dart';
import '../widgets/campaign_visual_style.dart';
import 'black_awareness_campaign_layout.dart';

enum _CampaignSortMode {
  featured('Destaques', Icons.auto_awesome_rounded),
  lowestPrice('Menor preço', Icons.arrow_downward_rounded),
  highestDiscount('Maior desconto', Icons.local_offer_rounded);

  const _CampaignSortMode(this.label, this.icon);

  final String label;
  final IconData icon;
}

class CampaignPage extends StatefulWidget {
  const CampaignPage({
    super.key,
    required this.campaign,
    this.onOpenMenu,
    this.onSelectLocation,
    this.onNavigateToSearch,
    this.onNavigateToFavorites,
    this.onNavigateToOffers,
    this.onNavigateToProfile,
  });

  final Campaign campaign;
  final VoidCallback? onOpenMenu;
  final VoidCallback? onSelectLocation;
  final VoidCallback? onNavigateToSearch;
  final VoidCallback? onNavigateToFavorites;
  final VoidCallback? onNavigateToOffers;
  final VoidCallback? onNavigateToProfile;

  @override
  State<CampaignPage> createState() => _CampaignPageState();
}

class _CampaignPageState extends State<CampaignPage> {
  final GlobalKey _offersSectionKey = GlobalKey();

  String? _selectedCategoryFilter;
  String? _selectedStoreFilter;
  _CampaignSortMode _sortMode = _CampaignSortMode.featured;
  bool _winterHorizontalView = true;
  Stream<List<Product>>? _publishedProductsStream;

  @override
  void initState() {
    super.initState();
    try {
      _publishedProductsStream = StoreRepository().watchPublishedProducts();
    } catch (_) {
      _publishedProductsStream = null;
    }
  }

  void _scrollToOffers() {
    final targetContext = _offersSectionKey.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Explorando ofertas de ${widget.campaign.title}!'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.darkTeal,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  double _parsePrice(String raw) {
    final cleaned = raw
        .replaceAll(RegExp(r'[^0-9,.]'), '')
        .replaceAll('.', '')
        .replaceAll(',', '.');
    return double.tryParse(cleaned) ?? double.infinity;
  }

  void _openStoreProfile(
    String storeName,
    List<Product> allPublishedProducts,
  ) {
    final normalized = storeName.trim().toLowerCase();
    final storeProducts = allPublishedProducts
        .where((p) => p.store.trim().toLowerCase() == normalized)
        .toList();
    final sample = storeProducts.isNotEmpty ? storeProducts.first : null;
    final profile = StoreProfile(
      name: sample?.store ?? storeName,
      products: storeProducts,
      neighborhood: sample?.neighborhood ?? '',
      city: sample?.city ?? 'Feira de Santana',
      distanceInKm: sample?.distanceInKm ?? 0.0,
      hasDistance: sample != null,
      logoUrl: sample?.storeLogoUrl ?? '',
      coverPhotoUrl: sample?.storeCoverPhotoUrl ?? '',
      ownerUid: sample?.ownerUid ?? '',
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StoreProfilePage(store: profile),
      ),
    );
  }

  IconData _categoryIcon(String category) {
    final n = category.toLowerCase();
    if (n.contains('religios') ||
        n.contains('terç') ||
        n.contains('terc') ||
        n.contains('fé') ||
        n.contains('devoc') ||
        n.contains('devoç')) {
      return Icons.auto_awesome_rounded;
    }
    if (n.contains('present') || n.contains('lembran')) {
      return Icons.card_giftcard_rounded;
    }
    if (n.contains('flor')) return Icons.local_florist_rounded;
    if (n.contains('decora') || n.contains('casa') || n.contains('conforto')) {
      return Icons.chair_outlined;
    }
    if (n.contains('moda') || n.contains('roupa') || n.contains('estilo')) {
      return Icons.checkroom_rounded;
    }
    if (n.contains('calçad') || n.contains('calcad') || n.contains('tênis')) {
      return Icons.hiking_rounded;
    }
    if (n.contains('beleza') || n.contains('cuidado') || n.contains('perfum')) {
      return Icons.spa_outlined;
    }
    if (n.contains('eletrôn') ||
        n.contains('eletron') ||
        n.contains('tecnolog')) {
      return Icons.devices_rounded;
    }
    if (n.contains('bebida') ||
        n.contains('aliment') ||
        n.contains('gastronom')) {
      return Icons.restaurant_rounded;
    }
    if (n.contains('brinqued') || n.contains('infantil')) {
      return Icons.toys_outlined;
    }
    if (n.contains('escolar') || n.contains('livro')) {
      return Icons.menu_book_rounded;
    }
    if (n.contains('praia') || n.contains('lazer') || n.contains('sol')) {
      return Icons.wb_sunny_outlined;
    }
    if (n.contains('ventil') || n.contains('aquec')) {
      return Icons.air_rounded;
    }
    if (n.contains('artesan') || n.contains('cultur')) {
      return Icons.palette_outlined;
    }
    return Icons.local_mall_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final palette = CampaignVisualPalette.resolve(
      widget.campaign,
      Theme.of(context).brightness,
    );
    final stream = _publishedProductsStream;
    if (stream == null) {
      return _buildCampaignPage(context, const []);
    }

    return StreamBuilder<List<Product>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: palette.scaffoldBg,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Não foi possível carregar os produtos da campanha.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: palette.titleColor),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.accentOnSurface,
                        side: BorderSide(color: palette.borderColor),
                      ),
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
            backgroundColor: palette.scaffoldBg,
            body: Center(
              child: CircularProgressIndicator(color: palette.brandGreen),
            ),
          );
        }
        return _buildCampaignPage(context, snapshot.data!);
      },
    );
  }

  Widget _buildCampaignPage(
    BuildContext context,
    List<Product> publishedProducts,
  ) {
    final campaign = widget.campaign;
    if (campaign.id == 'campaign-consciencia-negra') {
      final selectedProductIds = {
        ...campaign.participantProductIds,
        ...campaign.featuredProductIds,
      };
      final participatingStores = campaign.participantStoreNames
          .map((store) => store.trim().toLowerCase())
          .where((store) => store.isNotEmpty)
          .toSet();
      final campaignProducts = publishedProducts
          .where((product) => product.ownerUid.trim().isNotEmpty)
          .where((product) {
            if (selectedProductIds.isNotEmpty) {
              return selectedProductIds.contains(product.id);
            }
            return participatingStores.isEmpty ||
                participatingStores.contains(
                  product.store.trim().toLowerCase(),
                );
          })
          .toList();

      return BlackAwarenessCampaignLayout(
        campaign: campaign,
        products: campaignProducts,
        onOpenMenu: widget.onOpenMenu,
        onSelectLocation: widget.onSelectLocation,
        onNavigateToSearch: widget.onNavigateToSearch,
        onNavigateToFavorites: widget.onNavigateToFavorites,
        onNavigateToOffers: widget.onNavigateToOffers,
        onNavigateToProfile: widget.onNavigateToProfile,
      );
    }

    final isPubliclyLaunched = campaign.isPubliclyVisible();
    final approvedIds = {
      ...campaign.approvedProductIds,
      ...campaign.participantProductIds,
      ...campaign.featuredProductIds,
    };

    final participatingStores = campaign.participantStoreNames
        .map((store) => store.trim().toLowerCase())
        .where((store) => store.isNotEmpty)
        .toSet();

    // Base de produtos pertencentes à campanha (antes dos filtros de categoria/loja).
    // Se a campanha pré-construída ainda não tiver produtos publicados no Firestore,
    // utiliza os produtos curados temáticos associados à campanha.
    final liveCampaignProducts = !isPubliclyLaunched
        ? const <Product>[]
        : publishedProducts.where((product) {
            if (product.ownerUid.trim().isEmpty) return false;
            if (approvedIds.isNotEmpty) {
              return approvedIds.contains(product.id);
            }
            if (participatingStores.isNotEmpty &&
                !participatingStores.contains(
                  product.store.trim().toLowerCase(),
                )) {
              return false;
            }
            if (campaign.relatedCategories.isEmpty) return true;
            return campaign.relatedCategories.any((category) {
              final normalizedCategory = category.toLowerCase();
              return product.category.toLowerCase().contains(
                    normalizedCategory,
                  ) ||
                  product.name.toLowerCase().contains(normalizedCategory) ||
                  product.description.toLowerCase().contains(normalizedCategory);
            });
          }).toList();

    final curatedFallback = isPubliclyLaunched && liveCampaignProducts.isEmpty
        ? CuratedCampaignProducts.forCampaign(campaign.id)
        : const <Product>[];
    final baseCampaignProducts = liveCampaignProducts.isNotEmpty
        ? liveCampaignProducts
        : curatedFallback;

    final filteredProducts = baseCampaignProducts.where((product) {
      if (_selectedCategoryFilter != null) {
        final category = _selectedCategoryFilter!.toLowerCase();
        final matchesCategory =
            product.category.toLowerCase().contains(category) ||
            product.name.toLowerCase().contains(category) ||
            product.description.toLowerCase().contains(category);
        if (!matchesCategory) return false;
      }
      if (_selectedStoreFilter != null) {
        if (product.store.trim().toLowerCase() !=
            _selectedStoreFilter!.trim().toLowerCase()) {
          return false;
        }
      }
      return true;
    }).toList();

    switch (_sortMode) {
      case _CampaignSortMode.featured:
        break;
      case _CampaignSortMode.lowestPrice:
        filteredProducts.sort(
          (a, b) => _parsePrice(a.price).compareTo(_parsePrice(b.price)),
        );
      case _CampaignSortMode.highestDiscount:
        filteredProducts.sort((a, b) => b.discount.compareTo(a.discount));
    }

    final participatingStoreNames =
        baseCampaignProducts.map((product) => product.store).toSet().toList()
          ..sort();

    final palette = CampaignVisualPalette.resolve(
      campaign,
      Theme.of(context).brightness,
    );
    final hasCallout = (campaign.calloutMessage ?? '').trim().isNotEmpty;
    final hasActiveFilters =
        _selectedCategoryFilter != null || _selectedStoreFilter != null;

    return Scaffold(
      backgroundColor: palette.scaffoldBg,
      // 1. TOPO INSTITUCIONAL eTem (PRESERVA O VERDE ORIGINAL DA MARCA)
      appBar: AppBar(
        backgroundColor: palette.surfaceBg,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leadingWidth: 42,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: palette.titleColor,
            size: 19,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            Image.asset(
              'assets/logo/etem-logo.png',
              width: 30,
              height: 30,
              fit: BoxFit.contain,
              semanticLabel: 'Logo eTem',
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'eTem',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: palette.isDark
                      ? const Color(0xFFF1F8F7)
                      : AppColors.darkTeal,
                  letterSpacing: -0.8,
                ),
              ),
            ),
            const SizedBox(width: 6),
            _buildTopThematicIcon(campaign, palette),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: InkWell(
              onTap: AppTheme.toggleThemeMode,
              borderRadius: BorderRadius.circular(18),
              child: Tooltip(
                message: palette.isDark ? 'Modo claro' : 'Modo escuro',
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: palette.subtleBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: palette.borderColor),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    palette.isDark
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    size: 17,
                    color: palette.titleColor,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: CartIconBadgeButton(
              size: 34,
              iconSize: 19,
              iconColor: palette.titleColor,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 118),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.location_on,
                    size: 15,
                    color: palette.brandGreen,
                  ),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      'Feira de Santana - BA',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: palette.titleColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: palette.borderColor, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 36),
        child: ResponsiveContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            // 2. BANNER TEMÁTICO PRINCIPAL VALORIZADO
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: _buildThematicBanner(
                campaign,
                palette,
                offerCount: baseCampaignProducts.length,
                storeCount: participatingStoreNames.length,
              ),
            ),

            // 3. MENSAGEM DE DESTAQUE / MANIFESTO DA TEMPORADA
            if (hasCallout) ...[
              const SizedBox(height: 14),
              _buildRelevanceCallout(campaign, palette),
            ],

            // 4. CATEGORIAS DA TEMPORADA (BOTÕES MODERNOS COM ÍCONES)
            if (campaign.relatedCategories.isNotEmpty) ...[
              const SizedBox(height: 22),
              _buildSectionHeading(
                title: 'Categorias da Temporada',
                icon: Icons.grid_view_rounded,
                palette: palette,
                trailing: _selectedCategoryFilter != null
                    ? _buildClearPill(
                        label: 'Limpar',
                        palette: palette,
                        onTap: () =>
                            setState(() => _selectedCategoryFilter = null),
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: campaign.relatedCategories.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(width: 9),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _buildCategoryPill(
                        label: 'Todas',
                        icon: Icons.auto_awesome_mosaic_rounded,
                        isSelected: _selectedCategoryFilter == null,
                        palette: palette,
                        onTap: () =>
                            setState(() => _selectedCategoryFilter = null),
                      );
                    }
                    final category = campaign.relatedCategories[index - 1];
                    final isSelected = _selectedCategoryFilter == category;
                    return _buildCategoryPill(
                      label: category,
                      icon: _categoryIcon(category),
                      isSelected: isSelected,
                      palette: palette,
                      onTap: () => setState(() {
                        _selectedCategoryFilter = isSelected ? null : category;
                      }),
                    );
                  },
                ),
              ),
            ],

            // 5. LOJAS PARTICIPANTES (INTERATIVAS PARA FILTRO RÁPIDO)
            if (participatingStoreNames.isNotEmpty) ...[
              const SizedBox(height: 22),
              _buildSectionHeading(
                title: 'Lojas Participantes',
                icon: Icons.storefront_rounded,
                palette: palette,
                trailing: _selectedStoreFilter != null
                    ? _buildClearPill(
                        label: 'Todas as lojas',
                        palette: palette,
                        onTap: () =>
                            setState(() => _selectedStoreFilter = null),
                      )
                    : _buildCountBadge(
                        '${participatingStoreNames.length} ${participatingStoreNames.length == 1 ? 'loja' : 'lojas'}',
                        palette: palette,
                      ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: participatingStoreNames.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final store = participatingStoreNames[index];
                    final isSelected = _selectedStoreFilter == store;
                    return _buildStoreChip(
                      store: store,
                      isSelected: isSelected,
                      palette: palette,
                      onTap: () => setState(() {
                        _selectedStoreFilter = isSelected ? null : store;
                      }),
                      onOpenStore: () =>
                          _openStoreProfile(store, publishedProducts),
                    );
                  },
                ),
              ),
            ],

            // 6. VITRINE DE OFERTAS DA TEMPORADA
            const SizedBox(height: 24),
            if (palette.isWinterTheme)
              _buildWinterProductsHeader(
                key: _offersSectionKey,
                palette: palette,
                offerCount: filteredProducts.length,
                hasActiveFilters: hasActiveFilters,
              )
            else
              Padding(
                key: _offersSectionKey,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            campaign.sectionTitle?.trim().isNotEmpty == true
                                ? campaign.sectionTitle!.trim()
                                : 'Ofertas da Temporada',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: palette.titleColor,
                              letterSpacing: -0.3,
                            ),
                          ),
                          if (hasActiveFilters) ...[
                            const SizedBox(height: 2),
                            Text(
                              [
                                ?_selectedCategoryFilter,
                                ?_selectedStoreFilter,
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: palette.accentOnSurface,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildCountBadge(
                      filteredProducts.length == 1
                          ? '1 oferta'
                          : '${filteredProducts.length} ofertas',
                      palette: palette,
                      highlighted: filteredProducts.isNotEmpty,
                    ),
                  ],
                ),
              ),

            if (filteredProducts.length > 1) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 34,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: _CampaignSortMode.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final mode = _CampaignSortMode.values[index];
                    final selected = _sortMode == mode;
                    return InkWell(
                      onTap: () => setState(() => _sortMode = mode),
                      borderRadius: BorderRadius.circular(999),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? palette.subtleBg : palette.surfaceBg,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: selected
                                ? (palette.isSacredTheme
                                      ? palette.goldAccent
                                      : palette.accentOnSurface)
                                : palette.borderColor,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              mode.icon,
                              size: 13.5,
                              color: selected
                                  ? palette.accentOnSurface
                                  : palette.mutedColor,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              mode.label,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: selected
                                    ? palette.titleColor
                                    : palette.mutedColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: 14),
            if (filteredProducts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildEmptyOffersState(
                  campaign: campaign,
                  palette: palette,
                  isPubliclyLaunched: isPubliclyLaunched,
                  hasActiveFilters: hasActiveFilters,
                ),
              )
            else if (palette.isWinterTheme && _winterHorizontalView)
              SizedBox(
                height: 318,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: filteredProducts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) => _WinterEditorialProductCard(
                    product: filteredProducts[index],
                    campaign: widget.campaign,
                    palette: palette,
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = ResponsiveContentContainer.gridColumnsFor(
                      constraints.maxWidth,
                    );
                    return GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      shrinkWrap: true,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisExtent: 328,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: filteredProducts.length,
                      itemBuilder: (context, index) {
                        return ProductCard(
                          product: filteredProducts[index],
                          campaign: widget.campaign,
                          surfaceColorOverride: palette.surfaceBg,
                          borderColorOverride: palette.borderColor,
                          subtleColorOverride: palette.subtleBg,
                          accentColorOverride: palette.accentOnSurface,
                          titleColorOverride: palette.titleColor,
                          mutedColorOverride: palette.mutedColor,
                        );
                      },
                    );
                  },
                ),
              ),
            if (palette.isWinterTheme) ...[
              const SizedBox(height: 18),
              _buildWinterEditorialHighlights(palette),
            ],
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildWinterProductsHeader({
    required Key key,
    required CampaignVisualPalette palette,
    required int offerCount,
    required bool hasActiveFilters,
  }) {
    final lineColor = palette.accentOnSurface.withValues(
      alpha: palette.isDark ? 0.35 : 0.28,
    );
    return Padding(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Container(height: 1, color: lineColor)),
              const SizedBox(width: 8),
              Icon(
                Icons.checkroom_rounded,
                size: 18,
                color: palette.accentOnSurface,
              ),
              const SizedBox(width: 6),
              Flexible(
                flex: 6,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: RichText(
                    maxLines: 1,
                    text: TextSpan(
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: palette.titleColor,
                        letterSpacing: -0.3,
                      ),
                      children: [
                        const TextSpan(text: 'Produtos da '),
                        TextSpan(
                          text: 'Campanha',
                          style: TextStyle(
                            color: palette.accentOnSurface,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: Container(height: 1, color: lineColor)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            hasActiveFilters
                ? [
                    ?_selectedCategoryFilter,
                    ?_selectedStoreFilter,
                  ].join(' · ')
                : 'Estilo, conforto e aquecimento para o seu inverno.',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: palette.mutedColor,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _buildCountBadge(
                  offerCount == 1 ? '1 oferta' : '$offerCount ofertas',
                  palette: palette,
                  highlighted: offerCount > 0,
                ),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: palette.surfaceBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: palette.borderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildWinterViewToggleChip(
                        label: 'Lado a lado',
                        icon: Icons.view_carousel_outlined,
                        selected: _winterHorizontalView,
                        palette: palette,
                        onTap: () =>
                            setState(() => _winterHorizontalView = true),
                      ),
                      const SizedBox(width: 2),
                      _buildWinterViewToggleChip(
                        label: 'Vertical',
                        icon: Icons.grid_view_rounded,
                        selected: !_winterHorizontalView,
                        palette: palette,
                        onTap: () =>
                            setState(() => _winterHorizontalView = false),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWinterViewToggleChip({
    required String label,
    required IconData icon,
    required bool selected,
    required CampaignVisualPalette palette,
    required VoidCallback onTap,
  }) {
    final activeBg = palette.accentOnSurface;
    final activeFg =
        ThemeData.estimateBrightnessForColor(activeBg) == Brightness.light
        ? const Color(0xFF051A2E)
        : Colors.white;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? activeFg : palette.mutedColor,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: selected ? activeFg : palette.mutedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWinterEditorialHighlights(CampaignVisualPalette palette) {
    Widget buildCard({
      required String leadWord,
      required String accentWord,
      required String subtitle,
      required IconData icon,
    }) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: palette.calloutGradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: palette.calloutBorder),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -6,
              bottom: -8,
              child: Icon(
                icon,
                size: 56,
                color: palette.accentOnSurface.withValues(
                  alpha: palette.isDark ? 0.14 : 0.12,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                    children: [
                      TextSpan(
                        text: '$leadWord ',
                        style: TextStyle(color: palette.goldAccent),
                      ),
                      TextSpan(
                        text: accentWord,
                        style: TextStyle(color: palette.accentOnSurface),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: palette.calloutTitleColor.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: buildCard(
              leadWord: 'Moda que',
              accentWord: 'aquece',
              subtitle: 'Estilo, conforto e qualidade em cada peça da estação.',
              icon: Icons.ac_unit_rounded,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: buildCard(
              leadWord: 'Inverno com',
              accentWord: 'identidade',
              subtitle: 'Seleção especial das lojas locais para o frio.',
              icon: Icons.checkroom_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading({
    required String title,
    required IconData icon,
    required CampaignVisualPalette palette,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: palette.subtleBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: palette.isSacredTheme
                    ? palette.goldAccent.withValues(alpha: 0.38)
                    : palette.borderColor,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 16,
              color: palette.isSacredTheme
                  ? palette.goldAccent
                  : palette.accentOnSurface,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: palette.titleColor,
                letterSpacing: -0.2,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing,
          ],
        ],
      ),
    );
  }

  Widget _buildCountBadge(
    String label, {
    required CampaignVisualPalette palette,
    bool highlighted = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: highlighted ? palette.subtleBg : palette.surfaceBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: highlighted && palette.isSacredTheme
              ? palette.goldAccent.withValues(alpha: 0.45)
              : palette.borderColor,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: highlighted ? palette.accentOnSurface : palette.mutedColor,
        ),
      ),
    );
  }

  Widget _buildClearPill({
    required String label,
    required CampaignVisualPalette palette,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: palette.subtleBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.close_rounded, size: 13, color: palette.accentOnSurface),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: palette.accentOnSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryPill({
    required String label,
    required IconData icon,
    required bool isSelected,
    required CampaignVisualPalette palette,
    required VoidCallback onTap,
  }) {
    final selectedBg = palette.isSacredTheme
        ? const Color(0xFF1E2B7A)
        : (palette.isDark ? palette.badgeBg : palette.bannerGradient.first);
    final selectedText = palette.isSacredTheme
        ? Colors.white
        : (palette.isDark ? palette.badgeText : Colors.white);
    final selectedIconColor = palette.isSacredTheme
        ? const Color(0xFFF6D365)
        : selectedText;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? selectedBg : palette.surfaceBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? (palette.isSacredTheme
                        ? const Color(0xFFF6D365)
                        : Colors.transparent)
                  : palette.borderColor,
              width: isSelected ? 1.3 : 1.0,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: selectedBg.withValues(
                        alpha: palette.isDark ? 0.35 : 0.22,
                      ),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected
                    ? selectedIconColor
                    : (palette.isSacredTheme
                          ? palette.goldAccent
                          : palette.accentOnSurface),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? selectedText : palette.titleColor,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStoreChip({
    required String store,
    required bool isSelected,
    required CampaignVisualPalette palette,
    required VoidCallback onTap,
    required VoidCallback onOpenStore,
  }) {
    final selectedBg = palette.isSacredTheme
        ? const Color(0xFF1E2B7A)
        : palette.bannerGradient.first;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
          decoration: BoxDecoration(
            color: isSelected ? selectedBg : palette.surfaceBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? (palette.isSacredTheme
                        ? const Color(0xFFF6D365)
                        : palette.headlineAccent)
                  : palette.borderColor,
            ),
            boxShadow: palette.isDark || isSelected
                ? const []
                : const [
                    BoxShadow(
                      color: Color(0x07073B3A),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: isSelected
                    ? Colors.white.withValues(alpha: 0.18)
                    : palette.subtleBg,
                child: Text(
                  store.substring(0, 1).toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isSelected
                        ? (palette.isSacredTheme
                              ? const Color(0xFFF6D365)
                              : Colors.white)
                        : palette.accentOnSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                store,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : palette.titleColor,
                ),
              ),
              const SizedBox(width: 4),
              Tooltip(
                message: 'Abrir perfil da loja',
                child: InkWell(
                  onTap: onOpenStore,
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.9)
                          : palette.accentOnSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Estado vazio elegante e temático com ilustração sutil e ação contextual.
  Widget _buildEmptyOffersState({
    required Campaign campaign,
    required CampaignVisualPalette palette,
    required bool isPubliclyLaunched,
    required bool hasActiveFilters,
  }) {
    final String title;
    final String subtitle;
    if (hasActiveFilters) {
      title = 'Nenhuma oferta neste filtro';
      subtitle =
          'Experimente limpar os filtros de categoria ou loja para ver todas as ofertas disponíveis nesta temporada.';
    } else if (!isPubliclyLaunched) {
      title = 'Temporada em preparação';
      subtitle = campaign.effectiveLaunchDate != null
          ? 'Esta temporada será lançada oficialmente em '
                '${campaign.effectiveLaunchDate!.day.toString().padLeft(2, '0')}/'
                '${campaign.effectiveLaunchDate!.month.toString().padLeft(2, '0')}/'
                '${campaign.effectiveLaunchDate!.year}. Os lojistas locais estão selecionando suas melhores ofertas.'
          : 'As lojas participantes estão enviando seus produtos para curadoria. Em breve a vitrine estará disponível.';
    } else {
      title = 'Ofertas especiais chegando em breve';
      subtitle =
          'Os lojistas locais ainda estão finalizando a curadoria de produtos para ${campaign.title}. Volte em breve para conferir as novidades.';
    }

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.calloutGradient,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: palette.isSacredTheme
              ? palette.goldAccent.withValues(alpha: 0.36)
              : palette.borderColor,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: palette.isDark ? 0.55 : 0.72,
                child: CampaignShapesBackdrop(
                  shape: campaign.effectiveVisualShape,
                  primaryColor: palette.goldAccent,
                  secondaryColor: palette.accentOnSurface,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Medalhão temático ilustrado
                Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: palette.bannerGradient,
                    ),
                    border: Border.all(
                      color: palette.headlineAccent.withValues(alpha: 0.75),
                      width: 1.6,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: palette.bannerGradient.first.withValues(
                          alpha: 0.28,
                        ),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    hasActiveFilters
                        ? Icons.filter_alt_off_rounded
                        : (palette.isSacredTheme
                              ? Icons.auto_awesome_rounded
                              : campaign.iconData),
                    size: 28,
                    color: palette.headlineAccent,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: palette.titleColor,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.mutedColor,
                      fontSize: 13,
                      height: 1.42,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (hasActiveFilters) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.brandGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                    ),
                    onPressed: () => setState(() {
                      _selectedCategoryFilter = null;
                      _selectedStoreFilter = null;
                    }),
                    icon: const Icon(Icons.refresh_rounded, size: 17),
                    label: const Text(
                      'Ver todas as ofertas',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Ícone temático exibido no topo adaptativo ao lado do logo "eTem".
  Widget _buildTopThematicIcon(
    Campaign campaign,
    CampaignVisualPalette palette,
  ) {
    final normalized = '${campaign.id} ${campaign.title}'.toLowerCase();
    if (palette.isSacredTheme) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: palette.subtleBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: palette.goldAccent.withValues(alpha: 0.45),
          ),
        ),
        child: Icon(
          Icons.auto_awesome_rounded,
          size: 13,
          color: palette.goldAccent,
        ),
      );
    }
    if (normalized.contains('inverno') ||
        normalized.contains('verao') ||
        normalized.contains('verão') ||
        normalized.contains('natal')) {
      return Icon(
        campaign.iconData,
        size: 16,
        color: palette.accentOnSurface,
      );
    }
    if (campaign.iconEmoji.trim().isNotEmpty) {
      return Text(campaign.iconEmoji, style: const TextStyle(fontSize: 14));
    }
    return Icon(campaign.iconData, size: 16, color: palette.accentOnSurface);
  }

  Widget? _buildBannerBackgroundImage(Campaign campaign) {
    if (!campaign.useBannerImage) return null;
    if (campaign.bannerImageData != null &&
        campaign.bannerImageData!.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(campaign.bannerImageData!),
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
        );
      } catch (_) {}
    }
    final resolved = resolveCampaignBannerSource(campaign);
    final url = resolved.isNotEmpty ? resolved : campaign.cardImageUrl;
    if (url.isNotEmpty) {
      return buildCampaignSourceImage(
        url,
        fit: BoxFit.cover,
        alignment: Alignment.centerRight,
        fallbackBuilder: (_) => const SizedBox.shrink(),
      );
    }
    return null;
  }

  Widget _buildRelevanceCallout(
    Campaign campaign,
    CampaignVisualPalette palette,
  ) {
    final message = campaign.calloutMessage?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: palette.calloutGradient,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: palette.calloutBorder),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.65,
                  child: CampaignShapesBackdrop(
                    shape: campaign.effectiveVisualShape,
                    primaryColor: palette.goldAccent,
                    secondaryColor: palette.calloutBorder,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: palette.surfaceBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.calloutBorder),
                    ),
                    alignment: Alignment.center,
                    child: palette.isSacredTheme
                        ? Icon(
                            Icons.auto_awesome_rounded,
                            color: palette.goldAccent,
                            size: 20,
                          )
                        : campaign.iconEmoji.trim().isNotEmpty
                        ? Text(
                            campaign.iconEmoji,
                            style: const TextStyle(fontSize: 19),
                          )
                        : Icon(
                            campaign.iconData,
                            color: palette.accentOnSurface,
                            size: 20,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      message,
                      style: TextStyle(
                        color: palette.calloutTitleColor,
                        fontSize: 13.2,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _campaignPeriodBadge(Campaign campaign) {
    final start = campaign.startDate;
    final end = campaign.endDate;
    String fmt(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
    if (start != null && end != null) return '${fmt(start)} a ${fmt(end)}';
    if (end != null) return 'Até ${fmt(end)}';
    if (campaign.isOpenForRegistrations()) return 'Inscrições abertas';
    return null;
  }

  /// Constrói o banner temático principal com imagem valorizada, degradê elegante,
  /// detalhes dourados discretos e hierarquia editorial clara.
  Widget _buildThematicBanner(
    Campaign campaign,
    CampaignVisualPalette palette, {
    required int offerCount,
    required int storeCount,
  }) {
    final backgroundImage = _buildBannerBackgroundImage(campaign);
    final periodLabel = _campaignPeriodBadge(campaign);
    final rawHeadline = campaign.headline.trim().isNotEmpty
        ? campaign.headline.trim()
        : campaign.title.trim();
    final description = campaign.description.trim();

    final ctaBg = palette.isSacredTheme
        ? const Color(0xFFF6D365)
        : (palette.isDark ? palette.surfaceBg : Colors.white);
    final ctaText = palette.isSacredTheme
        ? const Color(0xFF0B1540)
        : (palette.isDark
              ? palette.headlineAccent
              : palette.bannerGradient.first);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.bannerGradient,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: palette.isSacredTheme
              ? palette.goldAccent.withValues(
                  alpha: palette.isDark ? 0.55 : 0.45,
                )
              : palette.isDark
              ? palette.borderColor
              : Colors.white.withValues(alpha: 0.18),
          width: palette.isSacredTheme ? 1.25 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.bannerGradient.first.withValues(
              alpha: palette.isDark ? 0.42 : 0.24,
            ),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (backgroundImage != null) ...[
            Positioned.fill(child: backgroundImage),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: palette.isSacredTheme
                        ? [
                            palette.bannerGradient.first.withValues(alpha: 0.94),
                            palette.bannerGradient[1].withValues(alpha: 0.78),
                            palette.bannerGradient.last.withValues(alpha: 0.34),
                            Colors.transparent,
                          ]
                        : [
                            palette.bannerGradient.first.withValues(alpha: 0.92),
                            palette.bannerGradient.first.withValues(alpha: 0.68),
                            palette.bannerGradient.last.withValues(alpha: 0.28),
                            Colors.transparent,
                          ],
                    stops: const [0.0, 0.44, 0.76, 1.0],
                  ),
                ),
              ),
            ),
          ],

          // Elementos decorativos sutis (estrelas, brilhos, arabescos e florais)
          Positioned.fill(
            child: IgnorePointer(
              child: CampaignShapesBackdrop(
                shape: campaign.effectiveVisualShape,
                primaryColor: palette.headlineAccent,
                secondaryColor: Colors.white,
              ),
            ),
          ),

          // Filete dourado sutil no topo para campanhas especiais
          if (palette.isSacredTheme)
            Positioned(
              top: 0,
              left: 24,
              right: 24,
              child: Container(
                height: 2,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      const Color(0xFFF6D365).withValues(alpha: 0.78),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (campaign.tag.trim().isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: palette.badgeBg.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: palette.isSacredTheme
                                ? const Color(0xFFF6D365).withValues(alpha: 0.65)
                                : Colors.white.withValues(alpha: 0.26),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              palette.isSacredTheme
                                  ? Icons.auto_awesome_rounded
                                  : campaign.iconData,
                              size: 12,
                              color: palette.badgeText,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              campaign.tag.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.badgeText,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (periodLabel != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 11,
                              color: Colors.white.withValues(alpha: 0.90),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              periodLabel,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.94),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 14),

                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: CampaignStyledHeadline(
                    text: rawHeadline,
                    highlightColor: palette.headlineAccent,
                    baseColor: palette.bannerTextColor,
                    baseFontSize: 23,
                    accentFontSize: 25,
                    splitTwoWordsOnNewLine: false,
                    maxLines: 3,
                    shadows: const [
                      Shadow(
                        color: Color(0x66000000),
                        blurRadius: 10,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),

                if (description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 310),
                    child: Text(
                      description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.bannerTextColor.withValues(alpha: 0.92),
                        fontSize: 13,
                        height: 1.38,
                        fontWeight: FontWeight.w500,
                        shadows: const [
                          Shadow(
                            color: Color(0x55000000),
                            blurRadius: 6,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _scrollToOffers,
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: ctaBg,
                            borderRadius: BorderRadius.circular(999),
                            border: !palette.isSacredTheme && palette.isDark
                                ? Border.all(
                                    color: palette.headlineAccent.withValues(
                                      alpha: 0.55,
                                    ),
                                  )
                                : null,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.22),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                campaign.actionLabel.trim().isNotEmpty
                                    ? campaign.actionLabel.trim()
                                    : 'Ver ofertas',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: ctaText,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.arrow_downward_rounded,
                                size: 15,
                                color: ctaText,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (offerCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Text(
                          storeCount > 0
                              ? '$offerCount ofertas · $storeCount lojas'
                              : '$offerCount ofertas',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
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
    );
  }
}

/// Card editorial vertical estreito para o carrossel "Lado a lado" da campanha
/// Temporada de Inverno, adaptado aos modos claro e escuro.
class _WinterEditorialProductCard extends StatelessWidget {
  const _WinterEditorialProductCard({
    required this.product,
    required this.campaign,
    required this.palette,
  });

  final Product product;
  final Campaign campaign;
  final CampaignVisualPalette palette;

  void _openDetail(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailPage(
          product: product,
          campaign: campaign,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = product.imageUrl.trim();
    return SizedBox(
      width: 168,
      child: Material(
        color: palette.surfaceBg,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openDetail(context),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: palette.borderColor, width: 1.1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (imageUrl.isNotEmpty)
                        imageUrl.startsWith('assets/')
                            ? Image.asset(
                                imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _fallbackImage(),
                              )
                            : Image.network(
                                imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _fallbackImage(),
                              )
                      else
                        _fallbackImage(),
                      if (product.discount > 0)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: palette.badgeBg.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: palette.accentOnSurface.withValues(
                                  alpha: 0.45,
                                ),
                              ),
                            ),
                            child: Text(
                              '-${product.discount}%',
                              style: TextStyle(
                                color: palette.badgeText,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        left: 6,
                        right: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.62),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            product.store,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                  child: Column(
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.titleColor,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        product.price,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.accentOnSurface,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 32,
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              addProductToCartWithFeedback(context, product),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.titleColor,
                            backgroundColor: palette.subtleBg,
                            side: BorderSide(
                              color: palette.accentOnSurface.withValues(
                                alpha: palette.isDark ? 0.55 : 0.40,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          icon: Icon(
                            Icons.shopping_cart_outlined,
                            size: 13.5,
                            color: palette.accentOnSurface,
                          ),
                          label: const Text(
                            'Comprar agora',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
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

  Widget _fallbackImage() => Container(
    color: palette.subtleBg,
    alignment: Alignment.center,
    child: Icon(
      Icons.checkroom_rounded,
      size: 40,
      color: palette.accentOnSurface.withValues(alpha: 0.7),
    ),
  );
}
