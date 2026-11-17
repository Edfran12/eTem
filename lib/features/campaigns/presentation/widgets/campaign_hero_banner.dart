import 'dart:convert';

import 'package:flutter/material.dart';

import '../../data/datasources/prebuilt_seasonal_campaigns.dart';
import '../../domain/entities/campaign.dart';
import '../pages/campaign_page.dart';

double campaignHeroBannerHeight(
  BuildContext context, {
  double? availableWidth,
}) {
  final width = availableWidth ?? MediaQuery.sizeOf(context).width;
  return (width / 2.05).clamp(142.0, 180.0).toDouble();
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
  /// (picker do dispositivo), depois a URL salva e por fim o fallback padrão.
  Widget _buildBannerImage() {
    final fallbackUrl =
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=600&q=80';

    // 1. Imagem escolhida no device (base64) tem prioridade máxima
    if (campaign.bannerImageData != null &&
        campaign.bannerImageData!.isNotEmpty) {
      try {
        final bytes = base64Decode(campaign.bannerImageData!);
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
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

        return Container(
          width: double.infinity,
          height: bannerHeight,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF043934), Color(0xFF074843), Color(0xFF0B5851)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x18073B3A),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox.expand(
              child: isFull
                  ? _buildFullLayout(context, isCompact: isCompact)
                  : _buildSplitLayout(
                      context,
                      bannerHeight: bannerHeight,
                      isCompact: isCompact,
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
              flex: 12,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isCompact ? 10 : 14,
                  isCompact ? 8 : 12,
                  4,
                  isCompact ? 8 : 12,
                ),
                child: _buildBannerText(context, isCompact: isCompact),
              ),
            ),
            Expanded(
              flex: 8,
              child: ClipRRect(
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(20),
                ),
                child: SizedBox(
                  height: bannerHeight,
                  child: _buildBannerImage(),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Foto ocupando toda a área, com texto e botão sobrepostos.
  Widget _buildFullLayout(BuildContext context, {required bool isCompact}) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: _buildBannerImage()),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.78),
                  Colors.black.withValues(alpha: 0.35),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            isCompact ? 12 : 14,
            isCompact ? 8 : 10,
            isCompact ? 12 : 14,
            isCompact ? 8 : 10,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: isCompact ? 0.72 : 0.78,
                  child: _buildBannerText(
                    context,
                    onImage: true,
                    isCompact: isCompact,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (pageCount > 1)
          Positioned(
            right: 16,
            bottom: 14,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(pageCount, (index) {
                final isCurrent = index == pageIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: isCurrent ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: isCurrent ? 1 : 0.62),
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildBannerText(
    BuildContext context, {
    bool onImage = false,
    bool? isCompact,
  }) {
    final compact = isCompact ?? MediaQuery.sizeOf(context).width < 360;
    final secondaryColor = onImage
        ? Colors.white.withValues(alpha: 0.94)
        : Colors.white.withValues(alpha: 0.88);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Tag Pílula Verde
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 6 : 8,
            vertical: compact ? 2 : 3,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF22C55E),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            campaign.tag,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 8.5 : 9.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),

        SizedBox(height: compact ? 3 : 4),

        // Título / chamada
        Text(
          campaign.headline.isEmpty ? campaign.title : campaign.headline,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white,
            fontSize: compact
                ? 16
                : onImage
                ? 24
                : 18,
            fontWeight: FontWeight.w900,
            height: 1.1,
            letterSpacing: -0.5,
          ),
        ),

        SizedBox(height: compact ? 3 : 4),

        // Subtítulo / descrição
        Text(
          campaign.description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: secondaryColor,
            fontSize: compact
                ? 9.5
                : onImage
                ? 13
                : 10,
            height: 1.2,
            fontWeight: FontWeight.w500,
          ),
        ),

        SizedBox(height: compact ? 4 : 6),

        // Botão que abre a tela da temporada
        _buildActionButton(context, onImage: onImage, isCompact: compact),
      ],
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    bool onImage = false,
    bool isCompact = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openCampaign(context),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact
                ? 8
                : onImage
                ? 13
                : 10,
            vertical: isCompact
                ? 4
                : onImage
                ? 8
                : 5,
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
                  campaign.actionLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFF073B3A),
                    fontSize: isCompact
                        ? 9.5
                        : onImage
                        ? 12
                        : 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 3),
              const Icon(
                Icons.chevron_right_rounded,
                size: 13,
                color: Color(0xFF073B3A),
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
