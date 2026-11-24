import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/campaign.dart';

const String kConscienciaNegraBannerAsset =
    'assets/campaigns/consciencia_negra_banner.jpg';

const String _legacyBlackAwarenessPhotoToken = 'photo-1534528741775-53994a69daeb';

/// Resolve a imagem efetiva do banner hero, priorizando o asset curado da
/// Consciência Negra quando a URL ainda estiver vazia ou apontando para a foto legada.
String resolveCampaignBannerSource(Campaign campaign) {
  final url = campaign.bannerImageUrl.trim();
  if (campaign.id == 'campaign-consciencia-negra' &&
      (url.isEmpty ||
          url.contains(_legacyBlackAwarenessPhotoToken) ||
          campaign.description.contains('Produtos e ofertas selecionados'))) {
    return kConscienciaNegraBannerAsset;
  }
  return url;
}

/// Resolve a imagem efetiva de card da campanha, suportando fallback de asset local.
String resolveCampaignCardSource(Campaign campaign) {
  final card = campaign.cardImageUrl.trim();
  if (campaign.id == 'campaign-consciencia-negra' &&
      (card.isEmpty ||
          card.contains('photo-1531746020798-e6953c6e8e04') ||
          campaign.description.contains('Produtos e ofertas selecionados'))) {
    return kConscienciaNegraBannerAsset;
  }
  return card.isNotEmpty ? card : resolveCampaignBannerSource(campaign);
}

/// Carrega imagem de campanha a partir de asset do bundle ou URL de rede com fallback seguro.
Widget buildCampaignSourceImage(
  String source, {
  BoxFit fit = BoxFit.cover,
  Alignment alignment = Alignment.center,
  required WidgetBuilder fallbackBuilder,
}) {
  final normalized = source.trim();
  if (normalized.startsWith('assets/')) {
    return Image.asset(
      normalized,
      fit: fit,
      alignment: alignment,
      errorBuilder: (context, _, _) => fallbackBuilder(context),
    );
  }
  return Image.network(
    normalized,
    fit: fit,
    alignment: alignment,
    errorBuilder: (context, _, _) => fallbackBuilder(context),
    loadingBuilder: (context, child, progress) =>
        progress == null ? child : fallbackBuilder(context),
  );
}

/// Paleta cromática adaptativa para campanhas/temporadas, combinando a identidade
/// própria de cada campanha com legibilidade em modo claro e modo escuro.
class CampaignVisualPalette {
  const CampaignVisualPalette({
    required this.isDark,
    required this.scaffoldBg,
    required this.surfaceBg,
    required this.subtleBg,
    required this.borderColor,
    required this.titleColor,
    required this.mutedColor,
    required this.accentOnSurface,
    required this.bannerGradient,
    required this.headlineAccent,
    required this.badgeBg,
    required this.badgeText,
    required this.calloutGradient,
    required this.calloutBorder,
    required this.calloutTitleColor,
    required this.calloutSubtitleColor,
    required this.shapeTint,
  });

  final bool isDark;
  final Color scaffoldBg;
  final Color surfaceBg;
  final Color subtleBg;
  final Color borderColor;
  final Color titleColor;
  final Color mutedColor;
  final Color accentOnSurface;
  final List<Color> bannerGradient;
  final Color headlineAccent;
  final Color badgeBg;
  final Color badgeText;
  final List<Color> calloutGradient;
  final Color calloutBorder;
  final Color calloutTitleColor;
  final Color calloutSubtitleColor;
  final Color shapeTint;

