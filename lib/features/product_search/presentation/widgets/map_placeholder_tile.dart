import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../product_search_styles.dart';

class MapPlaceholderTile extends StatelessWidget {
  const MapPlaceholderTile({
    required this.neighborhood,
    required this.distanceInKm,
    required this.onMapTap,
    super.key,
    this.hasDistance = true,
    this.city = '',
  });

  final String neighborhood;
  final double distanceInKm;
  final VoidCallback onMapTap;
  final bool hasDistance;
  final String city;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onMapTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          height: 132,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: productSearchBorder),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFE8F1EE), Color(0xFFD7E8E2), Color(0xFFCBE0D8)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 28,
                left: 18,
                right: 18,
                child: CustomPaint(
                  size: const Size(double.infinity, 56),
                  painter: _StreetGridPainter(),
                ),
              ),
              Positioned(
                top: 44,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primaryGreen,
                        width: 2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x22173738),
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: AppColors.primaryGreen,
                      size: 24,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 10,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        hasDistance
                            ? 'Aprox. ${distanceInKm.toStringAsFixed(1)} km · $neighborhood'
                            : [
                                neighborhood,
                                city,
                              ].where((part) => part.isNotEmpty).join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.darkPetrol,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: onMapTap,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF138B69),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Ver no mapa'),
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

class _StreetGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF9BB8AE).withValues(alpha: 0.45)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final horizontalYs = [
      size.height * 0.25,
      size.height * 0.55,
      size.height * 0.85,
    ];
    for (final y in horizontalYs) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    final verticalXs = [
      size.width * 0.18,
      size.width * 0.42,
      size.width * 0.68,
      size.width * 0.9,
    ];
    for (final x in verticalXs) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
