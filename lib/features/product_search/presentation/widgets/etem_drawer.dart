import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Modelo dos dados da propaganda local no menu
class EtemSponsoredAd {
  final String initials;
  final String storeName;
  final String distance;
  final String title;
  final String offerText;
  final String actionLabel;
  final String? storeLogoUrl;
  final String? storeLogoData;
  final String? imageUrl;
  final String? imageData;
  final String portraitAsset;
  final VoidCallback? onTap;

  const EtemSponsoredAd({
    required this.initials,
    required this.storeName,
    required this.distance,
    required this.offerText,
    this.title = 'Ofertas incríveis para você!',
    this.actionLabel = 'Conferir agora',
    this.storeLogoUrl,
    this.storeLogoData,
    this.imageUrl,
    this.imageData,
    this.portraitAsset = 'assets/menu/sorriso_conexao.png',
    this.onTap,
  });
}

/// Função auxiliar para abrir o menu em tela cheia deslizando da esquerda
void abrirMenuEtem(
  BuildContext context, {
  EtemSponsoredAd? sponsoredAd,
  VoidCallback? onNavigateToAccount,
  VoidCallback? onNavigateToAlerts,
  VoidCallback? onNavigateToStores,
  VoidCallback? onNavigateToComparisons,
  VoidCallback? onNavigateToSupport,
  int priceAlertsCount = 3,
}) {
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fechar menu',
    barrierColor: const Color(0x66000000),
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, _, _) {
      return EtemSideMenu(
        sponsoredAd: sponsoredAd,
        priceAlertsCount: priceAlertsCount,
        onNavigateToAccount: onNavigateToAccount,
        onNavigateToAlerts: onNavigateToAlerts,
        onNavigateToStores: onNavigateToStores,
        onNavigateToComparisons: onNavigateToComparisons,
        onNavigateToSupport: onNavigateToSupport,
      );
    },
    transitionBuilder: (_, animation, _, child) {
      final offsetAnimation = Tween<Offset>(
        begin: const Offset(-1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      return SlideTransition(position: offsetAnimation, child: child);
    },
  );
}

class EtemSideMenu extends StatelessWidget {
  final EtemSponsoredAd? sponsoredAd;
  final int priceAlertsCount;
  final VoidCallback? onNavigateToAccount;
  final VoidCallback? onNavigateToAlerts;
  final VoidCallback? onNavigateToStores;
  final VoidCallback? onNavigateToComparisons;
  final VoidCallback? onNavigateToSupport;

