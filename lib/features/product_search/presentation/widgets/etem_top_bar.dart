import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class EtemTopBar extends StatelessWidget {
  const EtemTopBar({
    super.key,
    required this.onOpenMenu,
    required this.locationLabel,
    required this.onSelectLocation,
    this.compareCount = 2,
    required this.onTapCompare,
    this.cartCount = 2,
    this.onTapCart,
  });

  final VoidCallback onOpenMenu;
  final String locationLabel;
  final VoidCallback onSelectLocation;
  final int compareCount;
  final VoidCallback onTapCompare;
  final int cartCount;
  final VoidCallback? onTapCart;

  @override
  Widget build(BuildContext context) {
    final effectiveCartCount = cartCount > 0 ? cartCount : compareCount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Row(
        children: [
          // Hambúrguer
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onOpenMenu,
              borderRadius: BorderRadius.circular(10),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Icon(
                  Icons.menu_rounded,
                  color: AppColors.darkTeal,
                  size: 26,
                ),
              ),
            ),
          ),

          const SizedBox(width: 6),

          // Logo eT eTem
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF00A86B),
                      Color(0xFF0D9488),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1F00A86B),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                    children: [
                      TextSpan(
                        text: 'e',
                        style: TextStyle(color: Colors.white),
                      ),
                      TextSpan(
                        text: 'T',
                        style: TextStyle(color: Color(0xFF86EFAC)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 5),
              const Text(
                'eTem',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppColors.darkTeal,
                  letterSpacing: -0.8,
                ),
              ),
            ],
          ),

          // Localização centralizada com flexibilidade para telas estreitas
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onSelectLocation,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 15,
                          color: AppColors.darkTeal,
                        ),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            locationLabel.contains('Centro')
                                ? 'Feira de Santana - BA'
                                : locationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkTeal,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 15,
                          color: AppColors.darkTeal,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Carrinho de Compras com Badge Vermelho
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTapCart ?? onTapCompare,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(
                      Icons.shopping_cart_outlined,
                      color: AppColors.darkTeal,
                      size: 24,
                    ),
                    if (effectiveCartCount > 0)
                      Positioned(
                        top: -4,
                        right: -6,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444),
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            effectiveCartCount.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
