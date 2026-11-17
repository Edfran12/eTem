import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/prebuilt_seasonal_campaigns.dart';
import '../../domain/entities/campaign.dart';
import '../pages/campaign_page.dart';

class SeasonalCampaignsSection extends StatelessWidget {
  const SeasonalCampaignsSection({
    super.key,
    this.onTapCampaign,
    this.onTapViewAll,
  });

  final ValueChanged<Campaign>? onTapCampaign;
  final VoidCallback? onTapViewAll;

  @override
  Widget build(BuildContext context) {
    final seasons = PrebuiltSeasonalCampaigns.seasonalList;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Cabeçalho da Seção com Ícone de Estrela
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
              const SizedBox(width: 8),
              InkWell(
                onTap: onTapViewAll ?? () => _openCampaign(context, seasons.first),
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

        // 3 Cards de Temporada Lado a Lado
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: seasons.map((season) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: season.id != seasons.last.id ? 8 : 0,
                  ),
                  child: _SeasonCard(
                    campaign: season,
                    onTap: () {
                      if (onTapCampaign != null) {
                        onTapCampaign!(season);
                      } else {
                        _openCampaign(context, season);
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
            children: [
              // Imagem Superior com Cantos Arredondados
              SizedBox(
                height: 78,
                width: double.infinity,
                child: Image.network(
                  campaign.cardImageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => _FallbackHeader(campaign: campaign),
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return _FallbackHeader(campaign: campaign);
                  },
                ),
              ),

              // Conteúdo Inferior: Ícone + Título e Subtítulo
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          campaign.iconData,
                          size: 15,
                          color: campaign.accentColor,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            campaign.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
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
      child: Icon(
        campaign.iconData,
        size: 32,
        color: Colors.white.withValues(alpha: 0.9),
      ),
    );
  }
}
