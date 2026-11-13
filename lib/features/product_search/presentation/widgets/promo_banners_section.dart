import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../authentication/data/auth_gateway.dart';
import '../../data/datasources/promo_banner_settings_store.dart';
import '../../../home/presentation/pages/home_page.dart';
import 'promo_banner_data.dart';

class PromoBannersSection extends StatefulWidget {
  const PromoBannersSection({
    super.key,
    this.loadPublishedFromCloud = false,
    this.authGateway,
    this.user,
    this.userRole = 'customer',
  });

  final bool loadPublishedFromCloud;
  final AuthGateway? authGateway;
  final AuthenticatedUser? user;
  final String userRole;

  @override
  State<PromoBannersSection> createState() => _PromoBannersSectionState();
}

class _PromoBannersSectionState extends State<PromoBannersSection> {
  static const _bannerHeight = 144.0;

  late final PageController _pageController;
  Timer? _autoPlayTimer;
  Timer? _scheduleBoundaryTimer;
  int _currentPage = 0;
  Object? _settingsLoadError;
  bool _isLoadingSettings = true;

  @override
  void initState() {
    super.initState();
    // viewportFraction controlado para criar o efeito Peek Carousel com prévia do próximo card
    _pageController = PageController(viewportFraction: 0.92);
    PromoBannerSettingsStore.settings.addListener(_onSettingsChanged);
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      if (widget.loadPublishedFromCloud) {
        await PromoBannerSettingsStore.loadAllPublished();
      } else {
        await PromoBannerSettingsStore.load();
      }
      if (!mounted) return;
      setState(() {
        _isLoadingSettings = false;
        _settingsLoadError = null;
      });
      _scheduleAutoPlay();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingSettings = false;
        _settingsLoadError = error;
      });
    }
  }

  void _onSettingsChanged() {
    if (!mounted) return;
    final banners = _enabledBanners;
    if (_currentPage >= banners.length) {
      _currentPage = 0;
      if (_pageController.hasClients) _pageController.jumpToPage(0);
    }
    setState(() {});
    _scheduleAutoPlay();
  }

  List<PromoBannerItem> get _enabledBanners {
    final settings = PromoBannerSettingsStore.settings.value;
    final now = DateTime.now();
    final builtIn = promoBannerItems.map(
      (banner) => banner.copyWith(
        title: settings.titleFor(banner.id, banner.title),
        description: settings.descriptionFor(banner.id, banner.description),
        badge: settings.badgeFor(banner.id, banner.badge),
      ),
    );
    final custom = settings.customBanners.map(
      (banner) => PromoBannerItem(
        id: banner.id,
        title: settings.titleFor(banner.id, banner.title),
        description: settings.descriptionFor(banner.id, banner.description),
        badge: settings.badgeFor(banner.id, banner.badge),
        icon: Icons.campaign_outlined,
        gradientColors: [
          Color(settings.colorFor(banner.id)),
          Color(settings.colorFor(banner.id)),
        ],
        accentColor: Colors.white,
      ),
    );
    final banners =
        [...builtIn, ...custom]
            .where((banner) => settings.isScheduledActive(banner.id, now: now))
            .toList()
          ..sort(
            (a, b) => settings
                .prioritySlotFor(a.id)
                .compareTo(settings.prioritySlotFor(b.id)),
          );
    return banners;
  }

  void _scheduleAutoPlay() {
    _autoPlayTimer?.cancel();
    _scheduleBoundaryRefresh();
    if (_isLoadingSettings || _settingsLoadError != null) return;
    final banners = _enabledBanners;
    if (banners.length < 2) return;

    final index = _currentPage.clamp(0, banners.length - 1);
    _autoPlayTimer = Timer(
      Duration(
        seconds: PromoBannerSettingsStore.settings.value.durationFor(
          banners[index].id,
        ),
      ),
      () {
        if (!mounted || !_pageController.hasClients) return;
        final nextPage = (_currentPage + 1) % banners.length;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      },
    );
  }

  void _scheduleBoundaryRefresh() {
    _scheduleBoundaryTimer?.cancel();
    if (_isLoadingSettings || _settingsLoadError != null) return;

    final settings = PromoBannerSettingsStore.settings.value;
    final now = DateTime.now();
    final nextBoundary = settings.allBannerIds
        .expand(
          (id) => [settings.startDateTimeFor(id), settings.endDateTimeFor(id)],
        )
        .whereType<DateTime>()
        .where((dateTime) => dateTime.isAfter(now))
        .fold<DateTime?>(null, (nearest, dateTime) {
          if (nearest == null || dateTime.isBefore(nearest)) return dateTime;
          return nearest;
        });
    if (nextBoundary == null) return;

    _scheduleBoundaryTimer = Timer(nextBoundary.difference(now), () {
      if (!mounted) return;
      setState(() {});
      _scheduleAutoPlay();
    });
  }

  void _openCategory(String category) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HomePage(
          initialIndex: 1,
          initialSearchCategory: category,
          authGateway: widget.authGateway,
          user: widget.user,
          userRole: widget.userRole,
        ),
      ),
    );
  }

  String _editorialBadgeLabel(String badge) {
    final normalized = badge.trim().toUpperCase();
    if (normalized == 'PROMOÇÃO' ||
        normalized == 'PROMOCAO' ||
        normalized == 'PROMO') {
      return 'NA SUA CIDADE';
    }
    return badge;
  }

  Widget _callToAction(PromoBannerSettings settings, String bannerId) {
    return FilledButton.icon(
      onPressed: () => _openCategory(settings.productCategoryFor(bannerId)),
      icon: const Icon(Icons.arrow_forward_rounded, size: 15),
      label: Text(settings.actionLabelFor(bannerId)),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFFD6F5E8),
        foregroundColor: AppColors.darkPetrol,
        minimumSize: const Size(0, 30),
        padding: const EdgeInsets.symmetric(horizontal: 11),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        shape: const StadiumBorder(),
      ),
    );
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _scheduleBoundaryTimer?.cancel();
    PromoBannerSettingsStore.settings.removeListener(_onSettingsChanged);
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingSettings) {
      return const SizedBox(
        height: _bannerHeight,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_settingsLoadError != null) {
      return SizedBox(
        height: _bannerHeight,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Não foi possível carregar os cards do carrossel.'),
              Text(
                'Detalhes: $_settingsLoadError',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _isLoadingSettings = true;
                    _settingsLoadError = null;
                  });
                  _loadSettings();
                },
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    final banners = _enabledBanners;
    return Column(
      children: [
        SizedBox(
          height: _bannerHeight,
          child: PageView.builder(
            controller: _pageController,
            itemCount: banners.length,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
              _scheduleAutoPlay();
            },
            itemBuilder: (context, index) {
              final banner = banners[index];
              final settings = PromoBannerSettingsStore.settings.value;
              final image = settings.imageFor(banner.id);
              final imageUrl = settings.imageUrlFor(banner.id);
              final hasImage = image != null || imageUrl != null;
              final imageOnly = settings.isImageOnly(banner.id) && hasImage;
              final backgroundColor = Color(settings.colorFor(banner.id));
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x18173738),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                backgroundColor,
                                Color.lerp(
                                  backgroundColor,
                                  Colors.black,
                                  0.18,
                                )!,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                        ),
                        if (hasImage)
                          imageUrl != null
                              ? Image.network(
                                  imageUrl,
                                  fit:
                                      settings.imageFitFor(banner.id) == 'cover'
                                      ? BoxFit.cover
                                      : BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Center(
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          color: Colors.white,
                                        ),
                                      ),
                                )
                              : Image.memory(
                                  base64Decode(image!),
                                  fit:
                                      settings.imageFitFor(banner.id) == 'cover'
                                      ? BoxFit.cover
                                      : BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Center(
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          color: Colors.white,
                                        ),
                                      ),
                                ),
                        if (image != null && !imageOnly)
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [
                                  Colors.black.withValues(alpha: 0.2),
                                  Colors.black.withValues(alpha: 0.08),
                                  Colors.transparent,
                                ],
                                stops: const [0, 0.58, 1],
                              ),
                            ),
                          ),
                        if (imageOnly)
                          Align(
                            alignment: Alignment.bottomLeft,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: _callToAction(settings, banner.id),
                            ),
                          ),
                        if (!imageOnly)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Builder(
                                        builder: (context) {
                                          final storeName = settings
                                              .clientStoreNameFor(banner.id);
                                          final badgeLabel =
                                              _editorialBadgeLabel(
                                                banner.badge,
                                              );
                                          final label = storeName.isNotEmpty
                                              ? '$badgeLabel • $storeName'
                                              : badgeLabel;
                                          return Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: banner.accentColor
                                                  .withValues(alpha: 0.18),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: banner.accentColor,
                                                fontSize: 9,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.35,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                      const SizedBox(height: 7),
                                      Text(
                                        banner.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          height: 1.15,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        banner.description,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.94,
                                          ),
                                          fontSize: 11,
                                          height: 1.3,
                                          shadows: const [
                                            Shadow(
                                              color: Color(0x55000000),
                                              blurRadius: 4,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      _callToAction(settings, banner.id),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    banner.icon,
                                    color: banner.accentColor,
                                    size: 24,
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
            },
          ),
        ),
        const SizedBox(height: 10),
        // Indicadores visuais de página (Dots)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(banners.length, (index) {
            final isActive = _currentPage == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primaryGreen
                    : const Color(0xFFD6DFDC),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }
}
