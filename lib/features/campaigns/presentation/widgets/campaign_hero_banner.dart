import 'dart:convert';

import 'package:flutter/material.dart';

import '../../data/datasources/prebuilt_seasonal_campaigns.dart';
import '../../domain/entities/campaign.dart';
import '../pages/campaign_page.dart';
import 'campaign_visual_style.dart';

double campaignHeroBannerHeight(
  BuildContext context, {
  double? availableWidth,
}) {
  final width = availableWidth ?? MediaQuery.sizeOf(context).width;
  if (width >= 600) {
    return (width * 0.40).clamp(270.0, 336.0).toDouble();
  }
  if (width < 360) {
    return (width * 0.56).clamp(186.0, 206.0).toDouble();
  }
  return (width * 0.54).clamp(198.0, 224.0).toDouble();
}

class CampaignHeroBanner extends StatelessWidget {
  const CampaignHeroBanner({super.key, this.campaign, this.onTapExplore});

  final Campaign? campaign;
  final VoidCallback? onTapExplore;

  @override
  Widget build(BuildContext context) {
    final campaign =
        this.campaign ?? PrebuiltSeasonalCampaigns.conscienciaNegra;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: CampaignHeroBannerCard(
            campaign: campaign,
            onTapExplore: onTapExplore,
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}

/// Card do banner de destaque da tela inicial.
///
/// Reutilizado também na prévia do editor de temporadas para garantir que a
/// imagem apareça exatamente igual à tela inicial.
class CampaignHeroBannerCard extends StatelessWidget {
  const CampaignHeroBannerCard({
    super.key,
    required this.campaign,
    this.onTapExplore,
    this.pageCount = 1,
    this.pageIndex = 0,
  });

  final Campaign campaign;
  final VoidCallback? onTapExplore;
  final int pageCount;
  final int pageIndex;

  /// Retorna o widget de imagem do banner, priorizando os dados locais
  /// (picker do dispositivo), depois a URL salva/asset curado e por fim o fallback padrão.
  Widget _buildBannerImage({
    Alignment alignment = Alignment.center,
    Color? shapeAccent,
  }) {
    const fallbackUrl =
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=600&q=80';

    // 1. Imagem escolhida no device (base64) tem prioridade máxima
    if (campaign.bannerImageData != null &&
        campaign.bannerImageData!.isNotEmpty) {
      try {
        final bytes = base64Decode(campaign.bannerImageData!);
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          alignment: alignment,
          errorBuilder: (_, _, _) => const _FallbackHeroIllustration(),
        );
      } catch (_) {
        // Fall through para a URL se o base64 for inválido
      }
    }

    // 2. Asset curado ou URL salva na campanha
    final resolvedSource = resolveCampaignBannerSource(campaign);
    if (!campaign.useBannerImage) {
      return CampaignShapesBackdrop(
        shape: campaign.effectiveVisualShape,
        primaryColor: shapeAccent ?? campaign.accentColor,
        secondaryColor: Colors.white,
      );
    }

    if (resolvedSource.startsWith('assets/') || resolvedSource.isNotEmpty) {
      return buildCampaignSourceImage(
        resolvedSource,
        fit: BoxFit.cover,
        alignment: resolvedSource.startsWith('assets/')
            ? Alignment.centerRight
            : alignment,
        fallbackBuilder: (_) => const _FallbackHeroIllustration(),
      );
    }

    // 3. Fallback padrão
    return buildCampaignSourceImage(
      fallbackUrl,
      fit: BoxFit.cover,
      alignment: alignment,
      fallbackBuilder: (_) => const _FallbackHeroIllustration(),
    );
  }

  void _openCampaign(BuildContext context) {
    if (onTapExplore != null) {
      onTapExplore!();
      return;
    }
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => CampaignPage(campaign: campaign)));
  }

  @override
  Widget build(BuildContext context) {
    final isFull = campaign.bannerImageLayout == CampaignImageLayout.full;
    final palette = CampaignVisualPalette.resolve(
      campaign,
      Theme.of(context).brightness,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final bannerHeight = campaignHeroBannerHeight(
          context,
          availableWidth: availableWidth,
        );
        final isCompact = availableWidth < 360;
        final isDesktop = availableWidth >= 600;

        return Container(
          width: double.infinity,
          height: bannerHeight,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: palette.bannerGradient,
            ),
            borderRadius: BorderRadius.circular(22),
            border: palette.isSacredTheme
                ? Border.all(
                    color: palette.goldAccent.withValues(
                      alpha: palette.isDark ? 0.48 : 0.36,
                    ),
                    width: 1.2,
                  )
                : palette.isDark
                ? Border.all(
                    color: palette.headlineAccent.withValues(alpha: 0.25),
                  )
                : null,
            boxShadow: [
              BoxShadow(
                color: (palette.isSacredTheme
                        ? const Color(0xFF1E1B4B)
                        : Colors.black)
                    .withValues(alpha: palette.isDark ? 0.40 : 0.16),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox.expand(
              child: isFull
                  ? _buildFullLayout(
                      context,
                      palette: palette,
                      isCompact: isCompact,
                      isDesktop: isDesktop,
                    )
                  : _buildSplitLayout(
                      context,
                      palette: palette,
                      bannerHeight: bannerHeight,
                      isCompact: isCompact,
                      isDesktop: isDesktop,
                    ),
            ),
          ),
        );
      },
    );
  }

  /// Foto dividindo espaço com o texto (texto à esquerda, foto à direita).
  Widget _buildSplitLayout(
    BuildContext context, {
    required CampaignVisualPalette palette,
    required double bannerHeight,
    required bool isCompact,
    required bool isDesktop,
  }) {
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CampaignShapesBackdrop(
              shape: campaign.effectiveVisualShape,
              primaryColor: palette.headlineAccent,
              secondaryColor: Colors.white,
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              flex: isDesktop ? 11 : 12,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isCompact ? 14 : isDesktop ? 26 : 16,
                  isCompact ? 12 : isDesktop ? 22 : 14,
                  8,
                  isCompact ? 12 : isDesktop ? 20 : 14,
                ),
                child: _buildBannerText(
                  context,
                  palette: palette,
                  isCompact: isCompact,
                  isDesktop: isDesktop,
                ),
              ),
            ),
            Expanded(
              flex: isDesktop ? 9 : 8,
              child: ClipRRect(
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(22),
                ),
                child: SizedBox(
                  height: bannerHeight,
                  child: _buildBannerImage(
                    alignment: const Alignment(0.2, -0.1),
                    shapeAccent: palette.headlineAccent,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (pageCount > 1)
          Positioned(
            right: isDesktop ? 22 : 16,
            bottom: isDesktop ? 18 : 14,
            child: _buildPageIndicators(),
          ),
      ],
    );
  }

  /// Foto ocupando toda a área, com degradê lateral + inferior suave e
  /// conteúdo estritamente contido à esquerda preservando rostos e acessórios.
  Widget _buildFullLayout(
    BuildContext context, {
    required CampaignVisualPalette palette,
    required bool isCompact,
    required bool isDesktop,
  }) {
    final textWidthFactor = isDesktop
        ? 0.44
        : isCompact
        ? 0.50
        : 0.47;
    final leftTone = palette.bannerGradient.first;
    final hasCustomLocalAsset = resolveCampaignBannerSource(
      campaign,
    ).startsWith('assets/');

    return Stack(
      fit: StackFit.expand,
      children: [
        // Fotografia posicionada à direita para preservar rostos, cabelos e acessórios
        Positioned.fill(
          child: _buildBannerImage(
            alignment: hasCustomLocalAsset
                ? Alignment.centerRight
                : const Alignment(0.45, -0.10),
            shapeAccent: palette.headlineAccent,
          ),
        ),

        // Degradê na cor da campanha focado na coluna esquerda sem escurecer o retrato
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: palette.isSacredTheme
                    ? [
                        palette.bannerGradient.first.withValues(alpha: 0.94),
                        palette.bannerGradient[1].withValues(alpha: 0.78),
                        palette.bannerGradient.last.withValues(alpha: 0.30),
                        Colors.transparent,
                      ]
                    : [
                        leftTone.withValues(alpha: 0.94),
                        leftTone.withValues(alpha: 0.72),
                        leftTone.withValues(alpha: 0.16),
                        Colors.transparent,
                      ],
                stops: palette.isSacredTheme
                    ? const [0.0, 0.38, 0.62, 0.84]
                    : const [0.0, 0.34, 0.52, 0.68],
              ),
            ),
          ),
        ),

        // Elementos decorativos sutis (estrelas, brilhos e arabescos) sobre a foto
        if (campaign.useBannerImage)
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: palette.isSacredTheme ? 0.92 : 0.55,
                child: CampaignShapesBackdrop(
                  shape: campaign.effectiveVisualShape,
                  primaryColor: palette.headlineAccent,
                  secondaryColor: Colors.white,
                ),
              ),
            ),
          ),

        // Degradê sutil apenas na borda inferior para dar leitura aos indicadores
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  (palette.isSacredTheme
                          ? const Color(0xFF0A1033)
                          : const Color(0xFF021413))
                      .withValues(alpha: 0.44),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.32],
              ),
            ),
          ),
        ),

        // Área organizada de conteúdo textual compacta na metade esquerda
        Padding(
          padding: EdgeInsets.fromLTRB(
            isCompact ? 13 : isDesktop ? 26 : 16,
            isCompact ? 11 : isDesktop ? 20 : 13,
            isCompact ? 13 : isDesktop ? 26 : 16,
            isCompact ? 11 : isDesktop ? 18 : 13,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isDesktop ? 360 : double.infinity,
              ),
              child: FractionallySizedBox(
                widthFactor: isDesktop ? 1.0 : textWidthFactor,
                child: _buildBannerText(
                  context,
                  palette: palette,
                  onImage: true,
                  isCompact: isCompact,
                  isDesktop: isDesktop,
                ),
              ),
            ),
          ),
        ),

        // Indicadores do carrossel preservados no canto inferior direito
        if (pageCount > 1)
          Positioned(
            right: isDesktop ? 22 : 16,
            bottom: isDesktop ? 16 : 13,
            child: _buildPageIndicators(),
          ),
      ],
    );
  }

  Widget _buildPageIndicators() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(pageCount, (index) {
        final isCurrent = index == pageIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeInOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: isCurrent ? 20 : 6.5,
          height: 6.5,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: isCurrent ? 1 : 0.56),
            borderRadius: BorderRadius.circular(8),
          ),
        );
      }),
    );
  }

  Widget _buildBannerText(
    BuildContext context, {
    required CampaignVisualPalette palette,
    bool onImage = false,
    bool? isCompact,
    bool isDesktop = false,
  }) {
    final compact = isCompact ?? MediaQuery.sizeOf(context).width < 360;
    final rawHeadline = campaign.headline.trim().isEmpty
        ? campaign.title.trim()
        : campaign.headline.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pequena etiqueta (badge) acima do título no estilo pílula translúcida
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : isDesktop ? 10 : 9,
                  vertical: compact ? 3 : isDesktop ? 4.5 : 3.8,
                ),
                decoration: BoxDecoration(
                  color: palette.badgeBg.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: palette.isSacredTheme
                        ? palette.headlineAccent.withValues(alpha: 0.62)
                        : Colors.white.withValues(alpha: 0.28),
                    width: palette.isSacredTheme ? 1.0 : 0.9,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      campaign.tag.toLowerCase().contains('temporada')
                          ? Icons.calendar_today_rounded
                          : campaign.iconData,
                      size: compact ? 9.5 : isDesktop ? 12 : 10.5,
                      color: palette.badgeText,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        campaign.tag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.badgeText,
                          fontSize: compact ? 8.8 : isDesktop ? 11.0 : 9.8,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: compact ? 5 : isDesktop ? 8 : 6),

              // Título compacto com palavra-chave destacada sem invadir rosto/acessório
              _buildHeadline(
                rawHeadline,
                palette: palette,
                compact: compact,
                isDesktop: isDesktop,
                onImage: onImage,
              ),

              if (campaign.description.trim().isNotEmpty) ...[
                SizedBox(height: compact ? 3 : isDesktop ? 6 : 4),

                // Descrição compacta e legível sem cobrir a foto à direita
                Flexible(
                  child: Text(
                    campaign.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(
                        alpha: onImage ? 0.92 : 0.90,
                      ),
                      fontSize: compact
                          ? 9.5
                          : isDesktop
                          ? 12.2
                          : 10.6,
                      height: 1.22,
                      fontWeight: FontWeight.w600,
                      shadows: onImage
                          ? const [
                              Shadow(
                                color: Color(0x70000000),
                                blurRadius: 6,
                                offset: Offset(0, 1),
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        SizedBox(height: compact ? 5 : 7),

        // Botão compacto arredondado
        _buildActionButton(
          context,
          palette: palette,
          onImage: onImage,
          isCompact: compact,
          isDesktop: isDesktop,
        ),
      ],
    );
  }

  Widget _buildHeadline(
    String headline, {
    required CampaignVisualPalette palette,
    required bool compact,
    required bool isDesktop,
    required bool onImage,
  }) {
    final baseFontSize = compact
        ? 15.0
        : isDesktop
        ? 23.0
        : 17.0;
    final accentFontSize = compact
        ? 18.0
        : isDesktop
        ? 28.0
        : 21.5;
    final shadows = onImage
        ? const [
            Shadow(
              color: Color(0x70000000),
              blurRadius: 10,
              offset: Offset(0, 2),
            ),
          ]
        : null;

    return CampaignStyledHeadline(
      text: headline,
      highlightColor: palette.headlineAccent,
      baseFontSize: baseFontSize,
      accentFontSize: accentFontSize,
      shadows: shadows,
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required CampaignVisualPalette palette,
    bool onImage = false,
    bool isCompact = false,
    bool isDesktop = false,
  }) {
    final btnTextColor = palette.bannerGradient.first;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openCampaign(context),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact
                ? 10
                : isDesktop
                ? 16
                : 12,
            vertical: isCompact
                ? 5
                : isDesktop
                ? 8.5
                : 6.5,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(
                color: Color(0x24000000),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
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
                    color: btnTextColor,
                    fontSize: isCompact
                        ? 9.8
                        : isDesktop
                        ? 12.5
                        : 10.8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: isDesktop ? 15 : 13.5,
                color: btnTextColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FallbackHeroIllustration extends StatelessWidget {
  const _FallbackHeroIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 0.8,
          colors: [Color(0xFF106861), Color(0xFF074843)],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.face_retouching_natural_rounded,
          size: 64,
          color: Colors.white.withValues(alpha: 0.85),
        ),
      ),
    );
  }
}
