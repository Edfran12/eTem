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
      // 1. TOPO BRANCO COM LOGO eT eTem + ÍCONE TEMÁTICO + LOCALIZAÇÃO
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leadingWidth: 40,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.darkTeal,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            // Logo Circular eT
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF042633),
                    Color(0xFF0A4E49),
                  ],
                ),
                border: Border.all(color: const Color(0xFF34D399), width: 1.5),
              ),
              alignment: Alignment.center,
              child: RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                  children: [
                    TextSpan(text: 'e', style: TextStyle(color: Colors.white)),
                    TextSpan(text: 'T', style: TextStyle(color: Color(0xFF86EFAC))),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),

            // Texto "eTem"
            const Text(
              'eTem',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AppColors.darkTeal,
                letterSpacing: -0.8,
              ),
            ),
            const SizedBox(width: 4),

            // Ícone Temático ao lado do logo (ex: floco de neve azul claro no Inverno)
            _buildTopThematicIcon(campaign),
          ],
        ),
        actions: [
          // Localização Feira de Santana - BA
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.location_on,
                  size: 16,
                  color: AppColors.darkTeal,
                ),
                const SizedBox(width: 3),
                const Text(
                  'Feira de Santana - BA',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkTeal,
                  ),
                ),
              ],
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFF1F5F9), height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 2. BANNER TEMÁTICO PERSONALIZADO (ESTILO INVERNO / TEMPORADAS)
            _buildThematicBanner(campaign),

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

  /// Ícone temático que aparece no topo branco ao lado do logo "eTem"
  Widget _buildTopThematicIcon(Campaign campaign) {
    if (campaign.id == 'campaign-inverno' || campaign.title.toLowerCase().contains('inverno')) {
      return const Icon(
        Icons.ac_unit_rounded,
        size: 16,
        color: Color(0xFF67B5CC),
      );
    } else if (campaign.id == 'campaign-verao' || campaign.title.toLowerCase().contains('verão')) {
      return const Icon(
        Icons.wb_sunny_rounded,
        size: 16,
        color: Color(0xFFF59E0B),
      );
    } else if (campaign.id == 'campaign-natal' || campaign.title.toLowerCase().contains('natal')) {
      return const Icon(
        Icons.card_giftcard_rounded,
        size: 16,
        color: Color(0xFFE11D48),
      );
    }
    return Text(campaign.iconEmoji, style: const TextStyle(fontSize: 14));
  }

  /// Constrói o banner temático fiel à imagem de referência
  Widget _buildThematicBanner(Campaign campaign) {
    final isInverno = campaign.id == 'campaign-inverno' ||
        campaign.title.toLowerCase().contains('inverno');
    final isVerao = campaign.id == 'campaign-verao' ||
        campaign.title.toLowerCase().contains('verão');
    final isNatal = campaign.id == 'campaign-natal' ||
        campaign.title.toLowerCase().contains('natal');

    // Paleta de fundo de acordo com a temporada
    final Color bgStart = isInverno
        ? const Color(0xFF03222D)
        : isVerao
            ? const Color(0xFF063F47)
            : isNatal
                ? const Color(0xFF550E18)
                : const Color(0xFF073B3A);

    final Color bgEnd = isInverno
        ? const Color(0xFF09394A)
        : isVerao
            ? const Color(0xFF0B5864)
            : isNatal
                ? const Color(0xFF731422)
                : campaign.accentColor;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bgStart, bgEnd],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18073B3A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Efeitos gráficos temáticos nas laterais
          if (isInverno) ...[
            // Curva glacial na lateral direita
            Positioned(
              right: -30,
              top: -20,
              bottom: -20,
              child: Container(
                width: 140,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.centerRight,
                    radius: 1.0,
                    colors: [
                      const Color(0xFF388DA8).withValues(alpha: 0.45),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Floco de neve grande na direita
            Positioned(
              right: 12,
              bottom: 12,
              child: Icon(
                Icons.ac_unit_rounded,
                size: 74,
                color: const Color(0xFF67B5CC).withValues(alpha: 0.35),
              ),
            ),
            // Floco de neve no topo direito
            Positioned(
              right: 64,
              top: 18,
              child: Icon(
                Icons.ac_unit_rounded,
                size: 38,
                color: const Color(0xFF67B5CC).withValues(alpha: 0.22),
              ),
            ),
            // Ondulação suave na lateral esquerda (textura de aconchego)
            Positioned(
              left: -40,
              top: 10,
              child: Container(
                width: 90,
                height: 160,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF236A84).withValues(alpha: 0.3),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ] else if (isVerao) ...[
            // Sol e raios suaves na direita
            Positioned(
              right: -10,
              top: 10,
              child: Icon(
                Icons.wb_sunny_rounded,
                size: 82,
                color: const Color(0xFFF59E0B).withValues(alpha: 0.32),
              ),
            ),
          ] else if (isNatal) ...[
            // Ornamentos natalinos na direita
            Positioned(
              right: 16,
              bottom: 16,
              child: Icon(
                Icons.star_rounded,
                size: 68,
                color: const Color(0xFFFBBF24).withValues(alpha: 0.3),
              ),
            ),
            Positioned(
              right: 70,
              top: 20,
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 34,
                color: const Color(0xFFFBBF24).withValues(alpha: 0.25),
              ),
            ),
          ],

          // Conteúdo textual do banner idêntico à imagem de referência
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tag / Selo Superior (ex: TEMPORADA DE INVERNO)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    campaign.tag.toUpperCase(),
                    style: TextStyle(
                      color: isInverno ? const Color(0xFFC7ECF8) : Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Headline (Título de Impacto)
                Text(
                  campaign.headline,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    height: 1.15,
                    letterSpacing: -0.5,
                  ),
                ),

                const SizedBox(height: 8),

                // Subtítulo / Descrição de aconchego
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Text(
                    campaign.description,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 12.5,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Botão / Pílula Branca com Cantos Arredondados
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Explorando ofertas da ${campaign.title}!'),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: AppColors.darkTeal,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x22000000),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            campaign.actionLabel,
                            style: const TextStyle(
                              color: Color(0xFF073B3A),
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
