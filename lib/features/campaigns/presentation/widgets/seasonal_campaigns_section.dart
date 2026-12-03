import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/campaigns_store.dart';
import '../../domain/entities/campaign.dart';
import '../pages/campaign_page.dart';
import '../pages/seasonal_campaigns_management_page.dart';
import 'campaign_visual_style.dart';

const double _seasonCardPageExtent = 200;
const double _seasonCardGap = 8;

/// Identifica temporadas sazonais climáticas (Verão, Inverno, Primavera, Outono).
bool isSeasonalCampaign(Campaign campaign) {
  final text = '${campaign.id} ${campaign.title} ${campaign.tag}'.toLowerCase();
  return text.contains('verão') ||
      text.contains('verao') ||
      text.contains('inverno') ||
      text.contains('primavera') ||
      text.contains('outono');
}

double _seasonCarouselViewportWidth(
  BuildContext context, {
  double? availableWidth,
}) {
  final screenWidth = MediaQuery.sizeOf(context).width;
  return (availableWidth ?? (screenWidth - 24))
      .clamp(0.0, screenWidth)
      .toDouble();
}

/// Mantém os cards compactos em telas pequenas (2 por tela lado a lado) e
/// permite mostrar vários lado a lado em telas largas.
double seasonCardWidth(BuildContext context, {double? availableWidth}) {
  final viewportWidth = _seasonCarouselViewportWidth(
    context,
    availableWidth: availableWidth,
  );
  final pageExtent = viewportWidth < 560
      ? (viewportWidth / 2)
      : math.min(viewportWidth * 0.94, _seasonCardPageExtent);
  return math.max(0.0, pageExtent - _seasonCardGap).toDouble();
}

double seasonCardHeight(BuildContext context, {double? availableWidth}) {
  final cardWidth = seasonCardWidth(context, availableWidth: availableWidth);
  final screenHeight = MediaQuery.sizeOf(context).height;
  final factor = screenHeight >= 860 ? 1.02 : 0.96;
  return (cardWidth * factor).clamp(164.0, 186.0).toDouble();
}

class SeasonalCampaignsSection extends StatefulWidget {
  const SeasonalCampaignsSection({
    super.key,
    this.onTapCampaign,
    this.onTapViewAll,
    this.showAdminManageButton = true,
    this.seasonalOnly = false,
    this.prioritizeNonHero = true,
    this.compactHomeCards = false,
    this.showPageIndicators = true,
  });

  final ValueChanged<Campaign>? onTapCampaign;
  final VoidCallback? onTapViewAll;
  final bool showAdminManageButton;
  final bool seasonalOnly;
  final bool prioritizeNonHero;
  final bool compactHomeCards;
  final bool showPageIndicators;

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

    final fraction = viewportWidth < 560
        ? 0.5
        : (math.min(viewportWidth * 0.94, _seasonCardPageExtent) /
                  viewportWidth)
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerTextColor = isDark
        ? const Color(0xFFF1F8F7)
        : AppColors.darkTeal;
    final badgeBg = isDark ? const Color(0xFF093329) : const Color(0xFFE6F7F0);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;

