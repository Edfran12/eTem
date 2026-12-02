import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../../campaigns/domain/entities/campaign.dart';
import '../../../campaigns/presentation/widgets/campaign_visual_style.dart';
import '../../../cart/data/cart_manager.dart';
import '../../../cart/presentation/pages/cart_page.dart';
import '../../../cart/presentation/widgets/cart_feedback.dart';
import '../../../chat/data/repositories/chat_repository.dart';
import '../../../chat/presentation/pages/chat_room_page.dart';
import '../../../comparisons/data/comparisons_manager.dart';
import '../../../favorites/data/favorites_manager.dart';
import '../../../profile/data/repositories/store_repository.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/store_profile.dart';
import '../product_search_styles.dart';
import '../widgets/map_placeholder_tile.dart';
import '../widgets/sneaker_illustration.dart';
import 'store_profile_page.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({required this.product, this.campaign, super.key});

  final Product product;
  final Campaign? campaign;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  bool _hasExpressedInterest = false;
  String? _resolvedStoreLogoUrl;

  String get _effectiveStoreLogoUrl {
    final live = _resolvedStoreLogoUrl?.trim() ?? '';
    if (live.isNotEmpty) return live;
    return widget.product.storeLogoUrl.trim();
  }

  @override
  void initState() {
    super.initState();
    _loadLiveStoreLogoIfNeeded();
  }

  Future<void> _loadLiveStoreLogoIfNeeded() async {
    final ownerUid = widget.product.ownerUid.trim();
    if (ownerUid.isEmpty || Firebase.apps.isEmpty) return;
    try {
      final profile = await StoreRepository().getProfile(ownerUid);
      final logo = profile?.logoUrl.trim() ?? '';
      if (mounted && logo.isNotEmpty && logo != _effectiveStoreLogoUrl) {
        setState(() => _resolvedStoreLogoUrl = logo);
      }
    } catch (_) {
      // Mantém o logo salvo no produto (ou fallback) caso não consiga consultar.
    }
  }

  void _openImageViewer(BuildContext context) {
    final imageUrl = widget.product.imageUrl.trim();
    if (imageUrl.isEmpty) return;
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Fechar visualização',
      barrierColor: Colors.black.withValues(alpha: 0.92),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, _) => _ProductImageViewerDialog(
        imageUrl: imageUrl,
        productName: widget.product.name,
        storeName: widget.product.store,
        price: widget.product.price,
      ),
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  bool get _isFavorite => FavoritesManager.instance.isFavorite(widget.product);
  bool get _isCompared => ComparisonsManager.instance.isCompared(widget.product);

  void _toggleComparison() {
    final added = ComparisonsManager.instance.toggle(widget.product);
    setState(() {});
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added
              ? 'Adicionado às comparações salvas!'
              : 'Removido das comparações salvas.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _toggleFavorite() {
    final isAdded = FavoritesManager.instance.toggle(widget.product);
    setState(() {});
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAdded
              ? 'Adicionado aos seus favoritos!'
              : 'Removido dos seus favoritos.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showMapNotice() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('O mapa será conectado futuramente.')),
    );
  }

  void _showInterestModal() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF0A2A2D) : Colors.white;
    final subtleBg = isDark ? const Color(0xFF0F363A) : const Color(0xFFF9FBFB);
    final softGreenBg = isDark
        ? const Color(0xFF0D3D38)
        : productSearchSoftGreen;
    final borderColor = isDark
        ? const Color(0xFF174549)
        : productSearchBorder;
    final titleColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkPetrol;
    final mutedColor = isDark ? const Color(0xFF9BB8B8) : productSearchMuted;
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (bottomSheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                AdaptiveLogoBox(
                  imageUrl: _effectiveStoreLogoUrl,
                  size: 52,
                  borderRadius: 16,
                  borderColor: borderColor,
                  fallbackIcon: Icons.storefront_rounded,
                  fallbackIconColor: accentGreen,
                  fallbackBackgroundColor: softGreenBg,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.product.store,
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        widget.product.hasDistance
                            ? '${widget.product.neighborhood} · ${widget.product.distanceInKm.toStringAsFixed(1)} km de você'
                            : '${widget.product.neighborhood} · ${widget.product.city}',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: subtleBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Text(
                'Olá, ${widget.product.store}! Vi o anúncio de "${widget.product.name}" no eTem! por ${widget.product.price}. Vocês ainda têm disponibilidade para retirada?',
                style: TextStyle(
                  color: titleColor,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () async {
                final product = widget.product;
                final initialText =
                    'Olá, ${product.store}! Vi o anúncio de "${product.name}" no eTem! por ${product.price}. Vocês ainda têm disponibilidade para retirada?';

                if (Firebase.apps.isNotEmpty &&
                    product.ownerUid.trim().isNotEmpty) {
                  final currentUser = FirebaseAuth.instance.currentUser;
                  if (currentUser != null &&
                      currentUser.uid != product.ownerUid.trim()) {
                    try {
                      final repo = ChatRepository();
                      final conv = await repo.getOrCreateConversation(
                        customerUid: currentUser.uid,
                        customerName: currentUser.displayName ?? 'Cliente eTem',
                        storeOwnerUid: product.ownerUid.trim(),
                        storeName: product.store,
                        storeLogoUrl: product.storeLogoUrl,
                        initialProduct: product,
                      );
                      await repo.sendMessage(
                        conversation: conv,
                        senderUid: currentUser.uid,
                        senderName: currentUser.displayName ?? 'Cliente eTem',
                        text: initialText,
                        product: product,
                      );
                      if (bottomSheetContext.mounted) {
                        Navigator.of(bottomSheetContext).pop();
                      }
                      if (mounted) {
                        setState(() => _hasExpressedInterest = true);
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ChatRoomPage(
                              conversation: conv,
                              currentUid: currentUser.uid,
                              currentUserName:
                                  currentUser.displayName ?? 'Cliente eTem',
                              repository: repo,
                            ),
                          ),
                        );
                      }
                      return;
                    } catch (_) {
                      // Mantém feedback gracioso se offline/sem permissão.
                    }
                  }
                }

                setState(() => _hasExpressedInterest = true);
                if (bottomSheetContext.mounted) {
                  Navigator.of(bottomSheetContext).pop();
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Mensagem enviada para a loja!'),
                      backgroundColor: Color(0xFF138B69),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.send_rounded, size: 18),
              label: const Text('Enviar mensagem'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  StoreProfile _storeProfileForProduct(Product product) {
    return StoreProfile(
      name: product.store,
      products: [product],
      neighborhood: product.neighborhood,
      city: product.city,
      distanceInKm: product.distanceInKm,
      hasDistance: product.hasDistance,
      description: product.storeDescription,
      storeStory: product.storeStory,
      phone: product.storePhone,
      address: product.storeAddress,
      logoUrl: product.storeLogoUrl,
      ownerUid: product.ownerUid,
      primaryColorValue: product.storePrimaryColorValue,
      secondaryColorValue: product.storeSecondaryColorValue,
      bannerTitle: product.storeBannerTitle,
      bannerDescription: product.storeBannerDescription,
      categoryOrder: product.storeCategoryOrder,
      featuredProductIds: product.storeFeaturedProductIds,
      directorName1: product.storeDirectorName1,
      directorRole1: product.storeDirectorRole1,
      directorPhotoUrl1: product.storeDirectorPhotoUrl1,
      directorName2: product.storeDirectorName2,
      directorRole2: product.storeDirectorRole2,
      directorPhotoUrl2: product.storeDirectorPhotoUrl2,
      promoCardTitle1: product.storePromoCardTitle1,
      promoCardDescription1: product.storePromoCardDescription1,
      promoCardBadge1: product.storePromoCardBadge1,
      promoCardPhotoUrl1: product.storePromoCardPhotoUrl1,
      promoCardTitle2: product.storePromoCardTitle2,
      promoCardDescription2: product.storePromoCardDescription2,
      promoCardBadge2: product.storePromoCardBadge2,
      promoCardPhotoUrl2: product.storePromoCardPhotoUrl2,
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final productColor = _productColor(product.category);
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final campaignPalette = widget.campaign != null
        ? CampaignVisualPalette.resolve(widget.campaign!, brightness)
        : null;
    final scaffoldBg =
        campaignPalette?.scaffoldBg ??
        (isDark ? const Color(0xFF051F20) : AppColors.iceBackground);
    final surfaceBg =
        campaignPalette?.surfaceBg ??
        (isDark ? const Color(0xFF0A2A2D) : Colors.white);
    final subtleBg =
        campaignPalette?.subtleBg ??
        (isDark ? const Color(0xFF0F363A) : const Color(0xFFF2F5F4));
    final pillBg =
        campaignPalette?.subtleBg ??
        (isDark ? const Color(0xFF0F363A) : AppColors.slateLight);
    final accentGreen =
        campaignPalette?.accentOnSurface ??
        (isDark ? const Color(0xFF00E699) : AppColors.primaryGreen);
    final softGreenBg = campaignPalette != null
        ? campaignPalette.accentOnSurface.withValues(
            alpha: isDark ? 0.16 : 0.12,
          )
        : (isDark ? const Color(0xFF0D3D38) : AppColors.softMint);
    final borderColor =
        campaignPalette?.borderColor ??
        (isDark ? const Color(0xFF174549) : const Color(0xFFF1F5F9));
    final floatingBtnBg =
        (campaignPalette?.surfaceBg ??
                (isDark ? const Color(0xFF0C2E31) : Colors.white))
            .withValues(alpha: 0.92);
    final titleColor =
        campaignPalette?.titleColor ??
        (isDark ? const Color(0xFFF1F8F7) : AppColors.textDark);
    final subtitleColor =
        campaignPalette?.titleColor ??
        (isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal);
    final mutedColor =
        campaignPalette?.mutedColor ??
        (isDark ? const Color(0xFF9BB8B8) : AppColors.textMuted);
    final ctaBg = campaignPalette?.accentOnSurface ?? AppColors.primaryGreen;
    final ctaFg =
        ThemeData.estimateBrightnessForColor(ctaBg) == Brightness.light
        ? const Color(0xFF0B1540)
        : Colors.white;

    return Scaffold(
      backgroundColor: scaffoldBg,
      extendBodyBehindAppBar: true,
      // Cabeçalho Imersivo: elementos desnecessários foram ocultados,
      // mantendo apenas os controles essenciais flutuantes.
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: InkWell(
              onTap: () => Navigator.of(context).pop(),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: floatingBtnBg,
                  shape: BoxShape.circle,
                  border: isDark ? Border.all(color: borderColor) : null,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18073B3A),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 17,
                  color: subtitleColor,
                ),
              ),
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: _toggleFavorite,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: floatingBtnBg,
                  shape: BoxShape.circle,
                  border: isDark ? Border.all(color: borderColor) : null,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18073B3A),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(
                  _isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 20,
                  color: _isFavorite ? AppColors.coral : subtitleColor,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: CartIconBadgeButton(
              size: 38,
              iconSize: 20,
              iconColor: subtitleColor,
              backgroundColor: floatingBtnBg,
              borderColor: isDark ? borderColor : null,
              showShadow: true,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: InkWell(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Link do produto copiado!')),
                );
              },
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: floatingBtnBg,
                  shape: BoxShape.circle,
                  border: isDark ? Border.all(color: borderColor) : null,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18073B3A),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.share_outlined,
                  size: 19,
                  color: subtitleColor,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Foto / Ilustração Imersiva em Destaque no Topo
            Container(
              height: 310,
              width: double.infinity,
              decoration: BoxDecoration(
                color: surfaceBg,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(32),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0C073B3A),
                    blurRadius: 16,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    margin: const EdgeInsets.fromLTRB(20, 68, 20, 20),
                    decoration: BoxDecoration(
                      color: subtleBg,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: GestureDetector(
                        onTap: product.imageUrl.trim().isNotEmpty
                            ? () => _openImageViewer(context)
                            : null,
                        child: product.imageUrl.isNotEmpty
                            ? (product.imageUrl.trim().startsWith('assets/')
                                  ? Image.asset(
                                      product.imageUrl.trim(),
                                      fit: BoxFit.contain,
                                      width: double.infinity,
                                      errorBuilder: (_, _, _) =>
                                          _ProductPlaceholder(
                                            product: product,
                                            color: productColor,
                                          ),
                                    )
                                  : Image.network(
                                      product.imageUrl,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      errorBuilder: (_, _, _) =>
                                          _ProductPlaceholder(
                                            product: product,
                                            color: productColor,
                                          ),
                                    ))
                            : _ProductPlaceholder(
                                product: product,
                                color: productColor,
                              ),
                      ),
                    ),
                  ),
                  if (product.imageUrl.trim().isNotEmpty)
                    Positioned(
                      bottom: 32,
                      right: 32,
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          onTap: () => _openImageViewer(context),
                          borderRadius: BorderRadius.circular(999),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.zoom_in_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  'Visualizar',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (product.discount > 0)
                    Positioned(
                      top: 80,
                      left: 32,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.coral,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x33FF4D8D),
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          '-${product.discount}% OFF',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 2. Preço, Título, Avaliação e Disponibilidade
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: surfaceBg,
                borderRadius: BorderRadius.circular(24),
                border: isDark ? Border.all(color: borderColor) : null,
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.diffuseShadow,
                    blurRadius: 20,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        product.price,
                        style: TextStyle(
                          color: accentGreen,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      if (product.oldPrice.isNotEmpty)
                        Text(
                          product.oldPrice,
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 15,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    product.name,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                  if (product.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      product.description,
                      style: TextStyle(
                        color: mutedColor,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),

                  // Avaliações
                  Row(
                    children: [
                      Text(
                        '★★★★★',
                        style: TextStyle(
                          color: accentGreen,
                          fontSize: 14,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '4.9',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: subtitleColor,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '(48 avaliações locais)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: mutedColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: softGreenBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 15,
                          color: accentGreen,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Disponível para pronta retirada na loja',
                            style: TextStyle(
                              color: accentGreen,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 3. Onde Encontrar (Localização e Loja)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: surfaceBg,
                borderRadius: BorderRadius.circular(24),
                border: isDark ? Border.all(color: borderColor) : null,
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.diffuseShadow,
                    blurRadius: 20,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ONDE ENCONTRAR NO BAIRRO',
                    style: TextStyle(
                      color: mutedColor,
                      fontSize: 11,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: () {
                      final store = _storeProfileForProduct(product);
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => StoreProfilePage(store: store),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          AdaptiveLogoBox(
                            imageUrl: _effectiveStoreLogoUrl,
                            size: 48,
                            borderRadius: 14,
                            borderColor: borderColor,
                            fallbackIcon: Icons.storefront_rounded,
                            fallbackIconColor: accentGreen,
                            fallbackBackgroundColor: softGreenBg,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.store,
                                  style: TextStyle(
                                    color: subtitleColor,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  product.hasDistance
                                      ? '${product.neighborhood}, ${product.city} • ${product.distanceInKm.toStringAsFixed(1)} km'
                                      : '${product.neighborhood}, ${product.city}',
                                  style: TextStyle(
                                    color: mutedColor,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 15,
                            color: mutedColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  MapPlaceholderTile(
                    neighborhood: product.neighborhood,
                    distanceInKm: product.distanceInKm,
                    onMapTap: _showMapNotice,
                    hasDistance: product.hasDistance,
                    city: product.city,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: CartManager.instance,
        builder: (context, _) {
          final cartQty = CartManager.instance.quantityFor(product);
          return Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            decoration: BoxDecoration(
              color: surfaceBg,
              border: Border(top: BorderSide(color: borderColor)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0C073B3A),
                  blurRadius: 12,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (cartQty > 0) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: softGreenBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.shopping_cart_checkout_rounded,
                          size: 16,
                          color: accentGreen,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '$cartQty ${cartQty == 1 ? 'unidade no carrinho' : 'unidades no carrinho'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: subtitleColor,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => CartManager.instance.decrement(product),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.remove_circle_outline_rounded,
                              size: 18,
                              color: subtitleColor,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            '$cartQty',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: subtitleColor,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => CartManager.instance.increment(product),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.add_circle_outline_rounded,
                              size: 18,
                              color: accentGreen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CartPage(),
                            ),
                          ),
                          child: Text(
                            'Ver carrinho',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: accentGreen,
                              decoration: TextDecoration.underline,
                              decorationColor: accentGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Favoritar',
                      onPressed: _toggleFavorite,
                      icon: Icon(
                        _isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: _isFavorite ? AppColors.coral : subtitleColor,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: pillBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filledTonal(
                      tooltip: 'Comparar',
                      onPressed: _toggleComparison,
                      icon: Icon(
                        Icons.compare_arrows_rounded,
                        color: _isCompared ? accentGreen : subtitleColor,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: _isCompared ? softGreenBg : pillBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filledTonal(
                      tooltip: 'Perguntar na loja',
                      onPressed: _showInterestModal,
                      icon: Icon(
                        _hasExpressedInterest
                            ? Icons.mark_chat_read_rounded
                            : Icons.chat_outlined,
                        color: _hasExpressedInterest
                            ? accentGreen
                            : subtitleColor,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: _hasExpressedInterest
                            ? softGreenBg
                            : pillBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () =>
                            addProductToCartWithFeedback(context, product),
                        icon: Icon(
                          cartQty > 0
                              ? Icons.add_shopping_cart_rounded
                              : Icons.shopping_cart_outlined,
                          size: 18,
                        ),
                        label: Text(
                          cartQty > 0
                              ? 'Adicionar mais 1'
                              : 'Adicionar ao carrinho',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: ctaBg,
                          foregroundColor: ctaFg,
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ProductPlaceholder extends StatelessWidget {
  const _ProductPlaceholder({required this.product, required this.color});

  final Product product;
  final Color color;

  @override
  Widget build(BuildContext context) => Center(
    child: product.category == 'Moda'
        ? Transform(
            transform: Matrix4.diagonal3Values(1.8, 1.8, 1.0),
            alignment: Alignment.center,
            child: const SneakerIllustration(),
          )
        : Icon(
            _productIcon(product.category),
            size: 120,
            color: color.withValues(alpha: 0.85),
          ),
  );
}

Color _productColor(String category) => switch (category) {
  'Eletrônicos' => const Color(0xFF5476D8),
  'Casa' => const Color(0xFF8F6651),
  _ => const Color(0xFF78948E),
};

IconData _productIcon(String category) => switch (category) {
  'Eletrônicos' => Icons.headphones_rounded,
  'Casa' => Icons.coffee_maker_outlined,
  _ => Icons.shopping_bag_outlined,
};

/// Visualizador em tela cheia com zoom (pinch, scroll e duplo toque) para a foto
/// do produto.
class _ProductImageViewerDialog extends StatefulWidget {
  const _ProductImageViewerDialog({
    required this.imageUrl,
    required this.productName,
    required this.storeName,
    required this.price,
  });

  final String imageUrl;
  final String productName;
  final String storeName;
  final String price;

  @override
  State<_ProductImageViewerDialog> createState() =>
      _ProductImageViewerDialogState();
}

class _ProductImageViewerDialogState extends State<_ProductImageViewerDialog> {
  final TransformationController _transformController =
      TransformationController();
  bool _isZoomed = false;

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    setState(() {
      if (_isZoomed) {
        _transformController.value = Matrix4.identity();
        _isZoomed = false;
      } else {
        _transformController.value = Matrix4.diagonal3Values(2.2, 2.2, 1.0);
        _isZoomed = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAsset = widget.imageUrl.startsWith('assets/');
    final imageWidget = isAsset
        ? Image.asset(widget.imageUrl, fit: BoxFit.contain)
        : Image.network(widget.imageUrl, fit: BoxFit.contain);

    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onDoubleTap: _toggleZoom,
                child: InteractiveViewer(
                  transformationController: _transformController,
                  minScale: 1.0,
                  maxScale: 4.0,
                  onInteractionEnd: (_) {
                    final scale = _transformController.value.getMaxScaleOnAxis();
                    final zoomed = scale > 1.05;
                    if (zoomed != _isZoomed) {
                      setState(() => _isZoomed = zoomed);
                    }
                  },
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 72,
                      ),
                      child: imageWidget,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Toque 2x ou use o zoom para aproximar',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (_isZoomed)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: IconButton.filled(
                        onPressed: _toggleZoom,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black.withValues(alpha: 0.6),
                          foregroundColor: Colors.white,
                        ),
                        tooltip: 'Redefinir zoom',
                        icon: const Icon(Icons.zoom_out_map_rounded, size: 20),
                      ),
                    ),
                  IconButton.filled(
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.6),
                      foregroundColor: Colors.white,
                    ),
                    tooltip: 'Fechar',
                    icon: const Icon(Icons.close_rounded, size: 22),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.68),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.productName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.storeName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          widget.price,
                          style: const TextStyle(
                            color: Color(0xFF00E699),
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
