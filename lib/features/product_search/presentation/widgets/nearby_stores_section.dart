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
    super.key,
  });

  final List<Product> products;
  final String city;

  @override
  Widget build(BuildContext context) {
    final stores = StoreProfile.fromProducts(products);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Lojas perto de você',
                      style: TextStyle(
                        color: AppColors.darkPetrol,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      city.isEmpty
                          ? 'Descubra lojas e produtos da região.'
                          : 'Descubra lojas em $city.',
                      style: const TextStyle(
                        color: productSearchMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (stores.isNotEmpty)
                Text(
                  '${stores.length} ${stores.length == 1 ? 'loja' : 'lojas'}',
                  style: const TextStyle(
                    color: productSearchMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (stores.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: productSearchBorder),
              ),
              child: const Text(
                'Ainda não há lojas com produtos disponíveis nesta região.',
                style: TextStyle(color: productSearchMuted, fontSize: 13),
              ),
            )
          else
            for (final store in stores) ...[
              _StorePreviewCard(store: store),
              if (store != stores.last) const SizedBox(height: 9),
            ],
        ],
      ),
    );
  }
}

class _StorePreviewCard extends StatelessWidget {
  const _StorePreviewCard({required this.store});

  final StoreProfile store;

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
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: productSearchBorder),
            boxShadow: const [
              BoxShadow(
                color: Color(0x07173738),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: productSearchSoftGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: AppColors.primaryGreen,
                  size: 27,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkPetrol,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      store.categories.join(' e '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: productSearchMuted,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.near_me_rounded,
                          size: 13,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${store.neighborhood} · ${store.distanceInKm.toStringAsFixed(1)} km',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.primaryGreen,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${store.products.length} ${store.products.length == 1 ? 'produto' : 'produtos'}',
                          style: const TextStyle(
                            color: productSearchMuted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: productSearchMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
