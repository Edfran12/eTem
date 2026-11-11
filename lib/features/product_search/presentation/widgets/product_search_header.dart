import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../product_search_styles.dart';
import 'section_eyebrow.dart';

class ProductSearchHeader extends StatelessWidget {
  const ProductSearchHeader({
    required this.city,
    required this.onLocationTap,
    super.key,
  });

  final String city;
  final VoidCallback onLocationTap;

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
        const SizedBox(height: 20),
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
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFEAF8F1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFD6EFE3)),
        ),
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
