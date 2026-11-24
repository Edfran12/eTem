import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../favorites/data/favorites_manager.dart';
import '../../../profile/data/repositories/store_reviews_store.dart';
import '../../data/services/cep_location_service.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/store_profile.dart';
import '../pages/store_profile_page.dart';
import 'store_card_visual.dart';

class NearbyStoresCarousel extends StatefulWidget {
  const NearbyStoresCarousel({
    required this.products,
    required this.city,
    this.userLocation = const UserLocationState(),
    this.onMapTap,
    this.onViewAllTap,
    this.onViewAllStoresTap,
    this.onResetLocation,
    super.key,
  });

  final List<Product> products;
  final String city;
  final UserLocationState userLocation;
  final VoidCallback? onMapTap;
  final VoidCallback? onViewAllTap;
  final ValueChanged<List<StoreProfile>>? onViewAllStoresTap;
  final VoidCallback? onResetLocation;

  @override
  State<NearbyStoresCarousel> createState() => _NearbyStoresCarouselState();
}

class _NearbyStoresCarouselState extends State<NearbyStoresCarousel> {
  bool _sortByTopRated = false;

  static const List<StoreProfile> _defaultDemoStores = [
    StoreProfile(
      name: 'Moda & Estilo',
      neighborhood: 'Centro',
      city: 'Feira de Santana',
      postalCode: '44001-136',
      latitude: -12.2640,
      longitude: -38.9650,
      distanceInKm: 1.2,
      rating: 4.9,
      reviewCount: 128,
      logoUrl:
          'https://images.unsplash.com/photo-1441986300917-64674bd600d8?auto=format&fit=crop&w=400&q=80',
      products: [
        Product(
          id: 'demo-moda-1',
          name: 'Vestido Estampado',
          store: 'Moda & Estilo',
          category: 'Moda',
          neighborhood: 'Centro',
          distanceInKm: 1.2,
          oldPrice: 'R\$ 119,90',
          price: 'R\$ 89,90',
          discount: 25,
          city: 'Feira de Santana',
          storePostalCode: '44001-136',
          storeLatitude: -12.2640,
          storeLongitude: -38.9650,
          storeRating: 4.9,
          storeReviewCount: 128,
          imageUrl:
              'https://images.unsplash.com/photo-1441986300917-64674bd600d8?auto=format&fit=crop&w=400&q=80',
        ),
      ],
    ),
    StoreProfile(
      name: 'Eletrônicos FSA',
      neighborhood: 'Kalilândia',
      city: 'Feira de Santana',
      postalCode: '44001-480',
      latitude: -12.2598,
      longitude: -38.9600,
      distanceInKm: 1.8,
      rating: 4.7,
      reviewCount: 84,
      logoUrl:
          'https://images.unsplash.com/photo-1526738549149-8e07eca6c147?auto=format&fit=crop&w=400&q=80',
      products: [
        Product(
          id: 'demo-eletro-1',
          name: 'Fone Bluetooth',
          store: 'Eletrônicos FSA',
          category: 'Eletrônicos',
          neighborhood: 'Kalilândia',
          distanceInKm: 1.8,
          oldPrice: 'R\$ 199,90',
          price: 'R\$ 149,90',
          discount: 25,
          city: 'Feira de Santana',
          storePostalCode: '44001-480',
          storeLatitude: -12.2598,
          storeLongitude: -38.9600,
          storeRating: 4.7,
          storeReviewCount: 84,
          imageUrl:
              'https://images.unsplash.com/photo-1526738549149-8e07eca6c147?auto=format&fit=crop&w=400&q=80',
        ),
      ],
    ),
    StoreProfile(
      name: 'Casa & Conforto',
      neighborhood: 'Capuchinhos',
      city: 'Feira de Santana',
      postalCode: '44076-000',
      latitude: -12.2578,
      longitude: -38.9585,
      distanceInKm: 2.1,
      rating: 4.8,
      reviewCount: 62,
      logoUrl:
          'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?auto=format&fit=crop&w=400&q=80',
      products: [
        Product(
          id: 'demo-casa-1',
          name: 'Poltrona Decorativa',
          store: 'Casa & Conforto',
          category: 'Casa & Decoração',
          neighborhood: 'Capuchinhos',
          distanceInKm: 2.1,
          oldPrice: 'R\$ 489,00',
          price: 'R\$ 389,00',
          discount: 20,
          city: 'Feira de Santana',
          storePostalCode: '44076-000',
          storeLatitude: -12.2578,
          storeLongitude: -38.9585,
          storeRating: 4.8,
          storeReviewCount: 62,
          imageUrl:
              'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?auto=format&fit=crop&w=400&q=80',
        ),
      ],
    ),
  ];

