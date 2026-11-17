import 'dart:convert';

import 'package:flutter/material.dart';

import '../../data/datasources/prebuilt_seasonal_campaigns.dart';
import '../../domain/entities/campaign.dart';
import '../pages/campaign_page.dart';

class CampaignHeroBanner extends StatelessWidget {
  const CampaignHeroBanner({
    super.key,
    this.campaign,
    this.onTapExplore,
  });

  final Campaign? campaign;
  final VoidCallback? onTapExplore;

  /// Retorna o widget de imagem para o banner, priorizando dados locais
  /// (picker do dispositivo), depois a URL salva e por fim o fallback padrão.
  Widget _buildBannerImage(Campaign campaign) {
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

    // 3. Fallback padrão (imagem da campanha pré-definida)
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

  @override
  Widget build(BuildContext context) {
    final campaign = this.campaign ?? PrebuiltSeasonalCampaigns.conscienciaNegra;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 180, maxHeight: 195),
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF043934),
                  Color(0xFF074843),
                  Color(0xFF0B5851),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x18073B3A),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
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
                    // Conteúdo Textual (Lado Esquerdo)
                    Expanded(
                      flex: 12,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // Tag Pílula Verde
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF22C55E),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                campaign.tag,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),

                            const SizedBox(height: 4),

                            // Headline
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Valorize o',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    height: 1.1,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                RichText(
                                  text: const TextSpan(
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      height: 1.1,
                                      letterSpacing: -0.5,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: 'que é ',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                      TextSpan(
                                        text: 'nosso!',
                                        style: TextStyle(color: Color(0xFF86EFAC)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 4),

                            // Subtítulo
                            Text(
                              'Compre de empreendedores locais e celebre a nossa cultura.',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 10,
                                height: 1.2,
                                fontWeight: FontWeight.w500,
                              ),
                            ),

                            const SizedBox(height: 6),

                            // Botão Pílula Branca
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () {
                                  if (onTapExplore != null) {
                                    onTapExplore!();
                                  } else {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => CampaignPage(campaign: campaign),
                                      ),
                                    );
                                  }
                                },
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                                          style: const TextStyle(
                                            color: Color(0xFF073B3A),
                                            fontSize: 10,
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
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Imagem configurável da campanha (Lado Direito)
                    Expanded(
                      flex: 8,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.horizontal(right: Radius.circular(24)),
                        child: SizedBox(
                          height: 195,
                          child: _buildBannerImage(campaign),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 10),
      ],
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
          colors: [
            Color(0xFF106861),
            Color(0xFF074843),
          ],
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
