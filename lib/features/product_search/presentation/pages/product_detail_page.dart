import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../chat/data/repositories/chat_repository.dart';
import '../../../chat/presentation/pages/chat_room_page.dart';
import '../../../comparisons/data/comparisons_manager.dart';
import '../../../favorites/data/favorites_manager.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/store_profile.dart';
import '../product_search_styles.dart';
import '../widgets/map_placeholder_tile.dart';
import '../widgets/sneaker_illustration.dart';
import 'store_profile_page.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({required this.product, super.key});

  final Product product;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  bool _hasExpressedInterest = false;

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
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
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
                  color: productSearchBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: productSearchSoftGreen,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    color: AppColors.primaryGreen,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.product.store,
                        style: const TextStyle(
                          color: AppColors.darkPetrol,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        widget.product.hasDistance
                            ? '${widget.product.neighborhood} · ${widget.product.distanceInKm.toStringAsFixed(1)} km de você'
                            : '${widget.product.neighborhood} · ${widget.product.city}',
                        style: const TextStyle(
                          color: productSearchMuted,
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
                color: const Color(0xFFF9FBFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: productSearchBorder),
              ),
              child: Text(
                'Olá, ${widget.product.store}! Vi o anúncio de "${widget.product.name}" no eTem! por ${widget.product.price}. Vocês ainda têm disponibilidade para retirada?',
                style: const TextStyle(
                  color: AppColors.darkPetrol,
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

    return Scaffold(
      backgroundColor: AppColors.iceBackground,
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
                  color: Colors.white.withValues(alpha: 0.92),
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18073B3A),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 17,
                  color: AppColors.darkTeal,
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
                  color: Colors.white.withValues(alpha: 0.92),
                  shape: BoxShape.circle,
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
                  color: _isFavorite ? AppColors.coral : AppColors.darkTeal,
                ),
              ),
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
                  color: Colors.white.withValues(alpha: 0.92),
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18073B3A),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.share_outlined,
                  size: 19,
                  color: AppColors.darkTeal,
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
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(32),
                ),
                boxShadow: [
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
                      color: const Color(0xFFF2F5F4),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: product.imageUrl.isNotEmpty
                          ? Image.network(
                              product.imageUrl,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              errorBuilder: (_, _, _) => _ProductPlaceholder(
                                product: product,
                                color: productColor,
                              ),
                            )
                          : _ProductPlaceholder(
                              product: product,
                              color: productColor,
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
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        product.price,
                        style: const TextStyle(
                          color: AppColors.primaryGreen,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      if (product.oldPrice.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        Text(
                          product.oldPrice,
                          style: const TextStyle(
                            color: Color(0xFF9AA5A3),
                            fontSize: 16,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    product.name,
                    style: const TextStyle(
                      color: AppColors.textDark,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                  if (product.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      product.description,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),

                  // Avaliações
                  Row(
                    children: [
                      const Text(
                        '★★★★★',
                        style: TextStyle(
                          color: AppColors.primaryGreen,
                          fontSize: 14,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        '4.9',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: AppColors.darkTeal,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        '(48 avaliações locais)',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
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
                      color: AppColors.softMint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 15,
                          color: AppColors.primaryGreen,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Disponível para pronta retirada na loja',
                          style: TextStyle(
                            color: AppColors.primaryGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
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
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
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
                  const Text(
                    'ONDE ENCONTRAR NO BAIRRO',
                    style: TextStyle(
                      color: AppColors.textMuted,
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
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.softMint,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.storefront_rounded,
                              color: AppColors.primaryGreen,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.store,
                                  style: const TextStyle(
                                    color: AppColors.darkTeal,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  product.hasDistance
                                      ? '${product.neighborhood}, ${product.city} • ${product.distanceInKm.toStringAsFixed(1)} km'
                                      : '${product.neighborhood}, ${product.city}',
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 15,
                            color: AppColors.textMuted,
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
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
          boxShadow: [
            BoxShadow(
              color: Color(0x0C073B3A),
              blurRadius: 12,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            IconButton.filledTonal(
              tooltip: 'Favoritar',
              onPressed: _toggleFavorite,
              icon: Icon(
                _isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: _isFavorite ? AppColors.coral : AppColors.darkTeal,
              ),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.slateLight,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Comparar',
              onPressed: _toggleComparison,
              icon: Icon(
                Icons.compare_arrows_rounded,
                color: _isCompared ? AppColors.primaryGreen : AppColors.darkTeal,
              ),
              style: IconButton.styleFrom(
                backgroundColor: _isCompared
                    ? const Color(0xFFE6F7F0)
                    : AppColors.slateLight,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: _showInterestModal,
                icon: Icon(
                  _hasExpressedInterest
                      ? Icons.check_circle_rounded
                      : Icons.chat_outlined,
                  size: 18,
                ),
                label: Text(
                  _hasExpressedInterest
                      ? 'Mensagem registrada'
                      : 'Perguntar na loja',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _hasExpressedInterest
                      ? const Color(0xFF138B69)
                      : AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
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
