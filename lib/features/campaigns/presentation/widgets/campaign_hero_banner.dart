import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/prebuilt_seasonal_campaigns.dart';
import '../../domain/entities/campaign.dart';
import '../pages/campaign_page.dart';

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

  static const _emeraldHighlight = Color(0xFF00E699);

  /// Retorna o widget de imagem do banner, priorizando os dados locais
  /// (picker do dispositivo), depois a URL salva e por fim o fallback padrão.
  Widget _buildBannerImage({Alignment alignment = Alignment.center}) {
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

    // 2. URL salva na campanha
    if (campaign.useBannerImage && campaign.bannerImageUrl.isNotEmpty) {
      return Image.network(
        campaign.bannerImageUrl,
        fit: BoxFit.cover,
        alignment: alignment,
        errorBuilder: (_, _, _) => const _FallbackHeroIllustration(),
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const _FallbackHeroIllustration();
        },
      );
    }

    // 3. Fallback padrão
    return Image.network(
      fallbackUrl,
      fit: BoxFit.cover,
      alignment: alignment,
      errorBuilder: (_, _, _) => const _FallbackHeroIllustration(),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const _FallbackHeroIllustration();
      },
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
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF043934), Color(0xFF074843), Color(0xFF0B5851)],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0x22073B3A),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox.expand(
              child: isFull
                  ? _buildFullLayout(
                      context,
                      isCompact: isCompact,
                      isDesktop: isDesktop,
                    )
                  : _buildSplitLayout(
                      context,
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
    required double bannerHeight,
    required bool isCompact,
    required bool isDesktop,
  }) {
    return Stack(
      children: [
        Positioned(
          top: -30,
          right: -30,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.04),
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
  /// conteúdo alinhado à esquerda preservando rostos e elementos principais.
  Widget _buildFullLayout(
    BuildContext context, {
    required bool isCompact,
    required bool isDesktop,
  }) {
    final textWidthFactor = isDesktop
        ? 0.48
        : isCompact
        ? 0.65
        : 0.62;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Fotografia original alinhada levemente à direita para preservar rostos
        Positioned.fill(
          child: _buildBannerImage(alignment: const Alignment(0.32, -0.14)),
        ),

        // Degradê escuro concentrado no texto para valorizar a fotografia à direita
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  const Color(0xFF04302C).withValues(alpha: 0.88),
                  const Color(0xFF04302C).withValues(alpha: 0.66),
                  const Color(0xFF04302C).withValues(alpha: 0.22),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.34, 0.58, 0.78],
              ),
            ),
          ),
        ),

        // Degradê escuro suave na base para ancorar botão e indicadores
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  const Color(0xFF021413).withValues(alpha: 0.64),
                  const Color(0xFF021413).withValues(alpha: 0.22),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.38, 0.74],
              ),
            ),
          ),
        ),

        // Área organizada de conteúdo textual alinhada à esquerda
        Padding(
          padding: EdgeInsets.fromLTRB(
            isCompact ? 14 : isDesktop ? 28 : 18,
            isCompact ? 11 : isDesktop ? 22 : 13,
            isCompact ? 14 : isDesktop ? 28 : 18,
            isCompact ? 11 : isDesktop ? 20 : 13,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isDesktop ? 420 : double.infinity,
              ),
              child: FractionallySizedBox(
                widthFactor: isDesktop ? 1.0 : textWidthFactor,
                child: _buildBannerText(
                  context,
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
            bottom: isDesktop ? 18 : 14,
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
              // Pequena etiqueta (badge) acima do título
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : isDesktop ? 11 : 9,
                  vertical: compact ? 3 : isDesktop ? 5 : 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: compact ? 9.5 : isDesktop ? 12 : 10.5,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        campaign.tag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 9 : isDesktop ? 11.5 : 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: compact ? 4 : isDesktop ? 9 : 5),

              // Título de alto destaque com hierarquia tipográfica profissional
              _buildHeadline(
                rawHeadline,
                compact: compact,
                isDesktop: isDesktop,
                onImage: onImage,
              ),

              SizedBox(height: compact ? 3 : isDesktop ? 7 : 4),

              // Descrição legível sem cortes prematuros
              Flexible(
                child: Text(
                  campaign.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: onImage ? 0.94 : 0.90),
                    fontSize: compact
                        ? 10.2
                        : isDesktop
                        ? 13.5
                        : 11.3,
                    height: 1.24,
                    fontWeight: FontWeight.w500,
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
          ),
        ),

        SizedBox(height: compact ? 6 : 8),

        // Botão compacto arredondado
        _buildActionButton(
          context,
          onImage: onImage,
          isCompact: compact,
          isDesktop: isDesktop,
        ),
      ],
    );
  }

  Widget _buildHeadline(
    String headline, {
    required bool compact,
    required bool isDesktop,
    required bool onImage,
  }) {
    final baseFontSize = compact
        ? 18.0
        : isDesktop
        ? 28.0
        : 21.0;
    final accentFontSize = compact
        ? 20.0
        : isDesktop
        ? 32.0
        : 24.0;
    final shadows = onImage
        ? const [
            Shadow(
              color: Color(0x70000000),
              blurRadius: 10,
              offset: Offset(0, 2),
            ),
          ]
        : null;

    final words = headline
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    // Para títulos curtos de 2 palavras (ex.: "Consciência Negra"), cria
    // composição editorial em 2 linhas com destaque em verde esmeralda.
    if (words.length == 2) {
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${words[0]}\n',
              style: TextStyle(
                color: Colors.white,
                fontSize: baseFontSize,
                fontWeight: FontWeight.w900,
                height: 1.04,
                letterSpacing: -0.6,
                shadows: shadows,
              ),
            ),
            TextSpan(
              text: words[1],
              style: TextStyle(
                color: _emeraldHighlight,
                fontSize: accentFontSize,
                fontWeight: FontWeight.w900,
                height: 1.02,
                letterSpacing: -0.8,
                shadows: shadows,
              ),
            ),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    }

    // Para títulos com 3+ palavras, destaca a última palavra em verde esmeralda.
    if (words.length >= 3) {
      final lead = words.sublist(0, words.length - 1).join(' ');
      final emphasis = words.last;
      return Text.rich(
        TextSpan(
          style: TextStyle(
            color: Colors.white,
            fontSize: baseFontSize,
            fontWeight: FontWeight.w900,
            height: 1.08,
            letterSpacing: -0.6,
            shadows: shadows,
          ),
          children: [
            TextSpan(text: '$lead '),
            TextSpan(
              text: emphasis,
              style: const TextStyle(color: _emeraldHighlight),
            ),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    }

    return Text(
      headline,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: Colors.white,
        fontSize: accentFontSize,
        fontWeight: FontWeight.w900,
        height: 1.06,
        letterSpacing: -0.7,
        shadows: shadows,
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    bool onImage = false,
    bool isCompact = false,
    bool isDesktop = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openCampaign(context),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact
                ? 11
                : isDesktop
                ? 18
                : 14,
            vertical: isCompact
                ? 5.5
                : isDesktop
                ? 10
                : 7.5,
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
                    color: AppColors.darkTeal,
                    fontSize: isCompact
                        ? 10.5
                        : isDesktop
                        ? 13.5
                        : 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: isDesktop ? 16 : 14,
                color: AppColors.darkTeal,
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
