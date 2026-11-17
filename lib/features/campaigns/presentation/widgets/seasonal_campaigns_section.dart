import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/campaigns_store.dart';
import '../../domain/entities/campaign.dart';
import '../pages/campaign_page.dart';
import '../pages/seasonal_campaigns_management_page.dart';

const double _seasonCardPageExtent = 200;
const double _seasonCardGap = 8;

double _seasonCarouselViewportWidth(
  BuildContext context, {
  double? availableWidth,
}) {
  final screenWidth = MediaQuery.sizeOf(context).width;
  return (availableWidth ?? (screenWidth - 32))
      .clamp(0.0, screenWidth)
      .toDouble();
}

/// Mantém os cards compactos e permite mostrar vários lado a lado em telas
/// largas, sem deixá-los estreitos demais em telas pequenas.
double seasonCardWidth(BuildContext context, {double? availableWidth}) {
  final viewportWidth = _seasonCarouselViewportWidth(
    context,
    availableWidth: availableWidth,
  );
  final pageExtent = math.min(viewportWidth * 0.94, _seasonCardPageExtent);
  return math.max(0.0, pageExtent - _seasonCardGap).toDouble();
}

double seasonCardHeight(BuildContext context, {double? availableWidth}) {
  final cardWidth = seasonCardWidth(context, availableWidth: availableWidth);
  return (cardWidth / 1.07).clamp(150.0, 180.0).toDouble();
}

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
  State<SeasonalCampaignsSection> createState() =>
      _SeasonalCampaignsSectionState();
}

class _SeasonalCampaignsSectionState extends State<SeasonalCampaignsSection> {
  PageController? _pageController;
  double? _pageViewportFraction;
  int _currentPage = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final viewportWidth = _seasonCarouselViewportWidth(context);
    if (viewportWidth <= 0) return;

    final fraction =
        (math.min(viewportWidth * 0.94, _seasonCardPageExtent) / viewportWidth)
            .toDouble();
    if (_pageViewportFraction == fraction) return;

