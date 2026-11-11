import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../favorites/data/favorites_manager.dart';
import '../../domain/entities/product.dart';
import '../product_search_styles.dart';
import '../widgets/sneaker_illustration.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({required this.product, super.key});

  final Product product;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  bool _hasExpressedInterest = false;

  bool get _isFavorite => FavoritesManager.instance.isFavorite(widget.product);

  void _toggleFavorite() {
    final isAdded = FavoritesManager.instance.toggle(widget.product);
    setState(() {});
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAdded
              ? 'Adicionado aos seus favoritos!'
              : 'Removido dos seus favoritos.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showInterestModal() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (bottomSheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: productSearchBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F8F1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    color: AppColors.primaryGreen,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.product.store,
                        style: const TextStyle(
                          color: AppColors.darkPetrol,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${widget.product.neighborhood} · ${widget.product.distanceInKm.toStringAsFixed(1)} km de você',
                        style: const TextStyle(
                          color: productSearchMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9F8),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: productSearchBorder),
              ),
              child: Text(
                'Olá! Vi o produto "${widget.product.name}" por ${widget.product.price} no eTem e gostaria de confirmar a disponibilidade.',
                style: const TextStyle(
                  color: AppColors.darkPetrol,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(bottomSheetContext).pop();
                setState(() => _hasExpressedInterest = true);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Interesse registrado! Em breve você poderá abrir direto no WhatsApp da loja.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.send_rounded, size: 18),
              label: const Text('Enviar mensagem para a loja'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final productColor = _productColor(product.category);

    return Scaffold(
      backgroundColor: productSearchBackground,
      appBar: AppBar(
        title: Text(
          product.category,
          style: const TextStyle(
            color: AppColors.darkPetrol,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Favoritar',
            icon: Icon(
              _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: _isFavorite ? const Color(0xFFE46E4E) : AppColors.darkPetrol,
            ),
            onPressed: _toggleFavorite,
          ),
          IconButton(
            tooltip: 'Compartilhar',
            icon: const Icon(
              Icons.share_outlined,
              color: AppColors.darkPetrol,
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Link do produto copiado!')),
              );
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: productSearchBorder, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 260,
              color: Colors.white,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    margin: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F5F4),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Center(
                      child: product.category == 'Moda'
                          ? Transform(
                              transform: Matrix4.diagonal3Values(1.6, 1.6, 1.0),
                              alignment: Alignment.center,
                              child: const SneakerIllustration(),
                            )
                          : Icon(
                              _productIcon(product.category),
                              size: 110,
                              color: productColor.withValues(alpha: 0.8),
                            ),
                    ),
                  ),
                  Positioned(
                    top: 32,
                    left: 32,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEEE8),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '-${product.discount}% OFF',
                        style: const TextStyle(
                          color: Color(0xFFE46E4E),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        product.price,
                        style: const TextStyle(
                          color: Color(0xFF15966F),
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        product.oldPrice,
                        style: const TextStyle(
                          color: Color(0xFF9AA5A3),
                          fontSize: 15,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    product.name,
                    style: const TextStyle(
                      color: AppColors.darkPetrol,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9F8F1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 14,
                          color: Color(0xFF15966F),
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Disponível para retirada imediata',
                          style: TextStyle(
                            color: Color(0xFF15966F),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ONDE ENCONTRAR',
                    style: TextStyle(
                      color: productSearchMuted,
                      fontSize: 11,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD6F5E8),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          color: AppColors.primaryGreen,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.store,
                              style: const TextStyle(
                                color: AppColors.darkPetrol,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${product.neighborhood}, ${product.city}',
                              style: const TextStyle(
                                color: Color(0xFF607475),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7FAF8),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: productSearchBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.near_me_rounded,
                          color: Color(0xFF15966F),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Aprox. ${product.distanceInKm.toStringAsFixed(1)} km do seu local',
                          style: const TextStyle(
                            color: AppColors.darkPetrol,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Color(0xFFE9EFED)),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x0A173738),
              blurRadius: 10,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            IconButton.filledTonal(
              tooltip: 'Favoritar',
              onPressed: _toggleFavorite,
              icon: Icon(
                _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: _isFavorite ? const Color(0xFFE46E4E) : AppColors.darkPetrol,
              ),
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFFF0F4F2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: _showInterestModal,
                icon: Icon(
                  _hasExpressedInterest
                      ? Icons.check_circle_rounded
                      : Icons.chat_outlined,
                  size: 18,
                ),
                label: Text(
                  _hasExpressedInterest
                      ? 'Interesse registrado'
                      : 'Tenho interesse',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _hasExpressedInterest
                      ? const Color(0xFF138B69)
                      : AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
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

