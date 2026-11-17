import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/campaigns_store.dart';
import '../../domain/entities/campaign.dart';
import '../pages/campaign_page.dart';
import '../pages/seasonal_campaigns_management_page.dart';

class SeasonalCampaignsSection extends StatefulWidget {
  const SeasonalCampaignsSection({
    super.key,
    this.onTapCampaign,
    this.onTapViewAll,
    this.showAdminManageButton = true,
  });

  final ValueChanged<Campaign>? onTapCampaign;
  final VoidCallback? onTapViewAll;
  final bool showAdminManageButton;

  @override
  State<SeasonalCampaignsSection> createState() => _SeasonalCampaignsSectionState();
}

class _SeasonalCampaignsSectionState extends State<SeasonalCampaignsSection> {
  final PageController _pageController = PageController(viewportFraction: 0.88);
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Campaign>>(
      valueListenable: CampaignsStore.campaignsNotifier,
      builder: (context, allCampaigns, _) {
        final seasons = allCampaigns.where((c) => c.isActive).toList()
          ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

        // Garante que o índice atual seja válido quando a lista mudar.
        if (_currentPage >= seasons.length && seasons.isNotEmpty) {
          _currentPage = seasons.length - 1;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabeçalho da Seção com Ícone de Estrela e Botões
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
                            Icons.star_outline_rounded,
                            color: AppColors.primaryGreen,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Flexible(
                          child: Text(
                            'Explore as Temporadas',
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

                  // Botão de Gestão / Criação de Temporadas para o Administrador
                  if (widget.showAdminManageButton) ...[
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                const SeasonalCampaignsManagementPage(),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6F7F0),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.primaryGreen.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.tune_rounded,
                              size: 13,
                              color: AppColors.primaryGreen,
                            ),
                            SizedBox(width: 3),
                            Text(
                              'Gerenciar',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],

                  // Link Ver Todas
                  InkWell(
                    onTap: widget.onTapViewAll ??
                        () {
                          if (seasons.isNotEmpty) {
                            _openCampaign(context, seasons.first);
                          }
                        },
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

            if (seasons.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: Color(0xFF64748B),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Nenhuma temporada ativa no momento.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const SeasonalCampaignsManagementPage(),
                            ),
                          );
                        },
                        child: const Text('Ativar'),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              // Carrossel horizontal com efeito peek (prévia do próximo card)
              SizedBox(
                height: 150,
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: seasons.length,
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  itemBuilder: (context, index) {
                    final season = seasons[index];
                    return Padding(
                      padding: EdgeInsets.only(
                        right: index == seasons.length - 1 ? 16 : 8,
                        left: index == 0 ? 16 : 0,
                      ),
                      child: _SeasonCard(
                        campaign: season,
                        onTap: () {
                          if (widget.onTapCampaign != null) {
                            widget.onTapCampaign!(season);
                          } else {
                            _openCampaign(context, season);
                          }
                        },
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 10),

              // Indicadores de página (dots) do carrossel
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(seasons.length, (index) {
                  final isActive = index == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: isActive ? 20 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: isActive
                          ? AppColors.primaryGreen
                          : const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),

              // Dica visual de que é um carrossel (apenas se houver mais de 1 card)
              if (seasons.length > 1) ...[
                const SizedBox(height: 6),
                const Center(
                  child: Text(
                    'Arraste para ver mais temporadas',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ],
        );
      },
    );
  }

  void _openCampaign(BuildContext context, Campaign campaign) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CampaignPage(campaign: campaign),
      ),
    );
  }
}

class _SeasonCard extends StatelessWidget {
  const _SeasonCard({
    required this.campaign,
    required this.onTap,
  });

  final Campaign campaign;
  final VoidCallback onTap;

  /// Prioridade: dados locais (picker) → URL de rede → gradiente fallback
  Widget _buildCardImage(Campaign campaign) {
    // 1. Imagem do device picker (base64)
    if (campaign.cardImageData != null) {
      try {
        final bytes = base64Decode(campaign.cardImageData!);
        return Image.memory(bytes, fit: BoxFit.cover);
      } catch (_) {}
    }
    // 2. URL de rede (campanhas pré-definidas com Unsplash)
    if (campaign.useBannerImage && campaign.cardImageUrl.isNotEmpty) {
      return Image.network(
        campaign.cardImageUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _FallbackHeader(campaign: campaign),
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return _FallbackHeader(campaign: campaign);
        },
      );
    }
    // 3. Gradiente temático
    return _FallbackHeader(campaign: campaign);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: campaign.backgroundColor,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A073B3A),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Imagem Superior ou Gradiente com Ícone
              SizedBox(
                height: 74,
                width: double.infinity,
                child: _buildCardImage(campaign),
              ),

              // Conteúdo Inferior: Ícone + Título e Subtítulo
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          campaign.iconEmoji,
                          style: const TextStyle(fontSize: 13),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            campaign.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.darkTeal,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      campaign.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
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

class _FallbackHeader extends StatelessWidget {
  const _FallbackHeader({required this.campaign});

  final Campaign campaign;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            campaign.accentColor.withValues(alpha: 0.8),
            campaign.accentColor,
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        campaign.iconEmoji,
        style: const TextStyle(fontSize: 28),
      ),
    );
  }
}
