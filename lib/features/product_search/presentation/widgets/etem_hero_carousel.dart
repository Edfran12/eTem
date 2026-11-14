import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class EtemHeroCarousel extends StatelessWidget {
  const EtemHeroCarousel({
    super.key,
    this.onTapCard1,
    this.onTapCard2,
  });

  final VoidCallback? onTapCard1;
  final VoidCallback? onTapCard2;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 156,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const BouncingScrollPhysics(),
        clipBehavior: Clip.none,
        children: [
          // Card 1: Hero Principal Economia Local
          GestureDetector(
            onTap: onTapCard1,
            child: Container(
              width: 312,
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  stops: [0.0, 0.52, 1.0],
                  colors: [
                    AppColors.darkTeal,
                    AppColors.darkTealLight,
                    AppColors.primaryGreen,
                  ],
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x38073B3A),
                    blurRadius: 22,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Círculo decorativo no canto inferior
                  Positioned(
                    bottom: -28,
                    right: -24,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                  ),

                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'PERGUNTOU SE TEM?',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: Color(0xFFA7F3D0),
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'ECONOMIZE ATÉ\n40% NO BAIRRO',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                height: 1.15,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              '38 lojas locais comparadas agora',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFFD1FAE5),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Ícone Estilizado Inclinado
                      Transform.rotate(
                        angle: -12 * math.pi / 180,
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                              width: 1,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.local_offer_rounded,
                            color: Colors.white,
                            size: 38,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Card 2: Mapa ao Vivo (Peek na borda direita)
          GestureDetector(
            onTap: onTapCard2,
            child: Container(
              width: 290,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primaryGreen,
                    AppColors.turquoise,
                  ],
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x2015B976),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'MAPA AO VIVO',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                      color: AppColors.darkTeal,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'RETIRE HOJE\nSEM FRETE',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Veja a loja mais próxima →',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

