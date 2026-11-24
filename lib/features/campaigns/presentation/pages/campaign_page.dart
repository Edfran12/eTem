import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../cart/presentation/widgets/cart_feedback.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../../product_search/presentation/widgets/product_card.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../domain/entities/campaign.dart';
import '../widgets/campaign_visual_style.dart';
import 'black_awareness_campaign_layout.dart';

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
  String? _selectedCategoryFilter;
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
              child: CircularProgressIndicator(color: palette.accentOnSurface),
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

    final filteredProducts = !isPubliclyLaunched
        ? const <Product>[]
        : publishedProducts.where((product) {
            if (product.ownerUid.trim().isEmpty) return false;
            if (approvedIds.isNotEmpty) {
              if (!approvedIds.contains(product.id)) return false;
              if (_selectedCategoryFilter != null) {
                final category = _selectedCategoryFilter!.toLowerCase();
                return product.category.toLowerCase().contains(category) ||
                    product.name.toLowerCase().contains(category);
              }
              return true;
            }
            if (participatingStores.isNotEmpty &&
                !participatingStores.contains(
                  product.store.trim().toLowerCase(),
                )) {
              return false;
            }
            if (_selectedCategoryFilter != null) {
              final category = _selectedCategoryFilter!.toLowerCase();
              return product.category.toLowerCase().contains(category) ||
                  product.name.toLowerCase().contains(category) ||
                  product.description.toLowerCase().contains(category);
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
    final participatingStoreNames =
        filteredProducts.map((product) => product.store).toSet().toList()
          ..sort();
    final palette = CampaignVisualPalette.resolve(
      campaign,
      Theme.of(context).brightness,
    );
    final hasCallout = (campaign.calloutMessage ?? '').trim().isNotEmpty;

    return Scaffold(
      backgroundColor: palette.scaffoldBg,
      // 1. TOPO ADAPTATIVO COM LOGO eTem + ÍCONE TEMÁTICO + TEMA + LOCALIZAÇÃO
      appBar: AppBar(
        backgroundColor: palette.surfaceBg,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leadingWidth: 40,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: palette.titleColor,
            size: 20,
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
                  color: palette.titleColor,
                  letterSpacing: -0.8,
                ),
              ),
            ),
            const SizedBox(width: 4),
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
                    color: palette.accentOnSurface,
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
        padding: const EdgeInsets.only(bottom: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 2. BANNER TEMÁTICO ADAPTATIVO (CORES, FORMAS E TÍTULO DE RELEVÂNCIA)
            _buildThematicBanner(campaign, palette),

            if (hasCallout) ...[
              const SizedBox(height: 16),
              _buildRelevanceCallout(campaign, palette),
            ],

            const SizedBox(height: 20),

            // Categorias Selecionadas para Esta Temporada
            if (campaign.relatedCategories.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: palette.subtleBg,
                        shape: BoxShape.circle,
                        border: palette.isDark
                            ? Border.all(color: palette.borderColor)
                            : null,
                      ),
                      child: Icon(
                        campaign.iconData,
                        size: 16,
                        color: palette.accentOnSurface,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Categorias da Temporada',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: palette.titleColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 38,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: campaign.relatedCategories.length + 1,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final selectedChipBg = palette.isDark
                        ? palette.badgeBg
                        : palette.bannerGradient.first;
                    final selectedChipText = palette.isDark
                        ? palette.badgeText
                        : Colors.white;
                    if (index == 0) {
                      final isAll = _selectedCategoryFilter == null;
                      return ChoiceChip(
                        selected: isAll,
                        label: const Text('Todas'),
                        showCheckmark: false,
                        backgroundColor: palette.surfaceBg,
                        selectedColor: selectedChipBg,
                        side: BorderSide(
                          color: isAll
                              ? Colors.transparent
                              : palette.borderColor,
                        ),
                        labelStyle: TextStyle(
                          color: isAll ? selectedChipText : palette.titleColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedCategoryFilter = null),
                      );
                    }
                    final cat = campaign.relatedCategories[index - 1];
                    final isSelected = _selectedCategoryFilter == cat;
                    return ChoiceChip(
                      selected: isSelected,
                      label: Text(cat),
                      showCheckmark: false,
                      backgroundColor: palette.surfaceBg,
                      selectedColor: selectedChipBg,
                      side: BorderSide(
                        color: isSelected
                            ? Colors.transparent
                            : palette.borderColor,
                      ),
                      labelStyle: TextStyle(
                        color: isSelected
                            ? selectedChipText
                            : palette.titleColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _selectedCategoryFilter = isSelected ? null : cat;
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Lojas Participantes
            if (participatingStoreNames.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(
                      Icons.storefront_rounded,
                      size: 20,
                      color: palette.accentOnSurface,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Lojas Participantes',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: palette.titleColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: participatingStoreNames.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final store = participatingStoreNames[index];
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surfaceBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: palette.borderColor),
                        boxShadow: palette.isDark
                            ? const []
                            : const [
                                BoxShadow(
                                  color: Color(0x06073B3A),
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: palette.subtleBg,
                            child: Text(
                              store.substring(0, 1).toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: palette.accentOnSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            store,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: palette.titleColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Vitrine de Produtos da Temporada
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      campaign.sectionTitle ?? 'Produtos da Temporada',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: palette.titleColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${filteredProducts.length} itens encontrados',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: palette.mutedColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: filteredProducts.isEmpty
                  ? Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: palette.surfaceBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: palette.borderColor),
                      ),
                      child: Text(
                        !isPubliclyLaunched
                            ? (campaign.effectiveLaunchDate != null
                                  ? 'Esta temporada será lançada oficialmente em '
                                        '${campaign.effectiveLaunchDate!.day.toString().padLeft(2, '0')}/'
                                        '${campaign.effectiveLaunchDate!.month.toString().padLeft(2, '0')}/'
                                        '${campaign.effectiveLaunchDate!.year}.'
                                  : 'Esta temporada ainda está em preparação para lançamento público.')
                            : 'As lojas participantes ainda não publicaram produtos nesta campanha.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.mutedColor,
                          fontSize: 13,
                        ),
                      ),
                    )
                  : GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      shrinkWrap: true,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisExtent: 320,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                      itemCount: filteredProducts.length,
                      itemBuilder: (context, index) {
                        return ProductCard(product: filteredProducts[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// Ícone temático exibido no topo adaptativo ao lado do logo "eTem".
  Widget _buildTopThematicIcon(
    Campaign campaign,
    CampaignVisualPalette palette,
  ) {
    final normalized = '${campaign.id} ${campaign.title}'.toLowerCase();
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
              child: CampaignShapesBackdrop(
                shape: campaign.effectiveVisualShape,
                primaryColor: palette.headlineAccent,
                secondaryColor: palette.calloutBorder,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: palette.surfaceBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.calloutBorder),
                    ),
                    alignment: Alignment.center,
                    child: campaign.iconEmoji.trim().isNotEmpty
                        ? Text(
                            campaign.iconEmoji,
                            style: const TextStyle(fontSize: 20),
                          )
                        : Icon(
                            campaign.iconData,
                            color: palette.accentOnSurface,
                            size: 22,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      message,
                      style: TextStyle(
                        color: palette.calloutTitleColor,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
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

  /// Constrói o banner temático com paleta, título de relevância em destaque e formas exclusivas.
  Widget _buildThematicBanner(
    Campaign campaign,
    CampaignVisualPalette palette,
  ) {
    final backgroundImage = _buildBannerBackgroundImage(campaign);
    final pillBg = palette.isDark ? palette.surfaceBg : Colors.white;
    final pillTextColor = palette.isDark
        ? palette.headlineAccent
        : palette.bannerGradient.first;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.bannerGradient,
        ),
        border: palette.isDark
            ? Border(
                bottom: BorderSide(color: palette.borderColor),
              )
            : null,
        boxShadow: palette.isDark
            ? const []
            : const [
                BoxShadow(
                  color: Color(0x18073B3A),
                  blurRadius: 12,
                  offset: Offset(0, 4),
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
                    colors: [
                      palette.bannerGradient.first.withValues(alpha: 0.92),
                      palette.bannerGradient.first.withValues(alpha: 0.72),
                      palette.bannerGradient.last.withValues(alpha: 0.42),
                    ],
                  ),
                ),
              ),
            ),
          ],

          Positioned.fill(
            child: CampaignShapesBackdrop(
              shape: campaign.effectiveVisualShape,
              primaryColor: palette.headlineAccent,
              secondaryColor: Colors.white,
            ),
          ),

          Positioned(
            right: 14,
            bottom: 12,
            child: IgnorePointer(
              child: Icon(
                campaign.iconData,
                size: 74,
                color: palette.headlineAccent.withValues(alpha: 0.24),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (campaign.tag.trim().isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: palette.badgeBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      campaign.tag.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.badgeText,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                CampaignStyledHeadline(
                  text: campaign.headline,
                  highlightColor: palette.headlineAccent,
                  baseColor: Colors.white,
                  baseFontSize: 22,
                  accentFontSize: 24,
                  splitTwoWordsOnNewLine: false,
                  maxLines: 3,
                ),

                const SizedBox(height: 8),

                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Text(
                    campaign.description,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 12.5,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Explorando ofertas da ${campaign.title}!',
                          ),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: AppColors.darkTeal,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(24),
                        border: palette.isDark
                            ? Border.all(
                                color: palette.headlineAccent.withValues(
                                  alpha: 0.55,
                                ),
                              )
                            : null,
                        boxShadow: palette.isDark
                            ? const []
                            : const [
                                BoxShadow(
                                  color: Color(0x22000000),
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                ),
                              ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              campaign.actionLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: pillTextColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                            color: pillTextColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
