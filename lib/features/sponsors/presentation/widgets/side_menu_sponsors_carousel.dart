import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../domain/entities/sponsor.dart';

/// Carrossel horizontal discreto (automático + manual) para patrocinadores
/// na base do menu lateral branco/verde do eTem — sempre exibindo 1 banner por vez.
class SideMenuSponsorsCarousel extends StatefulWidget {
  const SideMenuSponsorsCarousel({
    required this.sponsors,
    required this.onTapSponsor,
    this.onOpenSponsorsProfile,
    this.isAdmin = false,
    this.onManageSponsors,
    super.key,
  });

  final List<Sponsor> sponsors;
  final ValueChanged<Sponsor> onTapSponsor;
  final ValueChanged<Sponsor?>? onOpenSponsorsProfile;
  final bool isAdmin;
  final VoidCallback? onManageSponsors;

  @override
  State<SideMenuSponsorsCarousel> createState() =>
      _SideMenuSponsorsCarouselState();
}

class _SideMenuSponsorsCarouselState extends State<SideMenuSponsorsCarousel> {
  final PageController _pageController = PageController(viewportFraction: 1.0);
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final emptyBg = isDark ? const Color(0xFF0C3033) : const Color(0xFFF4F8F6);
    final emptyBorder = isDark
        ? const Color(0xFF194B4E)
        : const Color(0xFFD8EFE4);
    final titleColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal;
    final mutedColor = isDark
        ? const Color(0xFF9BB8B8)
        : const Color(0xFF64748B);
    final accentGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;

    if (widget.sponsors.isEmpty) {
      if (!widget.isAdmin) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: emptyBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: emptyBorder),
          ),
          child: Row(
            children: [
              Icon(
                Icons.campaign_outlined,
                color: accentGreen,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Nenhum patrocinador ativo no menu.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                  ),
                ),
              ),
              TextButton(
                onPressed: widget.onManageSponsors,
                child: Text(
                  'Configurar',
                  style: TextStyle(color: accentGreen),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final safeIndex = _currentIndex.clamp(0, widget.sponsors.length - 1);
    final currentSponsor = widget.sponsors[safeIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 14, 8),
          child: Row(
            children: [
              Icon(
                Icons.workspace_premium_outlined,
                size: 15,
                color: accentGreen,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'PATROCINADORES',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: mutedColor,
                  ),
                ),
              ),
              if (widget.isAdmin && widget.onManageSponsors != null)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    onTap: widget.onManageSponsors,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.tune_rounded,
                        size: 16,
                        color: mutedColor,
                      ),
                    ),
                  ),
                ),
              if (widget.onOpenSponsorsProfile != null)
                InkWell(
                  onTap: () => widget.onOpenSponsorsProfile!(currentSponsor),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Conhecer mais',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: accentGreen,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: accentGreen,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 132,
          child: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                itemCount: widget.sponsors.length,
                onPageChanged: (index) {
                  if (mounted) setState(() => _currentIndex = index);
                },
                itemBuilder: (context, index) {
                  final sponsor = widget.sponsors[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: SponsorBannerCard(
                      sponsor: sponsor,
                      hasPagerDots: widget.sponsors.length > 1,
                      onTap: () => widget.onTapSponsor(sponsor),
                    ),
                  );
                },
              ),
              if (widget.sponsors.length > 1)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 8,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(widget.sponsors.length, (i) {
                      final selected = i == safeIndex;
                      return GestureDetector(
                        onTap: () {
                          if (!_pageController.hasClients) return;
                          _pageController.animateToPage(
                            i,
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                          );
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: selected ? 14 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: selected
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.42),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Card visual de patrocinador reutilizado no carrossel lateral e na prévia do editor.
class SponsorBannerCard extends StatelessWidget {
  const SponsorBannerCard({
    required this.sponsor,
    this.onTap,
    this.hasPagerDots = false,
    super.key,
  });

  final Sponsor sponsor;
  final VoidCallback? onTap;
  final bool hasPagerDots;

  @override
  Widget build(BuildContext context) {
    final hasBanner = sponsor.bannerUrl.trim().isNotEmpty;
    final displayTitle = sponsor.displayName;
    final subtitle = sponsor.bannerSubtitle;
    const badgeText = 'PATROCINADOR';
    final actionText = sponsor.effectiveActionLabel;

    return Material(
      color: const Color(0xFF073B3A),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: hasBanner
                  ? Colors.white.withValues(alpha: 0.14)
                  : const Color(0xFF147D61),
            ),
            gradient: hasBanner
                ? null
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF063734), Color(0xFF0D6E52)],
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
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Color(0xEB042C29),
                        Color(0xBA063B37),
                        Color(0x66063B37),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                // Decoração orgânica discreta no fundo verde institucional
                Positioned(
                  right: -24,
                  top: -26,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withValues(alpha: 0.24),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  right: 18,
                  bottom: -36,
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: const Color(0xFF34D399).withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
              Padding(
                padding: EdgeInsets.fromLTRB(
                  14,
                  10,
                  14,
                  hasPagerDots ? 20 : 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Bloco principal: Logo + Nome forte & contrastado + etiqueta discreta
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        AdaptiveLogoBox(
                          imageUrl: sponsor.logoUrl,
                          size: 48,
                          borderRadius: 13,
                          fallbackIcon: Icons.storefront_rounded,
                          fallbackIconColor: AppColors.primaryGreen,
                          fallbackBackgroundColor: Colors.white,
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x24000000),
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      displayTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                        letterSpacing: -0.3,
                                        shadows: [
                                          Shadow(
                                            color: Color(0x55000000),
                                            blurRadius: 6,
                                            offset: Offset(0, 1),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.20,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      badgeText,
                                      style: TextStyle(
                                        fontSize: 7.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.4,
                                        color: Colors.white.withValues(
                                          alpha: 0.85,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white.withValues(alpha: 0.90),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // Botão de ação claro ("Conhecer >" / "Conhecer loja >")
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x26000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            actionText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.darkTeal,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 15,
                            color: AppColors.primaryGreen,
                          ),
                        ],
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
