import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/product.dart';
import '../product_search_styles.dart';
import 'product_card.dart';
import 'section_eyebrow.dart';

class NearbyProductsSection extends StatelessWidget {
  const NearbyProductsSection({
    required this.products,
    required this.nearbyOnly,
    required this.onNearbyChanged,
    required this.onFiltersTap,
    required this.onMapTap,
    super.key,
  });

  final List<Product> products;
  final bool nearbyOnly;
  final ValueChanged<bool> onNearbyChanged;
  final VoidCallback onFiltersTap;
  final VoidCallback onMapTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionEyebrow(
                icon: Icons.auto_awesome_rounded,
                label: 'FEITO PARA VOCÊ',
              ),
              const SizedBox(height: 8),
              const Text(
                'Produtos perto de você',
                style: TextStyle(
                  color: AppColors.darkPetrol,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Encontre em lojas físicas da sua cidade.',
                style: TextStyle(color: productSearchMuted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 9,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: onMapTap,
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text('Ver no mapa'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF138B69),
                      padding: const EdgeInsets.symmetric(horizontal: 0),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _RoundAction(
                    tooltip: 'Filtros de cidade e CEP',
                    icon: Icons.tune_rounded,
                    onTap: onFiltersTap,
                  ),
                  FilterChip(
                    selected: nearbyOnly,
                    showCheckmark: false,
                    onSelected: onNearbyChanged,
                    avatar: const Icon(Icons.filter_list_rounded, size: 15),
                    label: Text(nearbyOnly ? 'Até 2 km' : 'Perto de mim'),
                    labelStyle: const TextStyle(
                      color: AppColors.darkPetrol,
                      fontSize: 12,
                    ),
                    backgroundColor: Colors.white,
                    selectedColor: const Color(0xFFE1F7EE),
                    side: const BorderSide(color: productSearchBorder),
                    shape: const StadiumBorder(),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        if (products.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: _EmptyResults(),
          )
        else
          SizedBox(
            height: 326,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: products.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) =>
                  ProductCard(product: products[index]),
            ),
          ),
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Text(
                'DESLIZE PARA EXPLORAR',
                style: TextStyle(
                  color: productSearchMuted,
                  fontSize: 9,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(width: 8),
              Expanded(child: Divider(color: productSearchBorder)),
              SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: productSearchMuted,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 34,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, size: 17),
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.darkPetrol,
          side: const BorderSide(color: productSearchBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
          padding: EdgeInsets.zero,
        ),
      ),
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: productSearchBorder),
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off_rounded, size: 34, color: productSearchMuted),
          SizedBox(height: 9),
          Text(
            'Nenhum produto encontrado. Tente outra busca ou cidade.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.darkPetrol, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
