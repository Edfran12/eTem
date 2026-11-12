import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../product_search_styles.dart';

class LocalInsightStrip extends StatelessWidget {
  const LocalInsightStrip({
    required this.city,
    required this.productCount,
    required this.nearbyCount,
    super.key,
  });

  final String city;
  final int productCount;
  final int nearbyCount;

  @override
  Widget build(BuildContext context) {
    final cityLabel = city.trim().isEmpty ? 'sua cidade' : city.trim();
    final primary = nearbyCount > 0
        ? '$nearbyCount ${nearbyCount == 1 ? 'oferta' : 'ofertas'} a até 2 km'
        : '$productCount ${productCount == 1 ? 'produto' : 'produtos'} em $cityLabel';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: productSearchSoftGreen,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: productSearchSoftGreenBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.explore_rounded,
                size: 18,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    primary,
                    style: const TextStyle(
                      color: AppColors.darkPetrol,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    nearbyCount > 0
                        ? 'Prontas para retirada perto de você'
                        : 'Compare preços nas lojas da região',
                    style: const TextStyle(
                      color: productSearchMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