  static CampaignVisualPalette resolve(
    Campaign campaign,
    Brightness brightness,
  ) {
    final isDark = brightness == Brightness.dark;
    final idAndTitle = '${campaign.id} ${campaign.title}'.toLowerCase();
    final isBlackAwareness =
        idAndTitle.contains('consciência') ||
        idAndTitle.contains('consciencia');
    final isInverno = idAndTitle.contains('inverno');
    final isVerao = idAndTitle.contains('verão') || idAndTitle.contains('verao');
    final isNatal = idAndTitle.contains('natal');

    final rawAccent = campaign.accentColor;
    final accentHsl = HSLColor.fromColor(rawAccent);
    final isNeutralDark = accentHsl.saturation < 0.14 && accentHsl.lightness < 0.25;

    // Cor de relevância no banner/título de destaque (brilha sobre degradê escuro)
    final Color headlineAccent;
    if (isBlackAwareness) {
      headlineAccent = const Color(0xFF00F090);
    } else if (isVerao) {
      headlineAccent = const Color(0xFFFFC928);
    } else if (isNatal) {
      headlineAccent = const Color(0xFFFDE047);
    } else if (isInverno) {
      headlineAccent = const Color(0xFF7DD3FC);
    } else if (isNeutralDark) {
      headlineAccent = const Color(0xFFFBBF24);
    } else {
      headlineAccent = accentHsl
          .withSaturation((accentHsl.saturation + 0.15).clamp(0.55, 1.0))
          .withLightness(0.68)
          .toColor();
    }

    // Gradiente hero próprio por campanha (profundo e contrastado)
    final List<Color> bannerGradient;
    if (isBlackAwareness) {
      bannerGradient = const [
        Color(0xFF022017),
        Color(0xFF05422F),
        Color(0xFF0A6647),
      ];
    } else if (isInverno) {
      bannerGradient = const [
        Color(0xFF062536),
        Color(0xFF0A435C),
        Color(0xFF126382),
      ];
    } else if (isVerao) {
      bannerGradient = const [
        Color(0xFF044454),
        Color(0xFF0A687A),
        Color(0xFFD97706),
      ];
    } else if (isNatal) {
      bannerGradient = const [
        Color(0xFF4C0D19),
        Color(0xFF881337),
        Color(0xFFB45309),
      ];
    } else if (isNeutralDark) {
      bannerGradient = const [
        Color(0xFF0F172A),
        Color(0xFF1E293B),
        Color(0xFF334155),
      ];
    } else {
      final start = accentHsl
          .withLightness(isDark ? 0.16 : 0.18)
          .withSaturation(accentHsl.saturation.clamp(0.45, 0.90))
          .toColor();
      final mid = accentHsl
          .withLightness(isDark ? 0.24 : 0.28)
          .withSaturation(accentHsl.saturation.clamp(0.50, 0.95))
          .toColor();
      final end = accentHsl
          .withLightness(isDark ? 0.34 : 0.38)
          .withSaturation(accentHsl.saturation.clamp(0.55, 0.95))
          .toColor();
      bannerGradient = [start, mid, end];
    }

    // Cor legível sobre cards e cabeçalhos no tema ativo
    final Color accentOnSurface;
    if (isNeutralDark) {
      accentOnSurface = isDark
          ? const Color(0xFFFBBF24)
          : const Color(0xFF0F172A);
    } else if (isDark) {
      accentOnSurface = accentHsl
          .withSaturation((accentHsl.saturation + 0.08).clamp(0.55, 1.0))
          .withLightness(accentHsl.lightness.clamp(0.58, 0.72))
          .toColor();
    } else {
      accentOnSurface = accentHsl.lightness > 0.56
          ? accentHsl.withLightness(0.38).toColor()
          : rawAccent;
    }

    final Color tintBase = isNeutralDark
        ? (isDark ? const Color(0xFF10B981) : const Color(0xFF0F172A))
        : rawAccent;

    final scaffoldBg = isDark
        ? Color.lerp(const Color(0xFF051F20), tintBase, 0.09)!
        : Color.lerp(const Color(0xFFF7FAF9), tintBase, 0.045)!;

    final surfaceBg = isDark
        ? Color.lerp(const Color(0xFF0B2A2D), tintBase, 0.10)!
        : Colors.white;

    final subtleBg = isDark
        ? Color.lerp(const Color(0xFF103539), tintBase, 0.16)!
        : Color.lerp(const Color(0xFFF1F5F4), tintBase, 0.10)!;

    final borderColor = isDark
        ? Color.lerp(const Color(0xFF19494E), tintBase, 0.24)!
        : Color.lerp(const Color(0xFFE2E8F0), tintBase, 0.22)!;

    final titleColor = isDark ? const Color(0xFFF1F8F7) : AppColors.darkTeal;
    final mutedColor = isDark
        ? const Color(0xFF9BB8B8)
        : const Color(0xFF64748B);

    final badgeBg = isBlackAwareness
        ? const Color(0xFF086948)
        : (isNeutralDark ? const Color(0xFFD97706) : rawAccent);
    final badgeText = badgeBg.computeLuminance() > 0.55
        ? const Color(0xFF072527)
        : Colors.white;

    // Cartão de mensagem de relevância / manifesto da campanha
    final List<Color> calloutGradient;
    final Color calloutBorder;
    final Color calloutTitleColor;
    final Color calloutSubtitleColor;
    if (isBlackAwareness) {
      calloutGradient = isDark
          ? const [Color(0xFF1D2212), Color(0xFF2B2410)]
          : const [Color(0xFFFFF0CD), Color(0xFFFFE3A1)];
      calloutBorder = isDark
          ? const Color(0xFFF59E0B).withValues(alpha: 0.42)
          : const Color(0xFFF59E0B).withValues(alpha: 0.25);
      calloutTitleColor = isDark
          ? const Color(0xFFFDE68A)
          : const Color(0xFF073B2B);
      calloutSubtitleColor = isDark
          ? const Color(0xFFFCD34D)
          : const Color(0xFF80431C);
    } else {
      calloutGradient = isDark
          ? [
              Color.lerp(const Color(0xFF0D2E30), tintBase, 0.22)!,
              Color.lerp(const Color(0xFF0A2426), tintBase, 0.14)!,
            ]
          : [
              Color.lerp(Colors.white, tintBase, 0.13)!,
              Color.lerp(Colors.white, tintBase, 0.06)!,
            ];
      calloutBorder = accentOnSurface.withValues(alpha: isDark ? 0.36 : 0.25);
      calloutTitleColor = isDark
          ? const Color(0xFFF8FAFC)
          : AppColors.darkTeal;
      calloutSubtitleColor = accentOnSurface;
    }

    final shapeTint = isDark
        ? headlineAccent.withValues(alpha: 0.24)
        : Colors.white.withValues(alpha: 0.20);

    return CampaignVisualPalette(
      isDark: isDark,
      scaffoldBg: scaffoldBg,
      surfaceBg: surfaceBg,
      subtleBg: subtleBg,
      borderColor: borderColor,
      titleColor: titleColor,
      mutedColor: mutedColor,
      accentOnSurface: accentOnSurface,
      bannerGradient: bannerGradient,
      headlineAccent: headlineAccent,
      badgeBg: badgeBg,
      badgeText: badgeText,
      calloutGradient: calloutGradient,
      calloutBorder: calloutBorder,
      calloutTitleColor: calloutTitleColor,
      calloutSubtitleColor: calloutSubtitleColor,
      shapeTint: shapeTint,
    );
  }
}