    return ValueListenableBuilder<List<Campaign>>(
      valueListenable: CampaignsStore.campaignsNotifier,
      builder: (context, allCampaigns, _) {
        final allVisible =
            allCampaigns
                .where(
                  (c) =>
                      c.isPubliclyVisible() &&
                      (!widget.seasonalOnly || isSeasonalCampaign(c)),
                )
                .toList()
              ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

        // Prioriza coleções que não estão ocupando o carrossel principal da Home
        // para evitar repetição excessiva, mantendo fallback seguro se todas
        // estiverem marcadas para o carrossel.
        final nonHero = allVisible
            .where((c) => !c.showInHeroCarousel)
            .toList();
        final seasons = widget.prioritizeNonHero && nonHero.isNotEmpty
            ? nonHero
            : allVisible;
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
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: badgeBg,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.star_outline_rounded,
                            color: accentGreen,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Explore coleções',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: headerTextColor,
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
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: accentGreen.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.tune_rounded,
                                size: 13,
                                color: accentGreen,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'Gerenciar',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: accentGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],

                  // Link Ver Todas (exibe todas as coleções ativas/publicadas)
                  InkWell(
                    onTap:
                        widget.onTapViewAll ??
                        () => _openAllSeasonsSheet(context, allVisible),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Ver todas',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: accentGreen,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 15,
                            color: accentGreen,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            if (seasons.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF06251E)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: isDark
                            ? const Color(0xFF9BB8B8)
                            : const Color(0xFF64748B),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Nenhuma temporada ativa no momento.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFF9BB8B8)
                                : const Color(0xFF64748B),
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
              // Carrossel horizontal mostrando 2 temporadas alinhadas lado a lado
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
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
                          compactHomeCard: widget.compactHomeCards,
                          onTap: openSeason,
                          onTapAction: openSeason,
                        ),
                      );
                    },
                  ),
                ),
              ),

              if (widget.showPageIndicators) ...[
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
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_currentPage + 1} / ${seasons.length}',
                          style: TextStyle(
                            color: headerTextColor,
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
                              ? accentGreen
                              : (isDark
                                    ? const Color(0xFF1F4F53)
                                    : const Color(0xFFCBD5E1)),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      );
                    }),
                  ],
                ),
              ],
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

  void _openAllSeasonsSheet(BuildContext context, List<Campaign> seasons) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF092427) : Colors.white;
    final titleColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal;
    final mutedColor = isDark
        ? const Color(0xFF9BB8B8)
        : const Color(0xFF64748B);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;
    final borderColor = isDark
        ? const Color(0xFF174549)
        : const Color(0xFFE5E7EB);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.62,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        builder: (ctx, scrollController) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: borderColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Explore coleções',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${seasons.length} coleções disponíveis para explorar',
                          style: TextStyle(fontSize: 12, color: mutedColor),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              if (seasons.isEmpty)
                Expanded(
                  child: Center(
                    child: Text(
                      'Nenhuma temporada ativa no momento.',
                      style: TextStyle(color: mutedColor, fontSize: 13.5),
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    itemCount: seasons.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (itemContext, index) {
                      final season = seasons[index];
                      final subtitleText = season.subtitle.trim().isNotEmpty
                          ? season.subtitle.trim()
                          : season.description.trim();
                      final storeCount = season.participantStoreNames
                          .toSet()
                          .length;
                      return Material(
                        color: isDark
                            ? const Color(0xFF0E3437)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            Navigator.pop(ctx);
                            if (widget.onTapCampaign != null) {
                              widget.onTapCampaign!(season);
                            } else {
                              _openCampaign(context, season);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: SizedBox(
                                    width: 62,
                                    height: 62,
                                    child: _buildSheetSeasonImage(season),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              season.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w800,
                                                color: titleColor,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  season.effectiveCollectionType ==
                                                      CollectionType.promotional
                                                  ? const Color(0xFFF59E0B)
                                                  : const Color(0xFF10B981),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              season
                                                  .effectiveCollectionType
                                                  .label,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (subtitleText.isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          subtitleText,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: mutedColor,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.star_rounded,
                                            size: 13,
                                            color: accentGreen,
                                          ),
                                          const SizedBox(width: 3),
                                          Expanded(
                                            child: Text(
                                              storeCount > 0
                                                  ? 'Explorar campanha · $storeCount lojas'
                                                  : 'Explorar campanha',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: accentGreen,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: mutedColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSheetSeasonImage(Campaign campaign) {
    if (campaign.cardImageData != null && campaign.cardImageData!.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(campaign.cardImageData!),
          fit: BoxFit.cover,
        );
      } catch (_) {}
    }
    final url = resolveCampaignCardSource(campaign);
    if ((url.startsWith('assets/') || campaign.useBannerImage) &&
        url.isNotEmpty) {
      return buildCampaignSourceImage(
        url,
        fit: BoxFit.cover,
        fallbackBuilder: (_) => _FallbackHeader(campaign: campaign),
      );
    }
    return _FallbackHeader(campaign: campaign);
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
    this.compactHomeCard = false,
  });

  final Campaign campaign;
  final VoidCallback onTap;

  /// Ação do botão que abre a tela da temporada.
  final VoidCallback? onTapAction;
  final bool compactHomeCard;

  /// Prioridade: dados locais (picker) → URL de rede → gradiente fallback
  Widget _buildCardImage() {
    // 1. Imagem do device picker (base64)
    if (campaign.cardImageData != null) {
      try {
        final bytes = base64Decode(campaign.cardImageData!);
        return Image.memory(bytes, fit: BoxFit.cover);
      } catch (_) {}
    }
    // 2. Asset curado ou URL de rede
    final cardUrl = resolveCampaignCardSource(campaign);
    if ((cardUrl.startsWith('assets/') || campaign.useBannerImage) &&
        cardUrl.isNotEmpty) {
      return buildCampaignSourceImage(
        cardUrl,
        fit: BoxFit.cover,
        fallbackBuilder: (_) => _FallbackHeader(campaign: campaign),
      );
    }
    // 3. Gradiente temático
    return _FallbackHeader(campaign: campaign);
  }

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
    final palette = CampaignVisualPalette.resolve(
      campaign,
      Theme.of(context).brightness,
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: palette.isDark
                ? palette.surfaceBg
                : campaign.backgroundColor,
            borderRadius: BorderRadius.circular(20),
            border: palette.isDark
                ? Border.all(color: palette.borderColor)
                : null,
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
                final isCompact =
                    constraints.maxWidth < 220 || constraints.maxHeight < 155;
                return isFull
                    ? _buildFullCard(
                        context,
                        palette: palette,
                        isCompact: isCompact,
                      )
                    : _buildSplitCard(palette);
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Foto dividindo espaço com o texto (foto no topo, texto abaixo).
  Widget _buildSplitCard(CampaignVisualPalette palette) {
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
                        color: palette.titleColor,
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
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: palette.mutedColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Foto ocupando toda a área do card, com texto e botão sobrepostos.
  Widget _buildFullCard(
    BuildContext context, {
    required CampaignVisualPalette palette,
    required bool isCompact,
  }) {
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
        // Gradiente na cor da campanha para legibilidade e identidade visual
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  palette.bannerGradient.first.withValues(alpha: 0.90),
                  palette.bannerGradient.first.withValues(alpha: 0.44),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.58, 1.0],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CampaignShapesBackdrop(
              shape: campaign.effectiveVisualShape,
              primaryColor: palette.headlineAccent,
              secondaryColor: Colors.white,
            ),
          ),
        ),
        Positioned(
          top: isCompact ? 12 : 14,
          left: isCompact ? 12 : 14,
          right: isCompact ? 12 : 14,
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 9 : 10,
                  vertical: isCompact ? 4 : 5,
                ),
                decoration: BoxDecoration(
                  color: palette.badgeBg,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      campaign.iconData,
                      size: 11.5,
                      color: palette.badgeText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      campaign.effectiveCollectionType.label,
                      style: TextStyle(
                        color: palette.badgeText,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (!compactHomeCard && _dateLabel != null)
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: palette.isDark
                          ? palette.surfaceBg.withValues(alpha: 0.94)
                          : Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 12,
                          color: palette.titleColor,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            _dateLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.titleColor,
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
            10,
            isCompact ? 12 : 14,
            isCompact ? 12 : 14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                campaign.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isCompact ? 18 : 22,
                  height: 1.08,
                  fontWeight: FontWeight.w900,
                  color: palette.bannerTextColor,
                  letterSpacing: -0.3,
                  shadows: const [
                    Shadow(
                      color: Color(0x66000000),
                      blurRadius: 6,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
              SizedBox(height: isCompact ? 4 : 5),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isCompact ? 11.5 : 13.5,
                  height: 1.20,
                  fontWeight: FontWeight.w500,
                  color: palette.bannerTextColor.withValues(alpha: 0.90),
                ),
              ),
              if (!compactHomeCard && summary != null) ...[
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
              SizedBox(height: isCompact ? 10 : 12),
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
            horizontal: isCompact ? 10 : 12,
            vertical: isCompact ? 5 : 6,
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
    final palette = CampaignVisualPalette.resolve(
      campaign,
      Theme.of(context).brightness,
    );
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.bannerGradient,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CampaignShapesBackdrop(
            shape: campaign.effectiveVisualShape,
            primaryColor: palette.headlineAccent,
            secondaryColor: Colors.white,
          ),
          Center(
            child: Text(
              campaign.iconEmoji,
              style: const TextStyle(fontSize: 28),
            ),
          ),
        ],
      ),
    );
  }
}

/// Seção dedicada às campanhas comemorativas e temáticas ("Temporadas especiais"),
/// exibindo banners promocionais próprios sem repetir a campanha em destaque
/// no banner principal.
class SpecialCampaignsSection extends StatelessWidget {
  const SpecialCampaignsSection({
    super.key,
    this.excludeCampaignId,
    this.onTapCampaign,
    this.onTapViewAll,
  });

  final String? excludeCampaignId;
  final ValueChanged<Campaign>? onTapCampaign;
  final VoidCallback? onTapViewAll;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerTextColor = isDark
        ? const Color(0xFFF1F8F7)
        : AppColors.darkTeal;
    final badgeBg = isDark ? const Color(0xFF093329) : const Color(0xFFE6F7F0);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;

    return ValueListenableBuilder<List<Campaign>>(
      valueListenable: CampaignsStore.campaignsNotifier,
      builder: (context, allCampaigns, _) {
        final specials =
            allCampaigns
                .where(
                  (c) =>
                      c.isPubliclyVisible() &&
                      !isSeasonalCampaign(c) &&
                      c.id != excludeCampaignId,
                )
                .toList()
              ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

        if (specials.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                          decoration: BoxDecoration(
                            color: badgeBg,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            color: accentGreen,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Temporadas especiais',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: headerTextColor,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap:
                        onTapViewAll ??
                        () => _openCampaign(context, specials.first),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Ver todas',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: accentGreen,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 15,
                            color: accentGreen,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = (constraints.maxWidth * 0.80)
                    .clamp(256.0, 340.0)
                    .toDouble();
                return SizedBox(
                  height: 146,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: specials.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final campaign = specials[index];
                      return _SpecialPromoBannerCard(
                        campaign: campaign,
                        width: cardWidth,
                        onTap: () {
                          if (onTapCampaign != null) {
                            onTapCampaign!(campaign);
                          } else {
                            _openCampaign(context, campaign);
                          }
                        },
                      );
                    },
                  ),
                );
              },
            ),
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

class _SpecialPromoBannerCard extends StatelessWidget {
  const _SpecialPromoBannerCard({
    required this.campaign,
    required this.width,
    required this.onTap,
  });

  final Campaign campaign;
  final double width;
  final VoidCallback onTap;

  Widget _buildImage() {
    if (campaign.bannerImageData != null &&
        campaign.bannerImageData!.isNotEmpty) {
      try {
        return Image.memory(
          base64Decode(campaign.bannerImageData!),
          fit: BoxFit.cover,
          alignment: const Alignment(0.3, -0.1),
        );
      } catch (_) {}
    }
    final bannerUrl = resolveCampaignBannerSource(campaign);
    final url = bannerUrl.isNotEmpty ? bannerUrl : campaign.cardImageUrl;
    if ((url.startsWith('assets/') || campaign.useBannerImage) &&
        url.isNotEmpty) {
      return buildCampaignSourceImage(
        url,
        fit: BoxFit.cover,
        alignment: url.startsWith('assets/')
            ? Alignment.centerRight
            : const Alignment(0.3, -0.1),
        fallbackBuilder: (_) => _FallbackHeader(campaign: campaign),
      );
    }
    return _FallbackHeader(campaign: campaign);
  }

  @override
  Widget build(BuildContext context) {
    final palette = CampaignVisualPalette.resolve(
      campaign,
      Theme.of(context).brightness,
    );
    final tintBase = palette.bannerGradient.first;
    final pillBg = palette.isDark ? palette.surfaceBg : Colors.white;
    final pillTextColor = palette.isDark ? palette.headlineAccent : tintBase;

    return SizedBox(
      width: width,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildImage(),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        tintBase.withValues(alpha: 0.92),
                        tintBase.withValues(alpha: 0.72),
                        tintBase.withValues(alpha: 0.24),
                      ],
                      stops: const [0.0, 0.56, 1.0],
                    ),
                  ),
                ),
              ),
              CampaignShapesBackdrop(
                shape: campaign.effectiveVisualShape,
                primaryColor: palette.headlineAccent,
                secondaryColor: Colors.white,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: 0.76,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: palette.badgeBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              campaign.tag.isEmpty
                                  ? 'Campanha Especial'
                                  : campaign.tag,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.badgeText,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          CampaignStyledHeadline(
                            text: campaign.title,
                            highlightColor: palette.headlineAccent,
                            baseColor: palette.bannerTextColor,
                            baseFontSize: 18,
                            accentFontSize: 19,
                            splitTwoWordsOnNewLine: false,
                            maxLines: 1,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            campaign.description.isEmpty
                                ? campaign.subtitle
                                : campaign.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.bannerTextColor.withValues(
                                alpha: 0.90,
                              ),
                              fontSize: 10.5,
                              height: 1.25,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: pillBg,
                          borderRadius: BorderRadius.circular(999),
                          border: palette.isDark
                              ? Border.all(color: palette.borderColor)
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                campaign.actionLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: pillTextColor,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 13,
                              color: pillTextColor,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
