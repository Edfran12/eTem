import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class FeaturedOfferItem {
  const FeaturedOfferItem({
    required this.id,
    required this.name,
    required this.price,
    required this.oldPrice,
    required this.discountPercent,
    required this.imageUrl,
    required this.storeName,
  });

  final String id;
  final String name;
  final String price;
  final String oldPrice;
  final int discountPercent;
  final String imageUrl;
  final String storeName;
}

class FeaturedOffersSection extends StatelessWidget {
  const FeaturedOffersSection({
    super.key,
    this.onTapProduct,
    this.onTapAddToCart,
    this.onTapViewAll,
  });

  final ValueChanged<String>? onTapProduct;
  final ValueChanged<FeaturedOfferItem>? onTapAddToCart;
  final VoidCallback? onTapViewAll;

  static const List<FeaturedOfferItem> defaultOffers = [
    FeaturedOfferItem(
      id: 'offer-fone-bt',
      name: 'Fone Bluetooth\nSem Fio',
      price: 'R\$ 139,90',
      oldPrice: 'R\$ 199,90',
      discountPercent: 30,
      imageUrl: 'https://images.unsplash.com/photo-1590658268037-6bf12165a8df?auto=format&fit=crop&w=500&q=80',
      storeName: 'Eletrônicos Feira',
    ),
    FeaturedOfferItem(
      id: 'offer-smartwatch',
      name: 'Smartwatch Esportivo',
      price: 'R\$ 299,90',
      oldPrice: 'R\$ 399,90',
      discountPercent: 25,
      imageUrl: 'https://images.unsplash.com/photo-1523275335684-37898b6baf30?auto=format&fit=crop&w=500&q=80',
      storeName: 'TechStore Feira',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Cabeçalho da Seção com Ícone de Fogo/Chama
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE6F7F0),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.local_fire_department_rounded,
                        color: AppColors.primaryGreen,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: Text(
                        'Ofertas em Destaque',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkTeal,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onTapViewAll,
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Ver todas',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkTeal,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 15,
                        color: AppColors.darkTeal,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Grid com os 2 Produtos em Destaque
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: defaultOffers.map((offer) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: offer.id != defaultOffers.last.id ? 10 : 0,
                  ),
                  child: _FeaturedProductCard(
                    offer: offer,
                    onTap: () {
                      if (onTapProduct != null) {
                        onTapProduct!(offer.name);
                      }
                    },
                    onAddToCart: () {
                      if (onTapAddToCart != null) {
                        onTapAddToCart!(offer);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${offer.name.replaceAll('\n', ' ')} adicionado ao carrinho!'),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: AppColors.darkTeal,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _FeaturedProductCard extends StatelessWidget {
  const _FeaturedProductCard({
    required this.offer,
    required this.onTap,
    required this.onAddToCart,
  });

  final FeaturedOfferItem offer;
  final VoidCallback onTap;
  final VoidCallback onAddToCart;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06073B3A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Topo da Imagem com Tag de Desconto à Direita
                Stack(
                  children: [
                    Container(
                      height: 100,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Image.network(
                        offer.imageUrl,
                        fit: BoxFit.contain,
                        height: 85,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          offer.id.contains('fone')
                              ? Icons.headphones_rounded
                              : Icons.watch_rounded,
                          size: 48,
                          color: AppColors.darkTeal.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF22C55E),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          '-${offer.discountPercent}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Nome do Produto
                SizedBox(
                  height: 34,
                  child: Text(
                    offer.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkTeal,
                      height: 1.2,
                    ),
                  ),
                ),

                const SizedBox(height: 6),

                // Preço Promocional + Preço Riscado e Botão de Carrinho
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              offer.price,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primaryGreen,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              offer.oldPrice,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF94A3B8),
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),

                    // Botão Redondo Verde com Carrinho
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onAddToCart,
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: AppColors.primaryGreen,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x3300A86B),
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.shopping_cart_outlined,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