/// Renderiza título editorial de destaque para banners de campanha, realçando
/// a última palavra ou termo-chave na cor [highlightColor].
class CampaignStyledHeadline extends StatelessWidget {
  const CampaignStyledHeadline({
    required this.text,
    required this.highlightColor,
    super.key,
    this.baseColor = Colors.white,
    this.baseFontSize = 21.0,
    this.accentFontSize = 24.0,
    this.splitTwoWordsOnNewLine = true,
    this.maxLines = 2,
    this.shadows,
  });

  final String text;
  final Color highlightColor;
  final Color baseColor;
  final double baseFontSize;
  final double accentFontSize;
  final bool splitTwoWordsOnNewLine;
  final int maxLines;
  final List<Shadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final trimmed = text.trim();
    final words = trimmed
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    if (words.length == 2 && splitTwoWordsOnNewLine) {
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${words[0]}\n',
              style: TextStyle(
                color: baseColor,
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
                color: highlightColor,
                fontSize: accentFontSize,
                fontWeight: FontWeight.w900,
                height: 1.02,
                letterSpacing: -0.8,
                shadows: shadows,
              ),
            ),
          ],
        ),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
      );
    }

    if (words.length >= 2) {
      final lead = words.sublist(0, words.length - 1).join(' ');
      final emphasis = words.last;
      return Text.rich(
        TextSpan(
          style: TextStyle(
            color: baseColor,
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
              style: TextStyle(
                color: highlightColor,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
      );
    }

    return Text(
      trimmed,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: baseColor,
        fontSize: accentFontSize,
        fontWeight: FontWeight.w900,
        height: 1.06,
        letterSpacing: -0.7,
        shadows: shadows,
      ),
    );
  }
}

/// Desenha formas geométricas exclusivas de cada campanha para dar identidade
/// própria ao banner e evitar modelos visuais repetidos.
class CampaignShapesBackdrop extends StatelessWidget {
  const CampaignShapesBackdrop({
    required this.shape,
    required this.primaryColor,
    required this.secondaryColor,
    super.key,
  });

