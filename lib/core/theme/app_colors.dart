import 'package:flutter/material.dart';

/// Catálogo central de cores da marca eTem (claro e escuro).
///
/// Para cores semânticas que alternam automaticamente entre modo claro e escuro,
/// utilize `context.etemColors` (ou `EtemThemeColors.of(context)`).
abstract final class AppColors {
  // Cores Principais da Marca eTem
  static const primaryGreen = Color(0xFF15B976);
  static const neonGreen = Color(0xFF00E699);
  static const darkTeal = Color(0xFF073B3A);
  static const darkPetrol = Color(0xFF073B3A); // Alias de compatibilidade
  static const darkTealLight = Color(0xFF0F766E);
  static const turquoise = Color(0xFF2DD4BF);
  static const softMint = Color(0xFFE6FAF3);
  static const mintBorder = Color(0xFFCFF5E7);

  // Fundo e Superfícies (Tema Claro)
  static const iceBackground = Color(0xFFF9FBFB);
  static const lightSheetBg = Color(0xFFF6F9F8);
  static const lightBgTop = Color(0xFFF4FBF8);
  static const lightBgGlow = Color(0xFFDDF7EC);
  static const white = Color(0xFFFFFFFF);
  static const slateLight = Color(0xFFF3F6F9);
  static const slateCard = Color(0xFFF3F8F6);
  static const lightSubtle = Color(0xFFF1F6F5);
  static const lightSurfaceAlt = Color(0xFFE7F2EE);
  static const lightBorder = Color(0xFFE2E8F0);
  static const lightDivider = Color(0xFFF1F5F9);
  static const lightSoftGreen = Color(0xFFE6F7F0);

  // Fundo e Superfícies (Tema Escuro)
  static const darkBg = Color(0xFF051F20);
  static const darkBgTop = Color(0xFF062526);
  static const darkBgDeep = Color(0xFF04191A);
  static const darkHeaderBg = Color(0xFF082426);
  static const darkSurface = Color(0xFF0C2E31);
  static const darkSurfaceAlt = Color(0xFF092427);
  static const darkSubtle = Color(0xFF072325);
  static const darkBgGlow = Color(0xFF0C3437);
  static const darkBorder = Color(0xFF1A4548);
  static const darkDivider = Color(0xFF164044);
  static const darkSoftGreen = Color(0xFF0E3936);
  static const darkChipSelected = Color(0xFF124640);
  static const darkOnPrimary = Color(0xFF042220);

  // Urgência e Destaque
  static const coral = Color(0xFFFF4D8D);
  static const orange = Color(0xFFFF7A45);

  // Textos e Metadados (Tema Claro e Escuro)
  static const textDark = Color(0xFF0F172A);
  static const textBodyLight = Color(0xFF334155);
  static const textMuted = Color(0xFF64748B);
  static const textSlate = Color(0xFF94A3B8);
  static const darkTextPrimary = Color(0xFFF1F8F7);
  static const darkTextBody = Color(0xFFD8E9E7);
  static const darkTextMuted = Color(0xFF9AB5B5);

  // Sombras
  static const diffuseShadow = Color(0x14073B3A); // rgba(7, 59, 58, 0.08)
  static const lightShadow = Color(0x0D073B3A);
  static const darkShadow = Color(0x3D000000);
  static const emeraldGlow = Color(0x7315B976);
}

/// Tokens semânticos globais do eTem (claro e escuro) registrados no `ThemeData`
/// via `ThemeExtension`, eliminando paletas duplicadas por tela.
@immutable
class EtemThemeColors extends ThemeExtension<EtemThemeColors> {
  const EtemThemeColors({
    required this.isDark,
    required this.background,
    required this.backgroundTop,
    required this.backgroundBottom,
    required this.backgroundGlow,
    required this.headerBg,
    required this.surface,
    required this.surfaceAlt,
    required this.subtle,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textBody,
    required this.textMuted,
    required this.brandGreen,
    required this.brandGreenText,
    required this.accentSoft,
    required this.chipSelectedBg,
    required this.onPrimary,
    required this.shadowColor,
  });

  final bool isDark;
  final Color background;
  final Color backgroundTop;
  final Color backgroundBottom;
  final Color backgroundGlow;
  final Color headerBg;
  final Color surface;
  final Color surfaceAlt;
  final Color subtle;
  final Color border;
  final Color divider;
  final Color textPrimary;
  final Color textBody;
  final Color textMuted;
  final Color brandGreen;
  final Color brandGreenText;
  final Color accentSoft;
  final Color chipSelectedBg;
  final Color onPrimary;
  final Color shadowColor;

  /// Preenchimento suave para campos de formulário e botões secundários.
  Color get inputFill => isDark ? surface : subtle;

