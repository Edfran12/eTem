import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/sponsor.dart';

/// Carrossel horizontal discreto (automático + manual) para patrocinadores
/// na base do menu lateral branco/verde do eTem.
class SideMenuSponsorsCarousel extends StatefulWidget {
  const SideMenuSponsorsCarousel({
    required this.sponsors,
    required this.onTapSponsor,
    this.isAdmin = false,
    this.onManageSponsors,
    super.key,
  });

  final List<Sponsor> sponsors;
  final ValueChanged<Sponsor> onTapSponsor;
  final bool isAdmin;
  final VoidCallback? onManageSponsors;

  @override
  State<SideMenuSponsorsCarousel> createState() =>
      _SideMenuSponsorsCarouselState();
}

class _SideMenuSponsorsCarouselState extends State<SideMenuSponsorsCarousel> {
  final PageController _pageController = PageController(viewportFraction: 0.92);
  Timer? _autoPlayTimer;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _scheduleAutoAdvance();
  }

  @override
  void didUpdateWidget(covariant SideMenuSponsorsCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sponsors.length != widget.sponsors.length) {
      if (_currentIndex >= widget.sponsors.length) {
        _currentIndex = 0;
      }
      _scheduleAutoAdvance();
    }
  }

  void _scheduleAutoAdvance() {
    _autoPlayTimer?.cancel();
    if (widget.sponsors.length < 2) return;
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final next = (_currentIndex + 1) % widget.sponsors.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sponsors.isEmpty) {
      if (!widget.isAdmin) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F8F6),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFD8EFE4)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.campaign_outlined,
                color: AppColors.primaryGreen,
                size: 20,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Nenhum patrocinador ativo no menu.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkTeal,
                  ),
                ),
              ),
              TextButton(
                onPressed: widget.onManageSponsors,
                child: const Text('Configurar'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: Row(
            children: [
              const Icon(
                Icons.workspace_premium_outlined,
                size: 15,
                color: AppColors.primaryGreen,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'PATROCINADORES',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
              if (widget.isAdmin && widget.onManageSponsors != null)
                InkWell(
                  onTap: widget.onManageSponsors,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(
                      'Gerenciar',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 112,
          child: PageView.builder(
            controller: _pageController,
            padEnds: widget.sponsors.length == 1,
            itemCount: widget.sponsors.length,
            onPageChanged: (index) {
              if (mounted) setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              final sponsor = widget.sponsors[index];
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: SponsorBannerCard(
                  sponsor: sponsor,
                  onTap: () => widget.onTapSponsor(sponsor),
                ),
              );
            },
          ),
        ),
        if (widget.sponsors.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.sponsors.length, (i) {
              final selected = i == _currentIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: selected ? 18 : 6,
                height: 5,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primaryGreen
                      : const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

/// Card visual de patrocinador reutilizado no carrossel lateral e na prévia do editor.
class SponsorBannerCard extends StatelessWidget {
  const SponsorBannerCard({required this.sponsor, this.onTap, super.key});

  final Sponsor sponsor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasBanner = sponsor.bannerUrl.trim().isNotEmpty;
    final hasLogo = sponsor.logoUrl.trim().isNotEmpty;
    final subtitle = sponsor.offerText.trim().isNotEmpty
        ? sponsor.offerText.trim()
        : sponsor.targetType.label;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFD6EFE4)),
            gradient: hasBanner
                ? null
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFF6FCF9), Color(0xFFEAF7F1)],
                  ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasBanner) ...[
                Image.network(
                  sponsor.bannerUrl.trim(),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        AppColors.darkTeal.withValues(alpha: 0.90),
                        AppColors.darkTeal.withValues(alpha: 0.56),
                      ],
                    ),
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      padding: const EdgeInsets.all(6),
                      alignment: Alignment.center,
                      child: hasLogo
                          ? Image.network(
                              sponsor.logoUrl.trim(),
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.storefront_rounded,
                                color: AppColors.primaryGreen,
                              ),
                            )
                          : const Icon(
                              Icons.storefront_rounded,
                              color: AppColors.primaryGreen,
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGreen.withValues(
                                alpha: hasBanner ? 0.9 : 0.14,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              sponsor.badge.trim().isEmpty
                                  ? 'PATROCINADO'
                                  : sponsor.badge.trim().toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                color: hasBanner
                                    ? Colors.white
                                    : AppColors.primaryGreen,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            sponsor.title.trim().isNotEmpty
                                ? sponsor.title.trim()
                                : sponsor.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: hasBanner
                                  ? Colors.white
                                  : AppColors.darkTeal,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: hasBanner
                                  ? Colors.white.withValues(alpha: 0.88)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 13,
                        color: Colors.white,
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
