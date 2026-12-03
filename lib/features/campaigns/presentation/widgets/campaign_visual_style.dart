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
    required this.isSacredTheme,
    this.isWinterTheme = false,
    required this.brandGreen,
    required this.goldAccent,
    required this.scaffoldBg,
    required this.surfaceBg,
    required this.subtleBg,
    required this.borderColor,
    required this.titleColor,
    required this.mutedColor,
    required this.accentOnSurface,
    required this.bannerGradient,
    required this.headlineAccent,
    this.bannerTextColor = Colors.white,
    required this.badgeBg,
    required this.badgeText,
    required this.calloutGradient,
    required this.calloutBorder,
    required this.calloutTitleColor,
    required this.calloutSubtitleColor,
    required this.shapeTint,
  });

  final bool isDark;
  final bool isSacredTheme;
  final bool isWinterTheme;
  final Color brandGreen;
  final Color goldAccent;
  final Color scaffoldBg;
  final Color surfaceBg;
  final Color subtleBg;
  final Color borderColor;
  final Color titleColor;
  final Color mutedColor;
  final Color accentOnSurface;
  final List<Color> bannerGradient;
  final Color headlineAccent;
  final Color bannerTextColor;
  final Color badgeBg;
  final Color badgeText;
  final List<Color> calloutGradient;
  final Color calloutBorder;
  final Color calloutTitleColor;
  final Color calloutSubtitleColor;
  final Color shapeTint;

  static bool isReligiousCampaign(Campaign campaign) {
    final text = '${campaign.id} ${campaign.title} ${campaign.tag}'
        .toLowerCase();
    return text.contains('aparecida') ||
        text.contains('nossa senhora') ||
        text.contains('padroeira') ||
        text.contains('religios') ||
        text.contains('fé');
  }

  static CampaignVisualPalette resolve(
    Campaign campaign,
    Brightness brightness,
  ) {
    final isDark = brightness == Brightness.dark;
    final idAndTitle = '${campaign.id} ${campaign.title} ${campaign.tag}'
        .toLowerCase();
    final isSacred = isReligiousCampaign(campaign);
    final isBlackAwareness =
        idAndTitle.contains('consciência') ||
        idAndTitle.contains('consciencia');
    final isInverno = idAndTitle.contains('inverno');
    final isVerao = idAndTitle.contains('verão') || idAndTitle.contains('verao');
    final isNatal = idAndTitle.contains('natal');
    final isSaoJoao =
        idAndTitle.contains('são joão') ||
        idAndTitle.contains('sao joao') ||
        idAndTitle.contains('junin');
    final isDiaDasMaes =
        idAndTitle.contains('mães') || idAndTitle.contains('maes');

    final rawAccent = campaign.customBannerColor ?? campaign.accentColor;
    final hasCustomBanner = campaign.customBannerColor != null;
    final customTextColor = campaign.customTextColor;
    final accentHsl = HSLColor.fromColor(rawAccent);
    final isNeutralDark =
        accentHsl.saturation < 0.14 && accentHsl.lightness < 0.25;

    final brandGreen = isDark
        ? const Color(0xFF00E699)
        : AppColors.primaryGreen;

    final Color goldAccent;
    if (isSacred && !hasCustomBanner) {
      goldAccent = isDark ? const Color(0xFFF6D365) : const Color(0xFFC8921E);
    } else if ((isNatal || isSaoJoao) && !hasCustomBanner) {
      goldAccent = isDark ? const Color(0xFFFDE047) : const Color(0xFFD97706);
    } else {
      goldAccent = isDark ? const Color(0xFFF5D06B) : const Color(0xFFD49A2A);
    }

    final Color bannerTextColor = customTextColor ?? Colors.white;

    // Cor de relevância no banner/título de destaque (brilha sobre degradê escuro)
    final Color headlineAccent;
    if (customTextColor != null) {
      headlineAccent = customTextColor;
    } else if (hasCustomBanner) {
      headlineAccent = isNeutralDark
          ? const Color(0xFFFBBF24)
          : accentHsl
                .withSaturation((accentHsl.saturation + 0.15).clamp(0.55, 1.0))
                .withLightness(0.70)
                .toColor();
    } else if (isSacred) {
      headlineAccent = const Color(0xFFF6D365);
    } else if (isBlackAwareness) {
      headlineAccent = const Color(0xFF00F090);
    } else if (isVerao) {
      headlineAccent = const Color(0xFFFFC928);
    } else if (isNatal) {
      headlineAccent = const Color(0xFFFDE047);
    } else if (isSaoJoao) {
      headlineAccent = const Color(0xFFFCD34D);
    } else if (isDiaDasMaes) {
      headlineAccent = const Color(0xFFF9A8D4);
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
    if (hasCustomBanner) {
      if (isNeutralDark) {
        bannerGradient = const [
          Color(0xFF090D16),
          Color(0xFF182030),
          Color(0xFF2D3748),
        ];
      } else {
        final start = accentHsl
            .withLightness(isDark ? 0.16 : 0.20)
            .withSaturation(accentHsl.saturation.clamp(0.45, 0.95))
            .toColor();
        final mid = accentHsl
            .withLightness(isDark ? 0.26 : 0.32)
            .withSaturation(accentHsl.saturation.clamp(0.50, 0.95))
            .toColor();
        final end = accentHsl
            .withLightness(isDark ? 0.38 : 0.44)
            .withSaturation(accentHsl.saturation.clamp(0.55, 0.95))
            .toColor();
        bannerGradient = [start, mid, end];
      }
    } else if (isSacred) {
      bannerGradient = const [
        Color(0xFF0B1540),
        Color(0xFF1E2B7A),
        Color(0xFF4C1D95),
      ];
    } else if (isBlackAwareness) {
      bannerGradient = const [
        Color(0xFF022017),
        Color(0xFF05422F),
        Color(0xFF0A6647),
      ];
    } else if (isInverno) {
      bannerGradient = const [
        Color(0xFF051A2E),
        Color(0xFF0A3A5E),
        Color(0xFF1A6FA3),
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
    } else if (isSaoJoao) {
      bannerGradient = const [
        Color(0xFF5C1D0C),
        Color(0xFF9A3412),
        Color(0xFFD97706),
      ];
    } else if (isDiaDasMaes) {
      bannerGradient = const [
        Color(0xFF500724),
        Color(0xFF9D174D),
        Color(0xFFBE185D),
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
    if (hasCustomBanner) {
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
    } else if (isSacred) {
      accentOnSurface = isDark
          ? const Color(0xFFF6D365)
          : const Color(0xFF1E2B7A);
    } else if (isInverno) {
      accentOnSurface = isDark
          ? const Color(0xFF7DD3FC)
          : const Color(0xFF0369A1);
    } else if (isBlackAwareness) {
      accentOnSurface = isDark
          ? const Color(0xFF00E699)
          : AppColors.primaryGreen;
    } else if (isNeutralDark) {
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

    final Color tintBase = hasCustomBanner
        ? (isNeutralDark
              ? (isDark ? const Color(0xFF334155) : const Color(0xFF0F172A))
              : rawAccent)
        : isSacred
        ? const Color(0xFF283593)
        : isInverno
        ? const Color(0xFF0284C7)
        : isNeutralDark
        ? (isDark ? const Color(0xFF10B981) : const Color(0xFF0F172A))
        : rawAccent;

    final scaffoldBg = hasCustomBanner
        ? (isDark
              ? Color.lerp(const Color(0xFF070C12), tintBase, 0.16)!
              : Color.lerp(const Color(0xFFF8FAFC), tintBase, 0.06)!)
        : isSacred
        ? (isDark ? const Color(0xFF090F26) : const Color(0xFFF6F7FC))
        : isInverno
        ? (isDark ? const Color(0xFF051624) : const Color(0xFFF0F7FC))
        : isBlackAwareness && isDark
        ? const Color(0xFF021612)
        : isDark
        ? Color.lerp(const Color(0xFF051F20), tintBase, 0.09)!
        : Color.lerp(const Color(0xFFF7FAF9), tintBase, 0.045)!;

    final surfaceBg = hasCustomBanner
        ? (isDark
              ? Color.lerp(const Color(0xFF0E1620), tintBase, 0.18)!
              : Colors.white)
        : isSacred
        ? (isDark ? const Color(0xFF111A3A) : Colors.white)
        : isInverno
        ? (isDark ? const Color(0xFF092338) : Colors.white)
        : isBlackAwareness && isDark
        ? const Color(0xFF072A24)
        : isDark
        ? Color.lerp(const Color(0xFF0B2A2D), tintBase, 0.10)!
        : Colors.white;

    final subtleBg = hasCustomBanner
        ? (isDark
              ? Color.lerp(const Color(0xFF131E2B), tintBase, 0.24)!
              : Color.lerp(const Color(0xFFF1F5F9), tintBase, 0.12)!)
        : isSacred
        ? (isDark ? const Color(0xFF19244D) : const Color(0xFFEEF1FA))
        : isInverno
        ? (isDark ? const Color(0xFF0E314D) : const Color(0xFFE2F1FA))
        : isBlackAwareness && isDark
        ? const Color(0xFF0A362E)
        : isDark
        ? Color.lerp(const Color(0xFF103539), tintBase, 0.16)!
        : Color.lerp(const Color(0xFFF1F5F4), tintBase, 0.10)!;

    final borderColor = hasCustomBanner
        ? (isDark
              ? Color.lerp(const Color(0xFF1F2D3D), tintBase, 0.34)!
              : Color.lerp(const Color(0xFFE2E8F0), tintBase, 0.28)!)
        : isSacred
        ? (isDark
              ? const Color(0xFF2D3A6E)
              : const Color(0xFFDDE3F4))
        : isInverno
        ? (isDark
              ? const Color(0xFF265C82)
              : const Color(0xFFB8D8EE))
        : isBlackAwareness && isDark
        ? const Color(0xFF195848)
        : isDark
        ? Color.lerp(const Color(0xFF19494E), tintBase, 0.24)!
        : Color.lerp(const Color(0xFFE2E8F0), tintBase, 0.22)!;

    final titleColor = isDark
        ? (isInverno && !hasCustomBanner
              ? const Color(0xFFF0F8FF)
              : const Color(0xFFF4F7FB))
        : isSacred && !hasCustomBanner
        ? const Color(0xFF131D47)
        : isInverno && !hasCustomBanner
        ? const Color(0xFF0A2540)
        : AppColors.darkTeal;
    final mutedColor = isDark
        ? isSacred && !hasCustomBanner
              ? const Color(0xFFA5B1D4)
              : isInverno && !hasCustomBanner
              ? const Color(0xFF9AC2DE)
              : const Color(0xFF9BB8B8)
        : isSacred && !hasCustomBanner
        ? const Color(0xFF5A658A)
        : isInverno && !hasCustomBanner
        ? const Color(0xFF4D6E8A)
        : const Color(0xFF64748B);

    final badgeBg = hasCustomBanner
        ? (isNeutralDark ? const Color(0xFF1E293B) : rawAccent)
        : isSacred
        ? const Color(0xFF1D2B6E)
        : isInverno
        ? const Color(0xFF0E3F66)
        : isBlackAwareness
        ? const Color(0xFF086948)
        : (isNeutralDark ? const Color(0xFFD97706) : rawAccent);
    final badgeText = hasCustomBanner
        ? (badgeBg.computeLuminance() > 0.55
              ? const Color(0xFF072527)
              : Colors.white)
        : isSacred
        ? const Color(0xFFFCE38A)
        : isInverno
        ? const Color(0xFFE0F4FF)
        : badgeBg.computeLuminance() > 0.55
        ? const Color(0xFF072527)
        : Colors.white;

    // Cartão de mensagem de relevância / manifesto da campanha
    final List<Color> calloutGradient;
    final Color calloutBorder;
    final Color calloutTitleColor;
    final Color calloutSubtitleColor;
    if (hasCustomBanner) {
      calloutGradient = isDark
          ? [
              Color.lerp(const Color(0xFF0D141D), tintBase, 0.24)!,
              Color.lerp(const Color(0xFF0A1018), tintBase, 0.16)!,
            ]
          : [
              Color.lerp(Colors.white, tintBase, 0.14)!,
              Color.lerp(Colors.white, tintBase, 0.06)!,
            ];
      calloutBorder = accentOnSurface.withValues(alpha: isDark ? 0.38 : 0.28);
      calloutTitleColor = isDark
          ? const Color(0xFFF8FAFC)
          : const Color(0xFF0F172A);
      calloutSubtitleColor = accentOnSurface;
    } else if (isSacred) {
      calloutGradient = isDark
          ? const [Color(0xFF141D45), Color(0xFF23194D)]
          : const [Color(0xFFF3F4FC), Color(0xFFFCF7E8)];
      calloutBorder = isDark
          ? const Color(0xFFF6D365).withValues(alpha: 0.34)
          : const Color(0xFFC8921E).withValues(alpha: 0.32);
      calloutTitleColor = isDark
          ? const Color(0xFFF8FAFC)
          : const Color(0xFF16214E);
      calloutSubtitleColor = goldAccent;
    } else if (isInverno) {
      calloutGradient = isDark
          ? const [Color(0xFF08243A), Color(0xFF0F3B5C)]
          : const [Color(0xFFEAF5FD), Color(0xFFD9EEFB)];
      calloutBorder = isDark
          ? const Color(0xFF38BDF8).withValues(alpha: 0.38)
          : const Color(0xFF0284C7).withValues(alpha: 0.30);
      calloutTitleColor = isDark
          ? const Color(0xFFF0F8FF)
          : const Color(0xFF0A2540);
      calloutSubtitleColor = isDark
          ? const Color(0xFF7DD3FC)
          : const Color(0xFF0369A1);
    } else if (isBlackAwareness) {
      calloutGradient = isDark
          ? const [Color(0xFF072B23), Color(0xFF0B3E32)]
          : const [Color(0xFFE6FAF3), Color(0xFFD4F5E8)];
      calloutBorder = isDark
          ? const Color(0xFF00E699).withValues(alpha: 0.34)
          : const Color(0xFF15B976).withValues(alpha: 0.30);
      calloutTitleColor = isDark
          ? const Color(0xFFEFFBF6)
          : const Color(0xFF073B2B);
      calloutSubtitleColor = isDark
          ? const Color(0xFF00E699)
          : const Color(0xFF0F766E);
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

    final shapeTint = isSacred
        ? const Color(0xFFF6D365).withValues(alpha: isDark ? 0.26 : 0.24)
        : isDark
        ? headlineAccent.withValues(alpha: 0.24)
        : Colors.white.withValues(alpha: 0.20);

    return CampaignVisualPalette(
      isDark: isDark,
      isSacredTheme: isSacred,
      isWinterTheme: isInverno,
      brandGreen: brandGreen,
      goldAccent: goldAccent,
      scaffoldBg: scaffoldBg,
      surfaceBg: surfaceBg,
      subtleBg: subtleBg,
      borderColor: borderColor,
      titleColor: titleColor,
      mutedColor: mutedColor,
      accentOnSurface: accentOnSurface,
      bannerGradient: bannerGradient,
      headlineAccent: headlineAccent,
      bannerTextColor: bannerTextColor,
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
      case CampaignVisualShape.sacredOrnament:
        // Halo suave dourado no quadrante superior direito
        final haloRect = Rect.fromCircle(
          center: Offset(size.width * 0.86, size.height * 0.22),
          radius: size.height * 0.62,
        );
        final haloPaint = Paint()
          ..shader = RadialGradient(
            colors: [
              primaryColor.withValues(alpha: 0.20),
              primaryColor.withValues(alpha: 0.04),
              Colors.transparent,
            ],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(haloRect);
        canvas.drawCircle(
          Offset(size.width * 0.86, size.height * 0.22),
          size.height * 0.62,
          haloPaint,
        );

        // Arabescos fluidos em traço fino translúcido
        final arabesquePaint = Paint()
          ..color = primaryColor.withValues(alpha: 0.24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.35
          ..strokeCap = StrokeCap.round;

        final arcOuter = Path()
          ..moveTo(size.width * 0.52, size.height * 1.04)
          ..cubicTo(
            size.width * 0.62,
            size.height * 0.56,
            size.width * 0.84,
            size.height * 0.62,
            size.width * 1.02,
            size.height * 0.16,
          );
        canvas.drawPath(arcOuter, arabesquePaint);

        final arcInner = Path()
          ..moveTo(size.width * 0.60, size.height * 1.04)
          ..cubicTo(
            size.width * 0.70,
            size.height * 0.66,
            size.width * 0.88,
            size.height * 0.70,
            size.width * 1.02,
            size.height * 0.32,
          );
        canvas.drawPath(
          arcInner,
          arabesquePaint..color = secondaryColor.withValues(alpha: 0.15),
        );

        // Pequeno detalhe floral de 5 pétalas sutis
        _drawSubtleFlower(
          canvas,
          center: Offset(size.width * 0.90, size.height * 0.78),
          petalRadius: (size.height * 0.085).clamp(8.0, 16.0),
          color: primaryColor.withValues(alpha: 0.18),
        );
        _drawSubtleFlower(
          canvas,
          center: Offset(size.width * 0.74, size.height * 0.18),
          petalRadius: (size.height * 0.055).clamp(5.5, 10.5),
          color: secondaryColor.withValues(alpha: 0.14),
        );

        // Estrelas/brilhos sutis de 4 pontas + pontinhos de luz
        _drawSparkle(
          canvas,
          center: Offset(size.width * 0.84, size.height * 0.22),
          radius: 9.0,
          color: primaryColor.withValues(alpha: 0.58),
        );
        _drawSparkle(
          canvas,
          center: Offset(size.width * 0.68, size.height * 0.30),
          radius: 6.0,
          color: secondaryColor.withValues(alpha: 0.42),
        );
        _drawSparkle(
          canvas,
          center: Offset(size.width * 0.78, size.height * 0.72),
          radius: 5.5,
          color: primaryColor.withValues(alpha: 0.44),
        );
        _drawSparkle(
          canvas,
          center: Offset(size.width * 0.56, size.height * 0.16),
          radius: 4.5,
          color: primaryColor.withValues(alpha: 0.34),
        );

        final dotPaint = Paint()..color = primaryColor.withValues(alpha: 0.32);
        for (final pt in [
          Offset(size.width * 0.74, size.height * 0.44),
          Offset(size.width * 0.92, size.height * 0.48),
          Offset(size.width * 0.62, size.height * 0.78),
          Offset(size.width * 0.88, size.height * 0.12),
        ]) {
          canvas.drawCircle(pt, 1.8, dotPaint);
        }
    }
  }

  void _drawSparkle(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
  }) {
    final inner = radius * 0.24;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + inner * 0.4,
        center.dy - inner * 0.4,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + inner * 0.4,
        center.dy + inner * 0.4,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - inner * 0.4,
        center.dy + inner * 0.4,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - inner * 0.4,
        center.dy - inner * 0.4,
        center.dx,
        center.dy - radius,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawSubtleFlower(
    Canvas canvas, {
    required Offset center,
    required double petalRadius,
    required Color color,
  }) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (var i = 0; i < 5; i++) {
      final angle = (math.pi * 2 / 5) * i - math.pi / 2;
      final petalCenter = Offset(
        center.dx + math.cos(angle) * petalRadius * 0.72,
        center.dy + math.sin(angle) * petalRadius * 0.72,
      );
      canvas.drawCircle(petalCenter, petalRadius * 0.55, paint);
    }
    canvas.drawCircle(
      center,
      petalRadius * 0.26,
      Paint()..color = color.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant _CampaignShapesPainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.secondaryColor != secondaryColor;
}
