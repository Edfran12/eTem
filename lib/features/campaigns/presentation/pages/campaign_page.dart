import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../product_search/data/datasources/demo_products.dart';
import '../../../product_search/domain/entities/product.dart';
import '../../../product_search/presentation/widgets/product_card.dart';
import '../../domain/entities/campaign.dart';

class CampaignPage extends StatefulWidget {
  const CampaignPage({
    super.key,
    required this.campaign,
  });

  final Campaign campaign;

  @override
  State<CampaignPage> createState() => _CampaignPageState();
}

class _CampaignPageState extends State<CampaignPage> {
  String? _selectedCategoryFilter;

  @override
  Widget build(BuildContext context) {
    final campaign = widget.campaign;

    // Filtra produtos relevantes com base nas categorias selecionadas para a temporada
    List<Product> filteredProducts = demoProducts.where((p) {
      if (campaign.relatedCategories.isEmpty) return true;

      // Se o usuário clicou em uma categoria específica no topo
      if (_selectedCategoryFilter != null) {
        return p.category.toLowerCase().contains(_selectedCategoryFilter!.toLowerCase()) ||
            p.name.toLowerCase().contains(_selectedCategoryFilter!.toLowerCase());
      }

      // Filtro geral da temporada
      return campaign.relatedCategories.any((cat) {
        final c = cat.toLowerCase();
        return p.category.toLowerCase().contains(c) ||
            p.name.toLowerCase().contains(c) ||
            p.description.toLowerCase().contains(c);
      });
    }).toList();

    // Se nenhum produto coincidir com as categorias da temporada, usa uma amostra para a vitrine não ficar vazia
    if (filteredProducts.isEmpty) {
      filteredProducts = demoProducts.take(4).toList();
    }

    return Scaffold(
      backgroundColor: AppColors.iceBackground,
      appBar: AppBar(
        backgroundColor: campaign.accentColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(campaign.iconEmoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Text(
              campaign.title,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Compartilhando temporada: ${campaign.title}'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppColors.darkTeal,
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner Principal Temático (Com Imagem ou Gradiente)
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    campaign.accentColor,
                    campaign.accentColor.withValues(alpha: 0.85),
                  ],
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14073B3A),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Imagem de fundo se estiver habilitada
                  if (campaign.useBannerImage && campaign.bannerImageUrl.isNotEmpty)
                    Positioned.fill(
                      child: Opacity(
                        opacity: 0.25,
                        child: Image.network(
                          campaign.bannerImageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const SizedBox.shrink(),
                        ),
                      ),
                    ),

                  // Conteúdo Textual do Banner
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            campaign.tag.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          campaign.headline,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          campaign.description,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                        if (campaign.calloutMessage != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  campaign.iconEmoji,
                                  style: const TextStyle(fontSize: 18),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    campaign.calloutMessage!,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.darkTeal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Categorias Selecionadas para Esta Temporada
            if (campaign.relatedCategories.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: campaign.backgroundColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        campaign.iconData,
                        size: 16,
                        color: campaign.accentColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Categorias da Temporada',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkTeal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 38,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: campaign.relatedCategories.length + 1,
                  separatorBuilder: (context, index) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      final isAll = _selectedCategoryFilter == null;
                      return ChoiceChip(
                        selected: isAll,
                        label: const Text('Todas'),
                        selectedColor: campaign.accentColor,
                        labelStyle: TextStyle(
                          color: isAll ? Colors.white : AppColors.darkTeal,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        onSelected: (_) => setState(() => _selectedCategoryFilter = null),
                      );
                    }
                    final cat = campaign.relatedCategories[index - 1];
                    final isSelected = _selectedCategoryFilter == cat;
                    return ChoiceChip(
                      selected: isSelected,
                      label: Text(cat),
                      selectedColor: campaign.accentColor,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColors.darkTeal,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _selectedCategoryFilter = isSelected ? null : cat;
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Lojas Participantes
            if (campaign.participantStoreNames.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Icon(
                      Icons.storefront_rounded,
                      size: 20,
                      color: AppColors.darkTeal,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Lojas Participantes',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkTeal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: campaign.participantStoreNames.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final store = campaign.participantStoreNames[index];
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x06073B3A),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: campaign.accentColor.withValues(alpha: 0.15),
                            child: Text(
                              store.substring(0, 1).toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: campaign.accentColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            store,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkTeal,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Vitrine de Produtos da Temporada
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    campaign.sectionTitle ?? 'Produtos da Temporada',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkTeal,
                    ),
                  ),
                  Text(
                    '${filteredProducts.length} itens encontrados',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.72,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: filteredProducts.length,
                itemBuilder: (context, index) {
                  final prod = filteredProducts[index];
                  return ProductCard(product: prod);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
