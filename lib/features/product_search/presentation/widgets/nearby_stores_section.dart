import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/store_profile.dart';
import '../pages/store_profile_page.dart';
import '../product_search_styles.dart';

class NearbyStoresSection extends StatelessWidget {
  const NearbyStoresSection({
    required this.products,
    required this.city,
    this.onMapTap,
    super.key,
  });

  final List<Product> products;
  final String city;
  final VoidCallback? onMapTap;

  @override
  Widget build(BuildContext context) {
    final stores = StoreProfile.fromProducts(products);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                child: Text(
                  'Lojas perto de você',
                  style: TextStyle(
                    color: AppColors.darkPetrol,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (onMapTap != null)
                TextButton(
                  onPressed: onMapTap,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryGreen,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Mapa',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (stores.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: productSearchBorder),
              ),
              child: Text(
                'Ainda não há lojas com produtos disponíveis ${city.isEmpty ? 'nesta região' : 'em $city'}.',
                style: TextStyle(color: productSearchMuted, fontSize: 13),
              ),
            )
          else
            for (final store in stores) ...[
              _StorePreviewCard(
                store: store,
                useDarkAvatar: stores.indexOf(store).isOdd,
              ),
              if (store != stores.last) const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _StorePreviewCard extends StatelessWidget {
  const _StorePreviewCard({required this.store, required this.useDarkAvatar});

  final StoreProfile store;
  final bool useDarkAvatar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => StoreProfilePage(store: store),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: productSearchBorder),
            boxShadow: const [
              BoxShadow(
                color: Color(0x07173738),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: useDarkAvatar
                      ? AppColors.darkPetrol
                      : productSearchSoftGreen,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Text(
                  _initials(store.name),
                  style: TextStyle(
                    color: useDarkAvatar
                        ? const Color(0xFF5EF2B5)
                        : AppColors.darkPetrol,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            store.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.darkPetrol,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (store.hasDistance && store.distanceInKm <= 2)
                          const Icon(
                            Icons.circle,
                            size: 6,
                            color: AppColors.primaryGreen,
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      store.categories.join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: productSearchMuted,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            store.hasDistance
                                ? _distanceLabel(store.distanceInKm)
                                : store.city,
                            style: const TextStyle(
                              color: AppColors.darkPetrol,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            '${store.products.length} ${store.products.length == 1 ? 'item disponível' : 'itens disponíveis'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.primaryGreen,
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
            ],
          ),
        ),
      ),
    );
  }
}

String _initials(String storeName) {
  final words = storeName.trim().split(RegExp(r'\s+'));
  if (words.length > 1) {
    return '${words.first[0]}${words[1][0]}'.toUpperCase();
  }
  return words.first.substring(0, words.first.length.clamp(0, 2)).toUpperCase();
}

String _distanceLabel(double distanceInKm) {
  if (distanceInKm < 1) {
    return '${(distanceInKm * 1000).round()} m';
  }
  return '${distanceInKm.toStringAsFixed(1).replaceAll('.', ',')} km';
}