    final previousPage = _pageController?.hasClients == true
        ? _pageController!.page?.round() ?? _currentPage
        : _currentPage;
    _pageController?.dispose();
    _pageViewportFraction = fraction;
    _pageController = PageController(
      viewportFraction: fraction,
      initialPage: previousPage,
    );
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Campaign>>(
      valueListenable: CampaignsStore.campaignsNotifier,
      builder: (context, allCampaigns, _) {
        final seasons =
            allCampaigns
                .where(
                  (c) => c.isActive || c.startDate != null || c.endDate != null,
                )
                .toList()
              ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
        final cardHeight = seasonCardHeight(context);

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
                            'Temporadas em destaque',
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
                              color: AppColors.primaryGreen.withValues(
                                alpha: 0.3,
                              ),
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
                    onTap:
                        widget.onTapViewAll ??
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
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  height: cardHeight,
                  child: PageView.builder(
                    controller: _pageController,
                    padEnds: false,
                    itemCount: seasons.length,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    itemBuilder: (context, index) {
                      final season = seasons[index];
                      void openSeason() {
                        if (widget.onTapCampaign != null) {
                          widget.onTapCampaign!(season);
                        } else {
                          _openCampaign(context, season);
                        }
                      }

                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: _seasonCardGap / 2,
                        ),
                        child: SeasonCard(
                          campaign: season,
                          onTap: openSeason,
                          onTapAction: openSeason,
                        ),
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Indicadores de página (dots) do carrossel
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (seasons.length > 1) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6F7F0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${_currentPage + 1} / ${seasons.length}',
                        style: const TextStyle(
                          color: AppColors.darkTeal,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  ...List.generate(seasons.length, (index) {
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
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  void _openCampaign(BuildContext context, Campaign campaign) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => CampaignPage(campaign: campaign)));
  }
}

/// Card de uma temporada na seção "Explore as Temporadas".
///
/// Reutilizado também na prévia do editor para reproduzir exatamente o
/// resultado da tela inicial.
class SeasonCard extends StatelessWidget {
  const SeasonCard({
    super.key,
    required this.campaign,
    required this.onTap,
    this.onTapAction,
  });

  final Campaign campaign;
  final VoidCallback onTap;

  /// Ação do botão que abre a tela da temporada.
  final VoidCallback? onTapAction;

  /// Prioridade: dados locais (picker) → URL de rede → gradiente fallback
  Widget _buildCardImage() {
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

  String get _statusLabel => switch (campaign.status) {
    CampaignStatus.active => 'Ativa',
    CampaignStatus.upcoming => 'Em breve',
    CampaignStatus.ended => 'Encerrada',
  };

  Color get _statusColor => switch (campaign.status) {
    CampaignStatus.active => const Color(0xFF15B976),
    CampaignStatus.upcoming => const Color(0xFFF59E0B),
    CampaignStatus.ended => const Color(0xFF64748B),
  };

  IconData get _statusIcon => switch (campaign.status) {
    CampaignStatus.active => Icons.check_circle_rounded,
    CampaignStatus.upcoming => Icons.schedule_rounded,
    CampaignStatus.ended => Icons.history_rounded,
  };

  String? get _dateLabel {
    const months = [
      'janeiro',
      'fevereiro',
      'março',
      'abril',
      'maio',
      'junho',
      'julho',
      'agosto',
      'setembro',
      'outubro',
      'novembro',
      'dezembro',
    ];
    final start = campaign.startDate;
    final end = campaign.endDate;
    if (start != null && end != null) {
      return '${start.day} ${months[start.month - 1]} a '
          '${end.day} ${months[end.month - 1]}';
    }
    if (end != null) return 'Até ${end.day} de ${months[end.month - 1]}';
    if (start != null) {
      return 'A partir de ${start.day} de ${months[start.month - 1]}';
    }
    return null;
  }

  int get _storeCount => campaign.participantStoreNames.toSet().length;

  int get _offerCount => {
    ...campaign.participantProductIds,
    ...campaign.featuredProductIds,
  }.length;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: campaign.backgroundColor,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A073B3A),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isFull =
                    campaign.cardImageLayout == CampaignImageLayout.full;
                final isCompact = constraints.maxWidth < 220;
                return isFull
                    ? _buildFullCard(context, isCompact: isCompact)
                    : _buildSplitCard();
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Foto dividindo espaço com o texto (foto no topo, texto abaixo).
  Widget _buildSplitCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // A foto ocupa todo o espaço restante do card, o que reduz o corte
        // (zoom) e evita sobras vazias embaixo do conteúdo.
        Expanded(
          child: SizedBox(width: double.infinity, child: _buildCardImage()),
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
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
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
    );
  }

  /// Foto ocupando toda a área do card, com texto e botão sobrepostos.
  Widget _buildFullCard(BuildContext context, {required bool isCompact}) {
    final summary = _storeCount > 0 || _offerCount > 0
        ? [
            if (_storeCount > 0)
              isCompact
                  ? '$_storeCount lojas'
                  : '$_storeCount lojas participantes',
            if (_offerCount > 0) '$_offerCount ofertas',
          ].join(' · ')
        : null;
    final subtitle = campaign.subtitle.trim().isEmpty
        ? campaign.description
        : campaign.subtitle;

    return Stack(
      fit: StackFit.expand,
      children: [
        _buildCardImage(),
        // Gradiente escuro para legibilidade do texto sobre a foto
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.72),
                  Colors.black.withValues(alpha: 0.25),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
        ),
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _statusColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_statusIcon, size: 13, color: Colors.white),
                    const SizedBox(width: 5),
                    Text(
                      _statusLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (_dateLabel case final dateLabel?)
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 12,
                          color: AppColors.darkTeal,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            dateLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.darkTeal,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            isCompact ? 12 : 14,
            12,
            isCompact ? 12 : 14,
            isCompact ? 6 : 14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                campaign.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isCompact ? 19 : 23,
                  height: 1.04,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
              SizedBox(height: isCompact ? 3 : 5),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isCompact ? 12 : 14,
                  height: 1.18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              if (summary != null) ...[
                SizedBox(height: isCompact ? 5 : 7),
                Row(
                  children: [
                    Icon(
                      _storeCount > 0
                          ? Icons.storefront_rounded
                          : Icons.local_offer_rounded,
                      size: isCompact ? 13 : 15,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        summary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.96),
                          fontSize: isCompact ? 10 : 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              SizedBox(height: isCompact ? 6 : 9),
              _buildCardActionButton(isCompact: isCompact),
            ],
          ),
        ),
      ],
    );
  }

  /// Botão que abre a tela da temporada.
  Widget _buildCardActionButton({bool isCompact = false}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTapAction ?? onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 9 : 11,
            vertical: isCompact ? 4 : 6,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  'Explorar campanha',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFF073B3A),
                    fontSize: isCompact ? 10.5 : 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.chevron_right_rounded,
                size: isCompact ? 14 : 16,
                color: Color(0xFF073B3A),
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
      child: Text(campaign.iconEmoji, style: const TextStyle(fontSize: 28)),
    );
  }
}