  const EtemSideMenu({
    super.key,
    this.sponsoredAd,
    this.priceAlertsCount = 3,
    this.onNavigateToAccount,
    this.onNavigateToAlerts,
    this.onNavigateToStores,
    this.onNavigateToComparisons,
    this.onNavigateToSupport,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF27D9A1), // Menta claro no topo
              Color(0xFF11A574), // Esmeralda médio
              Color(0xFF07634B), // Petróleo esverdeado
              Color(0xFF053A31), // Verde petróleo escuro na base
            ],
            stops: [0.0, 0.34, 0.72, 1.0],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final promoHeight = (constraints.maxHeight * 0.48)
                  .clamp(270.0, 440.0)
                  .toDouble();
              return Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: promoHeight,
                    child: const CustomPaint(painter: _PromoWavePainter()),
                  ),
                  if (sponsoredAd != null)
                    _SponsoredPromoArea(
                      ad: sponsoredAd!,
                      promoHeight: promoHeight,
                    ),
                  Positioned(
                    top: 14,
                    left: 28,
                    right: 24,
                    bottom: promoHeight * 0.48,
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                onPressed: () => Navigator.of(context).pop(),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                              Container(
                                height: 42,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.94),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Image.asset(
                                      'assets/logo/etem-logo.png',
                                      width: 28,
                                      height: 28,
                                      fit: BoxFit.contain,
                                    ),
                                    const SizedBox(width: 6),
                                    const Text(
                                      'eTem',
                                      style: TextStyle(
                                        color: AppColors.darkTeal,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          _MenuLinkItem(
                            label: 'Comparações Salvas',
                            onTap: () {
                              Navigator.of(context).pop();
                              onNavigateToComparisons?.call();
                            },
                          ),
                          _MenuLinkItem(
                            label: 'Lojas Próximas',
                            onTap: () {
                              Navigator.of(context).pop();
                              onNavigateToStores?.call();
                            },
                          ),
                          _MenuLinkItem(
                            label: 'Alertas de Preço',
                            badgeCount: priceAlertsCount,
                            onTap: () {
                              Navigator.of(context).pop();
                              onNavigateToAlerts?.call();
                            },
                          ),
                          _MenuLinkItem(
                            label: 'Minha Conta',
                            onTap: () {
                              Navigator.of(context).pop();
                              onNavigateToAccount?.call();
                            },
                          ),
                          _MenuLinkItem(
                            label: 'Suporte',
                            onTap: () {
                              Navigator.of(context).pop();
                              onNavigateToSupport?.call();
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MenuLinkItem extends StatelessWidget {
  final String label;
  final int? badgeCount;
  final VoidCallback onTap;

  const _MenuLinkItem({
    required this.label,
    required this.onTap,
    this.badgeCount,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
            if (badgeCount != null && badgeCount! > 0) ...[
              const SizedBox(width: 12),
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF3E82),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SponsoredPromoArea extends StatelessWidget {
  final EtemSponsoredAd ad;
  final double promoHeight;

  const _SponsoredPromoArea({required this.ad, required this.promoHeight});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final hasProductImage = ad.imageUrl != null || ad.imageData != null;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          right: -size.width * 0.13,
          bottom: -size.height * 0.025,
          width: size.width * 0.76,
          height: size.height * 0.42,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFDDF8EF).withValues(alpha: 0.92),
              borderRadius: BorderRadius.all(
                Radius.elliptical(size.width * 0.4, size.height * 0.25),
              ),
            ),
          ),
        ),
        Positioned(
          right: -size.width * 0.045,
          bottom: -size.height * 0.025,
          width: size.width * 0.72,
          height: size.height * 0.50,
          child: Image.asset(
            ad.portraitAsset,
            fit: BoxFit.contain,
            alignment: Alignment.bottomRight,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        Positioned(
          left: 24,
          right: size.width * 0.48,
          bottom: 20,
          height: promoHeight * 0.60,
          child: _PromoCopy(ad: ad, hasProductImage: hasProductImage),
        ),
      ],
    );
  }
}

class _PromoCopy extends StatelessWidget {
  const _PromoCopy({required this.ad, required this.hasProductImage});

  final EtemSponsoredAd ad;
  final bool hasProductImage;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _storeLogo(),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                ad.storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.darkTeal,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          ad.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.darkPetrol,
            fontSize: 20,
            height: 1.0,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.45,
          ),
        ),
        const SizedBox(height: 5),
        SizedBox(
          height: hasProductImage ? 48 : 34,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  ad.offerText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.darkTeal,
                    fontSize: 11,
                    height: 1.2,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (hasProductImage) ...[
                const SizedBox(width: 6),
                _productImage(),
              ],
            ],
          ),
        ),
        const Spacer(),
        SizedBox(
          height: 38,
          child: FilledButton.icon(
            onPressed: ad.onTap ?? () => Navigator.of(context).pop(),
            icon: const Icon(Icons.chevron_right_rounded, size: 18),
            label: Text(
              ad.actionLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF07875F),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
              shape: const StadiumBorder(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _storeLogo() {
    final logoUrl = ad.storeLogoUrl;
    if (logoUrl != null) {
      return _circleImage(
        Image.network(
          logoUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _storeInitials(),
        ),
      );
    }

    final logoData = ad.storeLogoData;
    if (logoData != null) {
      return _circleImage(
        Image.memory(
          base64Decode(logoData),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _storeInitials(),
        ),
      );
    }

    return _storeInitials();
  }

  Widget _circleImage(Widget image) {
    return ClipOval(child: SizedBox(width: 32, height: 32, child: image));
  }

  Widget _storeInitials() {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFF0B8F68),
        shape: BoxShape.circle,
      ),
      child: Text(
        ad.initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _productImage() {
    final imageUrl = ad.imageUrl;
    if (imageUrl != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          imageUrl,
          width: 46,
          height: 46,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Icon(
            Icons.broken_image_outlined,
            color: AppColors.primaryGreen,
          ),
        ),
      );
    }

    final imageData = ad.imageData;
    if (imageData != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          base64Decode(imageData),
          width: 46,
          height: 46,
          fit: BoxFit.cover,
        ),
      );
    }

    return const SizedBox(width: 46, height: 46);
  }
}

class _PromoWavePainter extends CustomPainter {
  const _PromoWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final greenWave = Path()
      ..moveTo(0, size.height * 0.18)
      ..cubicTo(
        size.width * 0.27,
        size.height * 0.02,
        size.width * 0.58,
        size.height * 0.19,
        size.width,
        0,
      )
      ..lineTo(size.width, size.height * 0.17)
      ..cubicTo(
        size.width * 0.69,
        size.height * 0.48,
        size.width * 0.38,
        size.height * 0.54,
        0,
        size.height * 0.36,
      )
      ..close();
    canvas.drawPath(
      greenWave,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF27D9A1), Color(0xFF10B981)],
        ).createShader(Offset.zero & size),
    );

    final whiteWave = Path()
      ..moveTo(0, size.height * 0.36)
      ..cubicTo(
        size.width * 0.27,
        size.height * 0.22,
        size.width * 0.52,
        size.height * 0.43,
        size.width * 0.73,
        size.height * 0.23,
      )
      ..cubicTo(
        size.width * 0.86,
        size.height * 0.1,
        size.width * 0.94,
        size.height * 0.07,
        size.width,
        size.height * 0.13,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      whiteWave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Colors.white, Color(0xFFE9FBF4)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _PromoWavePainter oldDelegate) => false;
}
