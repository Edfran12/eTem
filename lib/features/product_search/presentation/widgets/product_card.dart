import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/product.dart';
import '../product_search_styles.dart';
import 'sneaker_illustration.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({required this.product, super.key});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final productColor = _productColor(product.category);
    return Container(
      width: 214,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: productSearchBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x07173738),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 112,
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F2F1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: product.category == 'Moda'
                        ? const SneakerIllustration()
                        : Icon(
                            _productIcon(product.category),
                            size: 64,
                            color: productColor.withValues(alpha: 0.8),
                          ),
                  ),
                ),
                Positioned(
                  top: 7,
                  left: 7,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEEE8),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      '-${product.discount}%',
                      style: const TextStyle(
                        color: Color(0xFFE46E4E),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 5,
                  right: 5,
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: () => _showNotice(
                        context,
                        'Favoritos serão conectados depois.',
                      ),
                      customBorder: const CircleBorder(),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.favorite_border_rounded,
                          size: 16,
                          color: productSearchMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.darkPetrol,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            product.store,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: productSearchMuted, fontSize: 10),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: Color(0xFF2FAE83),
                size: 12,
              ),
              const SizedBox(width: 3),
              Text(
                '${product.neighborhood} · ${product.distanceInKm.toStringAsFixed(1)} km',
                style: const TextStyle(
                  color: Color(0xFF2FAE83),
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            product.oldPrice,
            style: const TextStyle(
              color: Color(0xFF9AA5A3),
              fontSize: 9,
              decoration: TextDecoration.lineThrough,
            ),
          ),
          Text(
            product.price,
            style: const TextStyle(
              color: Color(0xFF15966F),
              fontSize: 16,
              height: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          SizedBox(
            height: 31,
            child: OutlinedButton.icon(
              onPressed: () => _showNotice(
                context,
                'O contato com as lojas será conectado depois.',
              ),
              icon: const Icon(Icons.favorite_border_rounded, size: 13),
              label: const Text('Tenho interesse'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF279C78),
                backgroundColor: const Color(0xFFEAF8F2),
                side: BorderSide.none,
                padding: EdgeInsets.zero,
                textStyle: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Color _productColor(String category) => switch (category) {
  'Eletrônicos' => const Color(0xFF5476D8),
  'Casa' => const Color(0xFF8F6651),
  _ => const Color(0xFF78948E),
};

IconData _productIcon(String category) => switch (category) {
  'Eletrônicos' => Icons.headphones_rounded,
  'Casa' => Icons.coffee_maker_outlined,
  _ => Icons.shopping_bag_outlined,
};

void _showNotice(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
