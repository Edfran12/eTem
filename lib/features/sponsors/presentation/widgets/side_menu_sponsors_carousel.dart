import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/adaptive_logo_box.dart';
import '../../domain/entities/sponsor.dart';

/// Carrossel compacto (automático + manual) para patrocinadores na base do
/// menu lateral do eTem.
///
/// Exibe sempre 1 banner compacto por página (125–140 px em celulares) com
/// imagem em cobertura proporcional, setas discretas e indicadores de página,
/// valorizando os patrocinadores sem competir com as opções de navegação.
class SideMenuSponsorsCarousel extends StatefulWidget {
  const SideMenuSponsorsCarousel({
    required this.sponsors,
    required this.onTapSponsor,
    this.onOpenSponsorsProfile,
    this.isAdmin = false,
    this.onManageSponsors,
    this.expandToFill = false,
    super.key,
  });

  final List<Sponsor> sponsors;
  final ValueChanged<Sponsor> onTapSponsor;
  final ValueChanged<Sponsor?>? onOpenSponsorsProfile;
  final bool isAdmin;
  final VoidCallback? onManageSponsors;

  /// Mantido por compatibilidade com chamadas existentes; o carrossel preserva
  /// sempre altura compacta entre 125 e 140 px.
  final bool expandToFill;

  @override
  State<SideMenuSponsorsCarousel> createState() =>
      _SideMenuSponsorsCarouselState();
}

class _SideMenuSponsorsCarouselState extends State<SideMenuSponsorsCarousel> {
  final PageController _pageController = PageController(viewportFraction: 1.0);
  Timer? _autoPlayTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _scheduleAutoAdvance();
  }

  @override
  void didUpdateWidget(covariant SideMenuSponsorsCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sponsors.length != widget.sponsors.length) {
      _currentPage = 0;
      _scheduleAutoAdvance();
    }
  }

  void _scheduleAutoAdvance() {
    _autoPlayTimer?.cancel();
    if (widget.sponsors.length < 2) return;
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final count = widget.sponsors.length;
      if (count < 2) return;
      final next = (_currentPage + 1) % count;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _goToPage(int target, int pageCount) {
    if (pageCount < 2 || !_pageController.hasClients) return;
    final wrapped = ((target % pageCount) + pageCount) % pageCount;
    _pageController.animateToPage(
      wrapped,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
    _scheduleAutoAdvance();
  }

  double _compactCardHeight(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth < 360) return 126.0;
    if (screenWidth >= 600) return 138.0;
    return 132.0;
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
              Icon(Icons.campaign_outlined, color: accentGreen, size: 20),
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

    final pageCount = widget.sponsors.length;
    final safePage = _currentPage.clamp(0, pageCount - 1);
    final firstVisibleSponsor = widget.sponsors[safePage];
    final cardHeight = _compactCardHeight(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 14, 7),
          child: Row(
            children: [
              Icon(
                Icons.workspace_premium_outlined,
                size: 14.5,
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
                        size: 15.5,
                        color: mutedColor,
                      ),
                    ),
                  ),
                ),
              if (widget.onOpenSponsorsProfile != null)
                InkWell(
                  onTap: () =>
                      widget.onOpenSponsorsProfile!(firstVisibleSponsor),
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
                          size: 15.5,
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
          height: cardHeight,
          child: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                itemCount: pageCount,
                onPageChanged: (index) {
                  if (mounted) setState(() => _currentPage = index);
                },
                itemBuilder: (context, index) {
                  final sponsor = widget.sponsors[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: SponsorBannerCard(
                      sponsor: sponsor,
                      onTap: () => widget.onTapSponsor(sponsor),
                    ),
                  );
                },
              ),
              if (pageCount > 1) ...[
                Positioned(
                  left: 6,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _CarouselArrowButton(
                      tooltip: 'Patrocinador anterior',
                      icon: Icons.chevron_left_rounded,
                      onTap: () => _goToPage(safePage - 1, pageCount),
                    ),
                  ),
                ),
                Positioned(
                  right: 6,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _CarouselArrowButton(
                      tooltip: 'Próximo patrocinador',
                      icon: Icons.chevron_right_rounded,
                      onTap: () => _goToPage(safePage + 1, pageCount),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (pageCount > 1) ...[
          const SizedBox(height: 7),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(pageCount, (i) {
              final selected = i == safePage;
              return GestureDetector(
                onTap: () => _goToPage(i, pageCount),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: selected ? 14 : 5.5,
                  height: 5.5,
                  decoration: BoxDecoration(
                    color: selected
                        ? accentGreen
                        : mutedColor.withValues(alpha: 0.34),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _CarouselArrowButton extends StatelessWidget {
  const _CarouselArrowButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.44),
        shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 24,
            height: 24,
            child: Icon(icon, size: 16, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// Card visual compacto de patrocinador reutilizado no carrossel lateral e na
/// prévia do editor.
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
    final subtitle = sponsor.bannerSubtitle.trim();
    const badgeText = 'PATROCINADOR';
    final actionText = sponsor.effectiveActionLabel;

    return Material(
      color: const Color(0xFF073B3A),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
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
                  alignment: Alignment.center,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Color(0xEB042C29),
                        Color(0xB8063B37),
                        Color(0x5E063B37),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                Positioned(
                  right: -24,
                  top: -28,
                  child: Container(
                    width: 108,
                    height: 108,
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withValues(alpha: 0.22),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: -36,
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      color: const Color(0xFF34D399).withValues(alpha: 0.14),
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
                  hasPagerDots ? 18 : 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        AdaptiveLogoBox(
                          imageUrl: sponsor.logoUrl,
                          size: 42,
                          borderRadius: 11,
                          fallbackIcon: Icons.storefront_rounded,
                          fallbackIconColor: AppColors.primaryGreen,
                          fallbackBackgroundColor: Colors.white,
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x24000000),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        const SizedBox(width: 10),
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
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                        letterSpacing: -0.25,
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
                                      horizontal: 5.5,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.22,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      badgeText,
                                      style: TextStyle(
                                        fontSize: 7.2,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.35,
                                        color: Colors.white.withValues(
                                          alpha: 0.88,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (subtitle.isNotEmpty) ...[
                                const SizedBox(height: 2.5),
                                Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.2,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white.withValues(alpha: 0.90),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 4.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x24000000),
                            blurRadius: 6,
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
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.darkTeal,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 14,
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
