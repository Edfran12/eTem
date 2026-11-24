import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../cart/data/cart_manager.dart';
import '../../../cart/presentation/widgets/cart_feedback.dart';
import '../../../favorites/data/favorites_manager.dart';
import '../../../profile/data/repositories/store_reviews_store.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/store_profile.dart';
import '../pages/product_detail_page.dart';

/// Tokens visuais do Perfil da Loja derivados do tema ativo (claro ou escuro),
/// mantendo o verde original da marca eTem como cor de identidade.
class StoreThemeTokens {
  const StoreThemeTokens({
    required this.isDark,
    required this.scaffoldBg,
    required this.surfaceBg,
    required this.surfaceMuted,
    required this.borderColor,
    required this.dividerColor,
    required this.titleColor,
    required this.bodyColor,
    required this.mutedColor,
    required this.brandGreen,
    required this.brandGreenText,
    required this.softGreenBg,
    required this.shadowColor,
  });

  factory StoreThemeTokens.of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return StoreThemeTokens(
        isDark: true,
        scaffoldBg: const Color(0xFF051F20),
        surfaceBg: const Color(0xFF0C2E31),
        surfaceMuted: const Color(0xFF092427),
        borderColor: const Color(0xFF1B4A4E),
        dividerColor: const Color(0xFF164044),
        titleColor: const Color(0xFFF1F8F7),
        bodyColor: const Color(0xFFD2E4E3),
        mutedColor: const Color(0xFF9AB5B5),
        brandGreen: AppColors.primaryGreen,
        brandGreenText: const Color(0xFF00E699),
        softGreenBg: AppColors.primaryGreen.withValues(alpha: 0.16),
        shadowColor: const Color(0x3D000000),
      );
    }
    return const StoreThemeTokens(
      isDark: false,
      scaffoldBg: Color(0xFFF8FAFC),
      surfaceBg: Colors.white,
      surfaceMuted: Color(0xFFF4F8F6),
      borderColor: Color(0xFFE2E8F0),
      dividerColor: Color(0xFFF1F5F9),
      titleColor: AppColors.darkTeal,
      bodyColor: Color(0xFF334155),
      mutedColor: AppColors.textMuted,
      brandGreen: AppColors.primaryGreen,
      brandGreenText: AppColors.primaryGreen,
      softGreenBg: Color(0xFFE6F7F0),
      shadowColor: Color(0x0D073B3A),
    );
  }

  final bool isDark;
  final Color scaffoldBg;
  final Color surfaceBg;
  final Color surfaceMuted;
  final Color borderColor;
  final Color dividerColor;
  final Color titleColor;
  final Color bodyColor;
  final Color mutedColor;
  final Color brandGreen;
  final Color brandGreenText;
  final Color softGreenBg;
  final Color shadowColor;
}

/// Gera links gratuitos de direcionamento para Google Maps e Waze sem API paga.
class StoreExternalNavigation {
  StoreExternalNavigation._();

  static String formattedAddress(StoreProfile store) {
    final parts = [
      store.address.trim(),
      store.neighborhood.trim(),
      store.city.trim(),
      store.postalCode.trim(),
    ].where((part) => part.isNotEmpty).toList();
    return parts.isEmpty ? store.name.trim() : parts.join(', ');
  }

  static Uri googleMapsUri(StoreProfile store) {
    if (store.latitude != null && store.longitude != null) {
      return Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${store.latitude},${store.longitude}',
      );
    }
    return Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(formattedAddress(store))}',
    );
  }

  static Uri wazeUri(StoreProfile store) {
    if (store.latitude != null && store.longitude != null) {
      return Uri.parse(
        'https://waze.com/ul?ll=${store.latitude},${store.longitude}&navigate=yes',
      );
    }
    return Uri.parse(
      'https://waze.com/ul?q=${Uri.encodeComponent(formattedAddress(store))}&navigate=yes',
    );
  }
}

Future<bool> _defaultLaunchExternalUrl(Uri uri) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      return true;
    }
    return await launchUrl(uri, mode: LaunchMode.platformDefault);
  } catch (_) {
    return false;
  }
}

