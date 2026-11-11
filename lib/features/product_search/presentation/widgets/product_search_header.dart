import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../product_search_styles.dart';
import 'section_eyebrow.dart';

class ProductSearchHeader extends StatelessWidget {
  const ProductSearchHeader({
    required this.city,
    required this.productController,
    required this.onLocationTap,
    required this.onProductChanged,
    super.key,
  });

  final String city;
  final TextEditingController productController;
  final VoidCallback onLocationTap;
  final ValueChanged<String> onProductChanged;

  @override
  Widget build(BuildContext context) {
    final locationLabel = city.isEmpty
        ? 'Escolher cidade'
        : city == 'Feira de Santana'
        ? '$city, BA'
        : city;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _LocationHeader(city: locationLabel, onTap: onLocationTap),
        ),
        const SizedBox(height: 30),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionEyebrow(
                icon: Icons.remove_rounded,
                label: 'ENCONTRE O QUE SUA CIDADE TEM',
              ),
              const SizedBox(height: 10),
              const _Headline(),
              const SizedBox(height: 8),
              Text(
                city.isEmpty
                    ? 'Compare preços e encontre hoje nas lojas da sua cidade.'
                    : 'Compare preços e encontre hoje nas lojas de $city.',
                style: const TextStyle(
                  color: productSearchMuted,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              _ProductSearchField(
                controller: productController,
                onChanged: onProductChanged,
                onFilterTap: onLocationTap,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LocationHeader extends StatelessWidget {
  const _LocationHeader({required this.city, required this.onTap});

  final String city;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.location_on_rounded,
              size: 17,
              color: AppColors.primaryGreen,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                city,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.darkPetrol,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 3),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 17),
          ],
        ),
      ),
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    return const Text.rich(
      TextSpan(
        style: TextStyle(
          color: AppColors.darkPetrol,
          fontSize: 29,
          height: 1.1,
          fontWeight: FontWeight.w800,
        ),
        children: [
          TextSpan(text: 'Tem perto? '),
          TextSpan(
            text: 'eTem!',
            style: TextStyle(color: AppColors.primaryGreen),
          ),
        ],
      ),
    );
  }
}

class _ProductSearchField extends StatelessWidget {
  const _ProductSearchField({
    required this.controller,
    required this.onChanged,
    required this.onFilterTap,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilterTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: productSearchBorder),
        borderRadius: BorderRadius.circular(17),
        boxShadow: const [
          BoxShadow(
            color: Color(0x07173738),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 15),
          const Icon(Icons.search_rounded, color: productSearchMuted, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'Qual item você procura?',
                hintStyle: TextStyle(color: productSearchMuted, fontSize: 13),
                isDense: true,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Filtros de cidade e CEP',
            onPressed: onFilterTap,
            icon: const Icon(Icons.tune_rounded, size: 19),
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFFE9F8F1),
              foregroundColor: const Color(0xFF138B69),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }
}