  final CampaignVisualShape shape;
  final Color primaryColor;
  final Color secondaryColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CampaignShapesPainter(
        shape: shape,
        primaryColor: primaryColor,
        secondaryColor: secondaryColor,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _CampaignShapesPainter extends CustomPainter {
  const _CampaignShapesPainter({
    required this.shape,
    required this.primaryColor,
    required this.secondaryColor,
  });

  final CampaignVisualShape shape;
  final Color primaryColor;
  final Color secondaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    switch (shape) {
      case CampaignVisualShape.organicCircles:
        final fill = Paint()..color = primaryColor.withValues(alpha: 0.14);
        final ring = Paint()
          ..color = secondaryColor.withValues(alpha: 0.24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        canvas.drawCircle(
          Offset(size.width * 0.90, size.height * 0.18),
          size.height * 0.42,
          fill,
        );
        canvas.drawCircle(
          Offset(size.width * 0.84, size.height * 0.78),
          size.height * 0.26,
          ring,
        );
        canvas.drawCircle(
          Offset(size.width * 0.68, size.height * 0.15),
          size.height * 0.12,
          fill,
        );
      case CampaignVisualShape.diagonalBands:
        final bandA = Paint()..color = primaryColor.withValues(alpha: 0.14);
        final bandB = Paint()..color = secondaryColor.withValues(alpha: 0.16);
        final pathA = Path()
          ..moveTo(size.width * 0.64, 0)
          ..lineTo(size.width * 0.86, 0)
          ..lineTo(size.width * 0.66, size.height)
          ..lineTo(size.width * 0.44, size.height)
          ..close();
        final pathB = Path()
          ..moveTo(size.width * 0.88, 0)
          ..lineTo(size.width, 0)
          ..lineTo(size.width, size.height)
          ..lineTo(size.width * 0.70, size.height)
          ..close();
        canvas.drawPath(pathA, bandA);
        canvas.drawPath(pathB, bandB);
      case CampaignVisualShape.facetedRays:
        final rayPaint = Paint()..color = secondaryColor.withValues(alpha: 0.18);
        final center = Offset(size.width * 0.88, size.height * 0.35);
        for (var i = 0; i < 6; i++) {
          final angle = -math.pi * 0.75 + i * 0.32;
          final p = Path()
            ..moveTo(center.dx, center.dy)
            ..lineTo(
              center.dx + math.cos(angle) * size.width * 0.55,
              center.dy + math.sin(angle) * size.height * 0.95,
            )
            ..lineTo(
              center.dx + math.cos(angle + 0.14) * size.width * 0.55,
              center.dy + math.sin(angle + 0.14) * size.height * 0.95,
            )
            ..close();
          canvas.drawPath(p, rayPaint);
        }
        final diamond = Paint()
          ..color = primaryColor.withValues(alpha: 0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6;
        final dCenter = Offset(size.width * 0.76, size.height * 0.22);
        const r = 10.0;
        final dPath = Path()
          ..moveTo(dCenter.dx, dCenter.dy - r)
          ..lineTo(dCenter.dx + r, dCenter.dy)
          ..lineTo(dCenter.dx, dCenter.dy + r)
          ..lineTo(dCenter.dx - r, dCenter.dy)
          ..close();
        canvas.drawPath(dPath, diamond);
      case CampaignVisualShape.softWaves:
        final wavePaint = Paint()..color = primaryColor.withValues(alpha: 0.15);
        final wavePath = Path()
          ..moveTo(size.width * 0.32, size.height)
          ..quadraticBezierTo(
            size.width * 0.55,
            size.height * 0.42,
            size.width,
            size.height * 0.58,
          )
          ..lineTo(size.width, size.height)
          ..close();
        canvas.drawPath(wavePath, wavePaint);

        final linePaint = Paint()
          ..color = secondaryColor.withValues(alpha: 0.24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        final linePath = Path()
          ..moveTo(size.width * 0.40, size.height * 0.25)
          ..quadraticBezierTo(
            size.width * 0.68,
            size.height * 0.05,
            size.width,
            size.height * 0.30,
          );
        canvas.drawPath(linePath, linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CampaignShapesPainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.secondaryColor != secondaryColor;
}