/// Exibe o seletor moderno de navegação externa (Google Maps ou Waze).
Future<void> showStoreNavigationSheet(
  BuildContext context, {
  required StoreProfile store,
  Future<bool> Function(Uri uri)? urlLauncher,
}) async {
  final tokens = StoreThemeTokens.of(context);
  final address = StoreExternalNavigation.formattedAddress(store);
  final mapsUri = StoreExternalNavigation.googleMapsUri(store);
  final wazeUri = StoreExternalNavigation.wazeUri(store);
  final launcher = urlLauncher ?? _defaultLaunchExternalUrl;

  Future<void> openMapApp(BuildContext sheetCtx, Uri uri, String label) async {
    final launched = await launcher(uri);
    if (!sheetCtx.mounted) return;
    Navigator.pop(sheetCtx);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Não foi possível abrir o $label neste dispositivo.'),
          backgroundColor: AppColors.darkTeal,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: tokens.surfaceBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.borderColor,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Como chegar em ${store.name}',
              style: TextStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                color: tokens.titleColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              store.hasDistance
                  ? '$address · ${store.distanceInKm.toStringAsFixed(1)} km de você'
                  : address,
              style: TextStyle(
                fontSize: 12.5,
                color: tokens.mutedColor,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),
            _NavigationOptionTile(
              tokens: tokens,
              icon: Icons.map_rounded,
              iconBg: tokens.softGreenBg,
              iconColor: tokens.brandGreenText,
              title: 'Abrir no Google Maps',
              subtitle: 'Visualizar localização e rota via Google Maps',
              onTap: () => openMapApp(ctx, mapsUri, 'Google Maps'),
            ),
            const SizedBox(height: 10),
            _NavigationOptionTile(
              tokens: tokens,
              icon: Icons.navigation_rounded,
              iconBg: const Color(0xFF0EA5E9).withValues(alpha: 0.14),
              iconColor: const Color(0xFF0EA5E9),
              title: 'Abrir no Waze',
              subtitle: 'Iniciar trajeto passo a passo pelo Waze',
              onTap: () => openMapApp(ctx, wazeUri, 'Waze'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: address));
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Endereço da loja copiado!'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.titleColor,
                side: BorderSide(color: tokens.borderColor),
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.copy_rounded, size: 17),
              label: const Text(
                'Copiar endereço',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _NavigationOptionTile extends StatelessWidget {
  const _NavigationOptionTile({
    required this.tokens,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final StoreThemeTokens tokens;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: tokens.surfaceMuted,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tokens.borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: tokens.titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: tokens.mutedColor,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: tokens.mutedColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData storeCategoryIconFor(String category) {
  final lower = category.trim().toLowerCase();
  if (lower == 'todas' || lower == 'todos') return Icons.apps_rounded;
  if (lower.contains('calçad') || lower.contains('tênis')) {
    return Icons.snowshoeing_rounded;
  }
  if (lower.contains('moda') ||
      lower.contains('roup') ||
      lower.contains('vestu')) {
    return Icons.checkroom_rounded;
  }
  if (lower.contains('eletr') ||
      lower.contains('áudio') ||
      lower.contains('audio') ||
      lower.contains('fone') ||
      lower.contains('tech')) {
    return Icons.devices_other_rounded;
  }
  if (lower.contains('casa') ||
      lower.contains('decor') ||
      lower.contains('móve')) {
    return Icons.chair_outlined;
  }
  if (lower.contains('mercado') ||
      lower.contains('aliment') ||
      lower.contains('bebid')) {
    return Icons.shopping_basket_outlined;
  }
  if (lower.contains('farm') ||
      lower.contains('belez') ||
      lower.contains('perfum')) {
    return Icons.spa_outlined;
  }
  if (lower.contains('esport') || lower.contains('lazer')) {
    return Icons.sports_soccer_outlined;
  }
  if (lower.contains('present')) return Icons.card_giftcard_outlined;
  return Icons.category_outlined;
}

/// Card padronizado em grade de 2 colunas para Produtos em Destaque e Categorias.
class StoreProductGridCard extends StatelessWidget {
  const StoreProductGridCard({
    required this.product,
    required this.tokens,
    required this.isOwnerMode,
    this.isFeatured = false,
    this.onOwnerTap,
    this.onQuickUploadPhoto,
    super.key,
  });

  final Product product;
  final StoreThemeTokens tokens;
  final bool isOwnerMode;
  final bool isFeatured;
  final VoidCallback? onOwnerTap;
  final VoidCallback? onQuickUploadPhoto;

  bool get _hasOffer =>
      product.discount > 0 ||
      (product.oldPrice.trim().isNotEmpty &&
          product.oldPrice.trim() != product.price.trim());

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: tokens.surfaceBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.borderColor),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isOwnerMode
              ? onOwnerTap
              : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProductDetailPage(product: product),
                  ),
                ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Imagem com tag de oferta e botão favorito / edição
                Stack(
                  children: [
                    Container(
                      height: 112,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: tokens.surfaceMuted,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: product.imageUrl.trim().isEmpty
                          ? Center(
                              child: isOwnerMode && onQuickUploadPhoto != null
                                  ? InkWell(
                                      onTap: onQuickUploadPhoto,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.add_a_photo_outlined,
                                            color: tokens.brandGreenText,
                                            size: 26,
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '+ Foto',
                                            style: TextStyle(
                                              color: tokens.brandGreenText,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : Icon(
                                      storeCategoryIconFor(product.category),
                                      color: tokens.brandGreenText,
                                      size: 34,
                                    ),
                            )
                          : Image.network(
                              product.imageUrl.trim(),
                              width: double.infinity,
                              height: 112,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Center(
                                child: Icon(
                                  storeCategoryIconFor(product.category),
                                  color: tokens.brandGreenText,
                                  size: 34,
                                ),
                              ),
                            ),
                    ),
                    if (_hasOffer)
                      Positioned(
                        top: 7,
                        left: 7,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: product.discount > 0
                                ? AppColors.primaryGreen
                                : AppColors.orange,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            product.discount > 0
                                ? '-${product.discount}%'
                                : 'OFERTA',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: isOwnerMode
                          ? InkWell(
                              onTap: onOwnerTap,
                              customBorder: const CircleBorder(),
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: tokens.surfaceBg.withValues(alpha: 0.92),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: tokens.borderColor),
                                ),
                                child: Icon(
                                  Icons.edit_rounded,
                                  size: 14,
                                  color: tokens.brandGreenText,
                                ),
                              ),
                            )
                          : ListenableBuilder(
                              listenable: FavoritesManager.instance,
                              builder: (context, _) {
                                final isFav = FavoritesManager.instance
                                    .isFavorite(product);
                                return Material(
                                  color: tokens.surfaceBg.withValues(
                                    alpha: 0.90,
                                  ),
                                  shape: CircleBorder(
                                    side: BorderSide(color: tokens.borderColor),
                                  ),
                                  child: InkWell(
                                    onTap: () {
                                      final added = FavoritesManager.instance
                                          .toggle(product);
                                      ScaffoldMessenger.of(
                                        context,
                                      ).hideCurrentSnackBar();
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            added
                                                ? '${product.name} adicionado aos favoritos!'
                                                : '${product.name} removido dos favoritos.',
                                          ),
                                          duration: const Duration(seconds: 2),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    },
                                    customBorder: const CircleBorder(),
                                    child: Tooltip(
                                      message: isFav
                                          ? 'Remover dos favoritos'
                                          : 'Favoritar',
                                      child: Padding(
                                        padding: const EdgeInsets.all(5),
                                        child: Icon(
                                          isFav
                                              ? Icons.favorite_rounded
                                              : Icons.favorite_border_rounded,
                                          size: 15,
                                          color: isFav
                                              ? AppColors.coral
                                              : tokens.mutedColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                    if (!isOwnerMode)
                      Positioned(
                        bottom: 6,
                        right: 6,
                        child: ListenableBuilder(
                          listenable: CartManager.instance,
                          builder: (context, _) {
                            final qty = CartManager.instance.quantityFor(product);
                            return Material(
                              color: qty > 0
                                  ? AppColors.primaryGreen
                                  : tokens.surfaceBg.withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(999),
                              elevation: 2,
                              child: InkWell(
                                onTap: () => addProductToCartWithFeedback(
                                  context,
                                  product,
                                ),
                                borderRadius: BorderRadius.circular(999),
                                child: Tooltip(
                                  message: 'Adicionar ao carrinho',
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: qty > 0 ? 7 : 6,
                                      vertical: 5,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          qty > 0
                                              ? Icons.shopping_cart_checkout_rounded
                                              : Icons.add_shopping_cart_rounded,
                                          size: 14,
                                          color: qty > 0
                                              ? Colors.white
                                              : tokens.brandGreenText,
                                        ),
                                        if (qty > 0) ...[
                                          const SizedBox(width: 3),
                                          Text(
                                            '$qty',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                // Nome do produto
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: tokens.titleColor,
                    height: 1.22,
                  ),
                ),
                const Spacer(),

                // Preço antigo (se houver promoção) e preço atual
                if (product.oldPrice.trim().isNotEmpty &&
                    product.oldPrice.trim() != product.price.trim())
                  Text(
                    product.oldPrice.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: tokens.mutedColor,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                Text(
                  product.price,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: tokens.brandGreenText,
                  ),
                ),
                const SizedBox(height: 4),

                Row(
                  children: [
                    Icon(
                      isFeatured
                          ? Icons.stars_rounded
                          : storeCategoryIconFor(product.category),
                      size: 12.5,
                      color: isFeatured
                          ? const Color(0xFFF59E0B)
                          : tokens.mutedColor,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        product.category.trim().isEmpty
                            ? 'Loja local'
                            : product.category.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: tokens.mutedColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ABA 1 — Produtos em destaque (selecionados exclusivamente pelo lojista).
class StoreFeaturedProductsTab extends StatelessWidget {
  const StoreFeaturedProductsTab({
    required this.store,
    required this.allProducts,
    required this.tokens,
    required this.isOwnerMode,
    required this.onViewAllProducts,
    this.onManageFeatured,
    this.onOwnerProductTap,
    this.onQuickUploadPhoto,
    super.key,
  });

  final StoreProfile store;
  final List<Product> allProducts;
  final StoreThemeTokens tokens;
  final bool isOwnerMode;
  final VoidCallback onViewAllProducts;
  final VoidCallback? onManageFeatured;
  final ValueChanged<Product>? onOwnerProductTap;
  final ValueChanged<Product>? onQuickUploadPhoto;

  @override
  Widget build(BuildContext context) {
    final featured = allProducts
        .where((p) => store.featuredProductIds.contains(p.id))
        .toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.stars_rounded, color: tokens.brandGreen, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Produtos em destaque',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: tokens.titleColor,
                  ),
                ),
              ),
              if (allProducts.isNotEmpty)
                TextButton(
                  onPressed: onViewAllProducts,
                  child: Text(
                    'Ver todos',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: tokens.brandGreenText,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          if (featured.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: tokens.surfaceBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: tokens.borderColor),
              ),
              child: Column(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: tokens.softGreenBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.auto_awesome_outlined,
                      color: tokens.brandGreenText,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isOwnerMode
                        ? 'Escolha seus produtos em destaque'
                        : 'Nenhum produto destacado no momento',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: tokens.titleColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isOwnerMode
                        ? 'Destaque itens do seu catálogo para criar sua vitrine principal.'
                        : 'Veja todos os itens disponíveis desta loja na aba Categorias.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: tokens.mutedColor,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      if (isOwnerMode && onManageFeatured != null)
                        FilledButton.icon(
                          onPressed: onManageFeatured,
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.brandGreen,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.stars_rounded, size: 17),
                          label: const Text('Selecionar destaques'),
                        ),
                      OutlinedButton.icon(
                        onPressed: onViewAllProducts,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: tokens.titleColor,
                          side: BorderSide(color: tokens.borderColor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.grid_view_rounded, size: 17),
                        label: Text(
                          'Ver todos os produtos (${allProducts.length})',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else ...[
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisExtent: 256,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: featured.length,
              itemBuilder: (context, index) {
                final product = featured[index];
                return StoreProductGridCard(
                  product: product,
                  tokens: tokens,
                  isOwnerMode: isOwnerMode,
                  isFeatured: true,
                  onOwnerTap: onOwnerProductTap == null
                      ? null
                      : () => onOwnerProductTap!(product),
                  onQuickUploadPhoto: onQuickUploadPhoto == null
                      ? null
                      : () => onQuickUploadPhoto!(product),
                );
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onViewAllProducts,
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.brandGreenText,
                  side: BorderSide(color: tokens.brandGreen.withValues(alpha: 0.45)),
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.grid_view_rounded, size: 18),
                label: Text(
                  'Ver todos os produtos (${allProducts.length})',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// ABA 2 — Categorias com pesquisa dinâmica, chips com ícones/contadores e grade.
class StoreCategoriesTab extends StatelessWidget {
  const StoreCategoriesTab({
    required this.store,
    required this.products,
    required this.tokens,
    required this.selectedCategory,
    required this.searchQuery,
    required this.sortIndex,
    required this.sortLabel,
    required this.searchController,
    required this.searchFocusNode,
    required this.isOwnerMode,
    required this.onSelectCategory,
    required this.onSearchChanged,
    required this.onClearFilters,
    required this.onCycleSort,
    this.onAddProduct,
    this.onOwnerProductTap,
    this.onQuickUploadPhoto,
    super.key,
  });

  final StoreProfile store;
  final List<Product> products;
  final StoreThemeTokens tokens;
  final String selectedCategory;
  final String searchQuery;
  final int sortIndex;
  final String sortLabel;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final bool isOwnerMode;
  final ValueChanged<String> onSelectCategory;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearFilters;
  final VoidCallback onCycleSort;
  final VoidCallback? onAddProduct;
  final ValueChanged<Product>? onOwnerProductTap;
  final ValueChanged<Product>? onQuickUploadPhoto;

  double _parsePrice(String raw) =>
      double.tryParse(
        raw.replaceAll(RegExp(r'[^0-9,]'), '').replaceAll(',', '.'),
      ) ??
      0;

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = searchQuery.trim().toLowerCase();

    final availableSet = products
        .map((p) => p.category.trim())
        .where((c) => c.isNotEmpty)
        .toSet();
    final ordered = <String>[
      ...store.categoryOrder.where(availableSet.remove),
      ...(availableSet.toList()..sort()),
    ];
    final allCategories = ['Todas', ...ordered];

    final matchingCategories = normalizedQuery.isEmpty
        ? allCategories
        : allCategories.where((cat) {
            if (cat == 'Todas') return true;
            if (cat.toLowerCase().contains(normalizedQuery)) return true;
            return products.any(
              (p) =>
                  p.category.trim() == cat &&
                  p.name.toLowerCase().contains(normalizedQuery),
            );
          }).toList();

    var displayed = products.where((product) {
      final matchesCategory =
          selectedCategory == 'Todas' ||
          selectedCategory == 'Todos' ||
          product.category.trim() == selectedCategory;
      if (!matchesCategory) return false;
      if (normalizedQuery.isEmpty) return true;
      return product.name.toLowerCase().contains(normalizedQuery) ||
          product.category.toLowerCase().contains(normalizedQuery);
    }).toList();

    if (sortIndex == 1) {
      displayed = [...displayed]
        ..sort((a, b) => _parsePrice(a.price).compareTo(_parsePrice(b.price)));
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Campo de pesquisa dinâmica de categorias e produtos
          TextField(
            controller: searchController,
            focusNode: searchFocusNode,
            onChanged: onSearchChanged,
            style: TextStyle(color: tokens.titleColor, fontSize: 13.5),
            decoration: InputDecoration(
              hintText: 'Pesquisar categoria ou produto...',
              hintStyle: TextStyle(color: tokens.mutedColor, fontSize: 13),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: tokens.brandGreenText,
              ),
              suffixIcon: searchQuery.trim().isNotEmpty
                  ? IconButton(
                      tooltip: 'Limpar busca',
                      onPressed: () {
                        searchController.clear();
                        onClearFilters();
                      },
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: tokens.mutedColor,
                      ),
                    )
                  : null,
              filled: true,
              fillColor: tokens.surfaceBg,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: tokens.borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: tokens.borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: tokens.brandGreen, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Cards/chips de categorias com ícones e quantidade de produtos
          if (matchingCategories.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: matchingCategories.map((cat) {
                final isSelected =
                    selectedCategory == cat ||
                    (selectedCategory == 'Todos' && cat == 'Todas');
                final count = cat == 'Todas'
                    ? products.length
                    : products.where((p) => p.category.trim() == cat).length;

                return Material(
                  color: isSelected ? tokens.brandGreen : tokens.surfaceBg,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () => onSelectCategory(cat),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? tokens.brandGreen
                              : tokens.borderColor,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            storeCategoryIconFor(cat),
                            size: 16,
                            color: isSelected
                                ? Colors.white
                                : tokens.brandGreenText,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            cat,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: isSelected
                                  ? Colors.white
                                  : tokens.titleColor,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.white.withValues(alpha: 0.22)
                                  : tokens.surfaceMuted,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$count',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? Colors.white
                                    : tokens.mutedColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

          const SizedBox(height: 14),

          // Cabeçalho da lista + ordenação
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (selectedCategory == 'Todas' ||
                              selectedCategory == 'Todos')
                          ? 'Produtos de ${store.name}'
                          : selectedCategory,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: tokens.titleColor,
                      ),
                    ),
                    Text(
                      '${displayed.length} ${displayed.length == 1 ? 'produto encontrado' : 'produtos encontrados'}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: tokens.mutedColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (isOwnerMode && onAddProduct != null) ...[
                FilledButton.icon(
                  onPressed: onAddProduct,
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.brandGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text(
                    'Novo Produto',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              InkWell(
                onTap: onCycleSort,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surfaceBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: tokens.borderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 15,
                        color: tokens.brandGreenText,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        sortLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: tokens.titleColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (displayed.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: tokens.surfaceBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: tokens.borderColor),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 38,
                    color: tokens.mutedColor,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Nenhum produto encontrado com esses filtros.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: tokens.mutedColor),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      searchController.clear();
                      onClearFilters();
                    },
                    child: Text(
                      'Ver todos os produtos',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: tokens.brandGreenText,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisExtent: 256,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: displayed.length,
              itemBuilder: (context, index) {
                final product = displayed[index];
                return StoreProductGridCard(
                  product: product,
                  tokens: tokens,
                  isOwnerMode: isOwnerMode,
                  isFeatured: store.featuredProductIds.contains(product.id),
                  onOwnerTap: onOwnerProductTap == null
                      ? null
                      : () => onOwnerProductTap!(product),
                  onQuickUploadPhoto: onQuickUploadPhoto == null
                      ? null
                      : () => onQuickUploadPhoto!(product),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// ABA 3 — Sobre a Loja e Avaliações (mapa clicável, história, equipe e avaliações).
class StoreAboutReviewsTab extends StatelessWidget {
  const StoreAboutReviewsTab({
    required this.store,
    required this.tokens,
    required this.isOwnerMode,
    required this.onTapNavigate,
    required this.onOpenRateSheet,
    this.onEditStory,
    this.onManageDirectors,
    this.onChangeDirectorPhoto,
    super.key,
  });

  final StoreProfile store;
  final StoreThemeTokens tokens;
  final bool isOwnerMode;
  final VoidCallback onTapNavigate;
  final VoidCallback onOpenRateSheet;
  final VoidCallback? onEditStory;
  final VoidCallback? onManageDirectors;
  final ValueChanged<int>? onChangeDirectorPhoto;

  @override
  Widget build(BuildContext context) {
    final fullAddress = StoreExternalNavigation.formattedAddress(store);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Localização clicável com atalho para Google Maps / Waze
          _AboutCard(
            tokens: tokens,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: onTapNavigate,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 118,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: tokens.softGreenBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: tokens.brandGreen.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          top: 28,
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 3,
                            color: tokens.surfaceBg.withValues(alpha: 0.5),
                          ),
                        ),
                        Positioned(
                          top: 0,
                          bottom: 0,
                          left: 72,
                          child: Container(
                            width: 3,
                            color: tokens.surfaceBg.withValues(alpha: 0.5),
                          ),
                        ),
                        Positioned(
                          top: 0,
                          bottom: 0,
                          right: 84,
                          child: Container(
                            width: 4,
                            color: tokens.surfaceBg.withValues(alpha: 0.45),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: tokens.brandGreen,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.location_on_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.darkTeal,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                store.hasDistance
                                    ? 'A ${store.distanceInKm.toStringAsFixed(1)} km · Toque para navegar'
                                    : '${store.neighborhood} · ${store.city}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: onTapNavigate,
                        borderRadius: BorderRadius.circular(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Endereço da loja',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: tokens.titleColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              fullAddress,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: tokens.mutedColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      onPressed: onTapNavigate,
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.brandGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      icon: const Icon(Icons.directions_rounded, size: 16),
                      label: const Text(
                        'Traçar rota',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // História da loja
          if (store.storeStory.trim().isNotEmpty ||
              store.description.trim().isNotEmpty) ...[
            _AboutCard(
              tokens: tokens,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: tokens.softGreenBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.auto_stories_rounded,
                          color: tokens.brandGreenText,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Nossa História',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: tokens.titleColor,
                          ),
                        ),
                      ),
                      if (isOwnerMode && onEditStory != null)
                        TextButton.icon(
                          onPressed: onEditStory,
                          icon: Icon(
                            Icons.edit_outlined,
                            size: 14,
                            color: tokens.brandGreenText,
                          ),
                          label: Text(
                            'Editar',
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.brandGreenText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    store.storeStory.trim().isNotEmpty
                        ? store.storeStory.trim()
                        : store.description.trim(),
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: tokens.bodyColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Responsáveis pela loja
          if (store.directorName1.trim().isNotEmpty ||
              store.directorName2.trim().isNotEmpty) ...[
            _AboutCard(
              tokens: tokens,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0284C7).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.people_alt_rounded,
                          color: Color(0xFF0284C7),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Responsáveis pela Loja',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: tokens.titleColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      if (store.directorName1.trim().isNotEmpty)
                        Expanded(
                          child: _DirectorCard(
                            tokens: tokens,
                            name: store.directorName1.trim(),
                            role: store.directorRole1.trim(),
                            photoUrl: store.directorPhotoUrl1.trim(),
                            isOwnerMode: isOwnerMode,
                            onChangePhoto: onChangeDirectorPhoto == null
                                ? null
                                : () => onChangeDirectorPhoto!(1),
                          ),
                        ),
                      if (store.directorName1.trim().isNotEmpty &&
                          store.directorName2.trim().isNotEmpty)
                        const SizedBox(width: 12),
                      if (store.directorName2.trim().isNotEmpty)
                        Expanded(
                          child: _DirectorCard(
                            tokens: tokens,
                            name: store.directorName2.trim(),
                            role: store.directorRole2.trim(),
                            photoUrl: store.directorPhotoUrl2.trim(),
                            isOwnerMode: isOwnerMode,
                            onChangePhoto: onChangeDirectorPhoto == null
                                ? null
                                : () => onChangeDirectorPhoto!(2),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ] else if (isOwnerMode && onManageDirectors != null) ...[
            _AboutCard(
              tokens: tokens,
              child: Row(
                children: [
                  Icon(Icons.badge_outlined, color: tokens.brandGreen, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Apresente sua equipe e diretores',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: tokens.titleColor,
                          ),
                        ),
                        Text(
                          'Mostre quem está por trás da loja para gerar confiança.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: tokens.mutedColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: onManageDirectors,
                    child: Text(
                      'Adicionar',
                      style: TextStyle(
                        color: tokens.brandGreenText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Informações práticas
          _AboutCard(
            tokens: tokens,
            child: Column(
              children: [
                _AboutInfoRow(
                  tokens: tokens,
                  label: 'Horário hoje',
                  value: 'Aberto · 09:00 às 19:00',
                  valueColor: tokens.brandGreenText,
                ),
                if (store.phone.trim().isNotEmpty) ...[
                  Divider(color: tokens.dividerColor, height: 22),
                  _AboutInfoRow(
                    tokens: tokens,
                    label: 'Telefone',
                    value: store.phone.trim(),
                    valueColor: tokens.titleColor,
                  ),
                ],
                Divider(color: tokens.dividerColor, height: 22),
                _AboutInfoRow(
                  tokens: tokens,
                  label: 'Retirada na loja',
                  value: 'Pronta em 15 min (Grátis)',
                  valueColor: tokens.titleColor,
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Avaliações de clientes
          ValueListenableBuilder<Map<String, StoreRatingSummary>>(
            valueListenable: StoreReviewsStore.ratingsNotifier,
            builder: (context, _, _) {
              final summary = StoreReviewsStore.summaryFor(store);
              return _AboutCard(
                tokens: tokens,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFFF59E0B,
                            ).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFF59E0B),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Avaliações de clientes',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.titleColor,
                                ),
                              ),
                              Text(
                                summary.reviewCount > 0
                                    ? 'Nota ${summary.rating.toStringAsFixed(1)} de 5 (${summary.reviewCount} opiniões)'
                                    : 'Seja o primeiro a avaliar esta loja',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: tokens.mutedColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isOwnerMode)
                          FilledButton.icon(
                            onPressed: onOpenRateSheet,
                            icon: const Icon(Icons.star_rounded, size: 15),
                            label: const Text(
                              'Avaliar',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFF59E0B),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                      ],
                    ),
                    if (summary.reviews.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ...summary.reviews.take(6).map(
                        (review) => Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: tokens.surfaceMuted,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: tokens.borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      review.authorName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: tokens.titleColor,
                                      ),
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: List.generate(
                                      5,
                                      (i) => Icon(
                                        i < review.stars
                                            ? Icons.star_rounded
                                            : Icons.star_border_rounded,
                                        size: 14,
                                        color: const Color(0xFFF59E0B),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (review.comment.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  review.comment,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.bodyColor,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.tokens, required this.child});

  final StoreThemeTokens tokens;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.surfaceBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.borderColor),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _AboutInfoRow extends StatelessWidget {
  const _AboutInfoRow({
    required this.tokens,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final StoreThemeTokens tokens;
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: tokens.mutedColor,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _DirectorCard extends StatelessWidget {
  const _DirectorCard({
    required this.tokens,
    required this.name,
    required this.role,
    required this.photoUrl,
    required this.isOwnerMode,
    this.onChangePhoto,
  });

  final StoreThemeTokens tokens;
  final String name;
  final String role;
  final String photoUrl;
  final bool isOwnerMode;
  final VoidCallback? onChangePhoto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              InkWell(
                onTap: isOwnerMode ? onChangePhoto : null,
                borderRadius: BorderRadius.circular(999),
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: tokens.softGreenBg,
                  backgroundImage: photoUrl.isNotEmpty
                      ? NetworkImage(photoUrl)
                      : null,
                  child: photoUrl.isEmpty
                      ? Icon(
                          Icons.person_rounded,
                          color: tokens.brandGreenText,
                          size: 28,
                        )
                      : null,
                ),
              ),
              if (isOwnerMode && onChangePhoto != null)
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: GestureDetector(
                    onTap: onChangePhoto,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: tokens.brandGreen,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        size: 10,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: tokens.titleColor,
            ),
          ),
          if (role.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              role,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: tokens.mutedColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