  static const EtemThemeColors light = EtemThemeColors(
    isDark: false,
    background: AppColors.lightSheetBg,
    backgroundTop: AppColors.lightBgTop,
    backgroundBottom: AppColors.white,
    backgroundGlow: AppColors.lightBgGlow,
    headerBg: AppColors.white,
    surface: AppColors.white,
    surfaceAlt: AppColors.lightSurfaceAlt,
    subtle: AppColors.lightSubtle,
    border: AppColors.lightBorder,
    divider: AppColors.lightDivider,
    textPrimary: AppColors.darkTeal,
    textBody: AppColors.textDark,
    textMuted: AppColors.textMuted,
    brandGreen: AppColors.primaryGreen,
    brandGreenText: AppColors.primaryGreen,
    accentSoft: AppColors.lightSoftGreen,
    chipSelectedBg: AppColors.lightSoftGreen,
    onPrimary: AppColors.white,
    shadowColor: AppColors.lightShadow,
  );

  static const EtemThemeColors dark = EtemThemeColors(
    isDark: true,
    background: AppColors.darkBg,
    backgroundTop: AppColors.darkBgTop,
    backgroundBottom: AppColors.darkBgDeep,
    backgroundGlow: AppColors.darkBgGlow,
    headerBg: AppColors.darkHeaderBg,
    surface: AppColors.darkSurface,
    surfaceAlt: AppColors.darkSurfaceAlt,
    subtle: AppColors.darkSubtle,
    border: AppColors.darkBorder,
    divider: AppColors.darkDivider,
    textPrimary: AppColors.darkTextPrimary,
    textBody: AppColors.darkTextBody,
    textMuted: AppColors.darkTextMuted,
    brandGreen: AppColors.neonGreen,
    brandGreenText: AppColors.neonGreen,
    accentSoft: AppColors.darkSoftGreen,
    chipSelectedBg: AppColors.darkChipSelected,
    onPrimary: AppColors.darkOnPrimary,
    shadowColor: AppColors.darkShadow,
  );

  static EtemThemeColors fromBrightness(bool isDark) => isDark ? dark : light;

  static EtemThemeColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<EtemThemeColors>() ??
        fromBrightness(theme.brightness == Brightness.dark);
  }

  @override
  EtemThemeColors copyWith({
    bool? isDark,
    Color? background,
    Color? backgroundTop,
    Color? backgroundBottom,
    Color? backgroundGlow,
    Color? headerBg,
    Color? surface,
    Color? surfaceAlt,
    Color? subtle,
    Color? border,
    Color? divider,
    Color? textPrimary,
    Color? textBody,
    Color? textMuted,
    Color? brandGreen,
    Color? brandGreenText,
    Color? accentSoft,
    Color? chipSelectedBg,
    Color? onPrimary,
    Color? shadowColor,
  }) {
    return EtemThemeColors(
      isDark: isDark ?? this.isDark,
      background: background ?? this.background,
      backgroundTop: backgroundTop ?? this.backgroundTop,
      backgroundBottom: backgroundBottom ?? this.backgroundBottom,
      backgroundGlow: backgroundGlow ?? this.backgroundGlow,
      headerBg: headerBg ?? this.headerBg,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      subtle: subtle ?? this.subtle,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      textPrimary: textPrimary ?? this.textPrimary,
      textBody: textBody ?? this.textBody,
      textMuted: textMuted ?? this.textMuted,
      brandGreen: brandGreen ?? this.brandGreen,
      brandGreenText: brandGreenText ?? this.brandGreenText,
      accentSoft: accentSoft ?? this.accentSoft,
      chipSelectedBg: chipSelectedBg ?? this.chipSelectedBg,
      onPrimary: onPrimary ?? this.onPrimary,
      shadowColor: shadowColor ?? this.shadowColor,
    );
  }

  @override
  EtemThemeColors lerp(ThemeExtension<EtemThemeColors>? other, double t) {
    if (other is! EtemThemeColors) return this;
    return EtemThemeColors(
      isDark: t < 0.5 ? isDark : other.isDark,
      background: Color.lerp(background, other.background, t)!,
      backgroundTop: Color.lerp(backgroundTop, other.backgroundTop, t)!,
      backgroundBottom: Color.lerp(
        backgroundBottom,
        other.backgroundBottom,
        t,
      )!,
      backgroundGlow: Color.lerp(backgroundGlow, other.backgroundGlow, t)!,
      headerBg: Color.lerp(headerBg, other.headerBg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      subtle: Color.lerp(subtle, other.subtle, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textBody: Color.lerp(textBody, other.textBody, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      brandGreen: Color.lerp(brandGreen, other.brandGreen, t)!,
      brandGreenText: Color.lerp(brandGreenText, other.brandGreenText, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      chipSelectedBg: Color.lerp(chipSelectedBg, other.chipSelectedBg, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
    );
  }
}

extension EtemThemeContext on BuildContext {
  EtemThemeColors get etemColors => EtemThemeColors.of(this);
}