  static String _normalizeCity(String text) {
    const accents = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
    const plain = 'aaaaaeeeeiiiiooooouuuucn';
    var normalized = text.trim().toLowerCase();
    for (var i = 0; i < accents.length; i++) {
      normalized = normalized.replaceAll(accents[i], plain[i]);
    }
    return normalized;
  }

  List<StoreProfile> _computeStoresForLocation() {
    final liveStores = StoreProfile.fromProducts(widget.products);
    final baseStores = liveStores.isNotEmpty ? liveStores : _defaultDemoStores;

    CepLocationService.ensureStoresGeocoded(baseStores);

    final userLocation = widget.userLocation;
    final targetCity = _normalizeCity(
      userLocation.allCities
          ? ''
          : (userLocation.city.isNotEmpty
                ? userLocation.city
                : widget.city.split('•').first.split(' - ').first),
    );
    final ignoreCityFilter =
        targetCity.isEmpty || targetCity.contains('toda');

    final enriched = <StoreProfile>[];
    for (final store in baseStores) {
      if (!ignoreCityFilter) {
        final storeCity = _normalizeCity(store.city);
        if (storeCity.isNotEmpty &&
            !storeCity.contains(targetCity) &&
            !targetCity.contains(storeCity)) {
          continue;
        }
      }

      final computedKm = CepLocationService.distanceToStore(store, userLocation);
      if (userLocation.maxDistanceKm != null) {
        if (computedKm == null || computedKm > userLocation.maxDistanceKm!) {
          continue;
        }
      }

      final ratingSummary = StoreReviewsStore.summaryFor(store);
      enriched.add(
        store.copyWith(
          distanceInKm: computedKm ?? store.distanceInKm,
          hasDistance: computedKm != null || store.hasDistance,
          rating: ratingSummary.rating,
          reviewCount: ratingSummary.reviewCount,
        ),
      );
    }

    enriched.sort((a, b) {
      if (_sortByTopRated) {
        final ratingCmp = b.rating.compareTo(a.rating);
        if (ratingCmp != 0) return ratingCmp;
        final countCmp = b.reviewCount.compareTo(a.reviewCount);
        if (countCmp != 0) return countCmp;
      }
      if (a.hasDistance != b.hasDistance) {
        return a.hasDistance ? -1 : 1;
      }
      final distDiff = a.distanceInKm.compareTo(b.distanceInKm);
      if (a.hasDistance && b.hasDistance && (a.distanceInKm - b.distanceInKm).abs() < 0.1) {
        final ratingCmp = b.rating.compareTo(a.rating);
        if (ratingCmp != 0) return ratingCmp;
      }
      return distDiff;
    });

    return enriched;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal;
    final mutedColor = isDark
        ? const Color(0xFF9BB8B8)
        : const Color(0xFF64748B);
    final badgeBg = isDark ? const Color(0xFF0E3437) : const Color(0xFFE6F7F0);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;
    const starColor = Color(0xFFF59E0B);

    return ValueListenableBuilder<int>(
      valueListenable: UserLocationStore.storeCoordsRevision,
      builder: (context, _, _) {
        return ValueListenableBuilder<Map<String, StoreRatingSummary>>(
          valueListenable: StoreReviewsStore.ratingsNotifier,
          builder: (context, _, _) {
            final stores = _computeStoresForLocation();
            final VoidCallback? effectiveViewAll =
                widget.onViewAllStoresTap != null
                ? () => widget.onViewAllStoresTap!(stores)
                : (widget.onViewAllTap ?? widget.onMapTap);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: badgeBg,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.location_on_rounded,
                          color: accentGreen,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Lojas próximas de você',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: titleColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      // Alternância rápida: ordenar por mais bem avaliadas com estrelinha
                      Tooltip(
                        message: _sortByTopRated
                            ? 'Mostrando mais bem avaliadas (toque para ordenar por distância)'
                            : 'Ordenar pelas mais bem avaliadas ★',
                        child: InkWell(
                          onTap: () => setState(
                            () => _sortByTopRated = !_sortByTopRated,
                          ),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: _sortByTopRated
                                  ? starColor.withValues(alpha: 0.16)
                                  : badgeBg,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: _sortByTopRated
                                    ? starColor
                                    : Colors.transparent,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.star_rounded,
                                  size: 13.5,
                                  color: _sortByTopRated
                                      ? starColor
                                      : accentGreen,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  'Top',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: _sortByTopRated
                                        ? (isDark
                                              ? const Color(0xFFFCD34D)
                                              : const Color(0xFFB45309))
                                        : accentGreen,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (effectiveViewAll != null) ...[
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: effectiveViewAll,
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Ver todas',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: accentGreen,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 15,
                                  color: accentGreen,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (stores.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0C2E31) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF174549)
                              : const Color(0xFFE5E7EB),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.location_off_outlined,
                            color: accentGreen,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.userLocation.hasCep
                                  ? 'Nenhuma loja encontrada próxima ao CEP ${widget.userLocation.formattedCep}.'
                                  : 'Nenhuma loja encontrada para os filtros selecionados.',
                              style: TextStyle(
                                color: mutedColor,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (widget.onResetLocation != null)
                            TextButton(
                              onPressed: widget.onResetLocation,
                              child: Text(
                                'Alterar',
                                style: TextStyle(
                                  color: accentGreen,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final maxWidth = constraints.maxWidth;
                      final isWide = maxWidth >= 600;
                      final isCompactWidth = maxWidth < 360;
                      final cardHeight = isCompactWidth ? 172.0 : 176.0;
                      final imageHeight = isCompactWidth ? 94.0 : 98.0;
                      final double cardWidth;
                      if (stores.length == 1) {
                        cardWidth = (maxWidth - 32)
                            .clamp(240.0, 440.0)
                            .toDouble();
                      } else if (stores.length == 2) {
                        cardWidth = ((maxWidth - 44) / 2)
                            .clamp(150.0, 260.0)
                            .toDouble();
                      } else if (isWide) {
                        cardWidth = (maxWidth * 0.27)
                            .clamp(184.0, 224.0)
                            .toDouble();
                      } else {
                        cardWidth = (maxWidth * 0.56)
                            .clamp(186.0, 232.0)
                            .toDouble();
                      }
                      return SizedBox(
                        height: cardHeight,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: stores.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 12),
                          itemBuilder: (context, index) => _NearbyStoreCard(
                            store: stores[index],
                            width: cardWidth,
                            imageHeight: imageHeight,
                          ),
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _NearbyStoreCard extends StatelessWidget {
  const _NearbyStoreCard({
    required this.store,
    required this.width,
    required this.imageHeight,
  });

  final StoreProfile store;
  final double width;
  final double imageHeight;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final imageProduct = store.products.isNotEmpty
        ? store.products.first
        : null;

    final cardBg = isDark ? const Color(0xFF0E3437) : Colors.white;
    final titleColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal;
    final mutedColor = isDark
        ? const Color(0xFF9BB8B8)
        : const Color(0xFF64748B);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;
    const starColor = Color(0xFFF59E0B);
    final hasReviews = store.reviewCount > 0 && store.rating > 0;
    final isTopRated = hasReviews && store.rating >= 4.8;

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(
          color: isTopRated
              ? starColor.withValues(alpha: isDark ? 0.45 : 0.35)
              : (isDark
                    ? const Color(0xFF174549)
                    : const Color(0xFFE5E7EB).withValues(alpha: 0.85)),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => StoreProfilePage(store: store),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: imageHeight,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    StoreCardVisual(store: store),

                    // Selo discreto para as lojas mais bem avaliadas
                    if (isTopRated)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.60),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                              width: 0.8,
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.star_rounded,
                                size: 11,
                                color: starColor,
                              ),
                              SizedBox(width: 2.5),
                              Text(
                                'Top',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    if (imageProduct != null)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: ListenableBuilder(
                          listenable: FavoritesManager.instance,
                          builder: (context, _) {
                            final isFav = FavoritesManager.instance.isFavorite(
                              imageProduct,
                            );
                            return Container(
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.46),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.26),
                                  width: 0.8,
                                ),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  onTap: () => FavoritesManager.instance.toggle(
                                    imageProduct,
                                  ),
                                  customBorder: const CircleBorder(),
                                  child: Padding(
                                    padding: const EdgeInsets.all(5.5),
                                    child: Icon(
                                      isFav
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      size: 14,
                                      color: isFav
                                          ? const Color(0xFFFF4D8D)
                                          : Colors.white,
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
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        store.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3.5),
                      Row(
                        children: [
                          Icon(
                            hasReviews
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: starColor,
                            size: 13.5,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              hasReviews
                                  ? '${store.rating.toStringAsFixed(1)} (${store.reviewCount})'
                                  : 'Nova · Avalie',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: hasReviews ? titleColor : mutedColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_rounded,
                            color: accentGreen,
                            size: 12.5,
                          ),
                          const SizedBox(width: 2.5),
                          Expanded(
                            child: Text(
                              store.hasDistance
                                  ? '${store.distanceInKm.toStringAsFixed(1)} km'
                                  : (store.neighborhood.isNotEmpty
                                        ? store.neighborhood
                                        : store.city),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: mutedColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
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
