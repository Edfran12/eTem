import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/store_profile.dart';
import '../product_search_styles.dart';
import '../widgets/product_card.dart';

class StoreProfilePage extends StatelessWidget {
  const StoreProfilePage({required this.store, super.key});

  final StoreProfile store;

  @override
  Widget build(BuildContext context) {
    final categories = store.categories;

    return Scaffold(
      backgroundColor: productSearchBackground,
      appBar: AppBar(
        title: const Text('Perfil da loja'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: productSearchBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: productSearchSoftGreen,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: AppColors.primaryGreen,
                        size: 31,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        store.name,
                        style: const TextStyle(
                          color: AppColors.darkPetrol,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _StoreInfoRow(
                  icon: Icons.location_on_outlined,
                  text:
                      '${store.neighborhood}, ${store.city} · '
                      '${store.distanceInKm.toStringAsFixed(1)} km',
                ),
                const SizedBox(height: 9),
                _StoreInfoRow(
                  icon: Icons.inventory_2_outlined,
                  text:
                      '${store.products.length} '
                      '${store.products.length == 1 ? 'produto cadastrado' : 'produtos cadastrados'}',
                ),
                const SizedBox(height: 15),
                const Text(
                  'Categorias disponíveis',
                  style: TextStyle(
                    color: AppColors.darkPetrol,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final category in categories)
                      Chip(
                        label: Text(category),
                        visualDensity: VisualDensity.compact,
                        backgroundColor: productSearchSoftGreen,
                        side: BorderSide.none,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Produtos de ${store.name}',
            style: const TextStyle(
              color: AppColors.darkPetrol,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 11),
          SizedBox(
            height: 348,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: store.products.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) => SizedBox(
                width: 214,
                child: ProductCard(product: store.products[index]),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Perfil montado com os produtos e a localização cadastrados para esta loja.',
            style: TextStyle(
              color: productSearchMuted,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreInfoRow extends StatelessWidget {
  const _StoreInfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.primaryGreen),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: productSearchMuted, fontSize: 12),
          ),
        ),
      ],
    );
  }
}
