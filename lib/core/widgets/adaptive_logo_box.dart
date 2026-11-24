import 'package:flutter/material.dart';

import '../../features/product_search/presentation/widgets/store_card_visual.dart';
import '../theme/app_colors.dart';

/// Configuração visual calculada para adaptar a logo à moldura arredondada
/// sem deixar faixas brancas artificiais nas bordas superior/inferior.
class AdaptiveLogoPresentation {
  const AdaptiveLogoPresentation({
    required this.fit,
    required this.padding,
    required this.backdropColor,
  });

  final BoxFit fit;
  final EdgeInsets padding;
  final Color backdropColor;
}

/// Moldura reutilizável que adapta o preenchimento, a cor de fundo e o corte
/// da imagem da logo de loja, patrocinador ou fornecedor conforme os pixels reais.
class AdaptiveLogoBox extends StatefulWidget {
  const AdaptiveLogoBox({
    required this.imageUrl,
    this.size = 56,
    this.borderRadius = 10,
    this.fallbackIcon = Icons.storefront_rounded,
    this.fallbackIconSize,
    this.fallbackIconColor,
    this.fallbackBackgroundColor,
    this.borderColor,
    this.borderWidth = 1,
    this.boxShadow,
    this.onTap,
    super.key,
  });

  final String imageUrl;
  final double size;
  final double borderRadius;
  final IconData fallbackIcon;
  final double? fallbackIconSize;
  final Color? fallbackIconColor;
  final Color? fallbackBackgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final List<BoxShadow>? boxShadow;
  final VoidCallback? onTap;

  /// Resolve enquadramento e fundo ideais para a logo dentro de uma moldura.
  static AdaptiveLogoPresentation resolvePresentation({
    required StoreVisualAnalysis? analysis,
    required bool isDark,
    required double boxSize,
  }) {
    final neutralBackdrop = isDark
        ? const Color(0xFF0E3437)
        : const Color(0xFFF4F7F6);

    if (analysis == null) {
      return AdaptiveLogoPresentation(
        fit: BoxFit.cover,
        padding: EdgeInsets.zero,
        backdropColor: neutralBackdrop,
      );
    }

    if (analysis.hasTransparency) {
      final pad = (boxSize * 0.10).clamp(3.0, 6.0);
      final Color bg;
      if (analysis.preferDarkBackdrop) {
        bg = const Color(0xFF0E3437);
      } else if (analysis.needsLightBackdrop) {
        bg = const Color(0xFFF4F7F6);
      } else {
        bg = neutralBackdrop;
      }
      return AdaptiveLogoPresentation(
        fit: BoxFit.contain,
        padding: EdgeInsets.all(pad),
        backdropColor: bg,
      );
    }

    final ratio = analysis.aspectRatio;
    final bool canCover =
        (ratio >= 0.82 && ratio <= 1.22) ||
        (ratio > 1.22 && analysis.hasSafeHorizontalTrim && ratio <= 2.4) ||
        (ratio < 0.82 && analysis.hasSafeVerticalTrim && ratio >= 0.42) ||
        (analysis.kind == StoreVisualKind.photo &&
            ratio >= 0.55 &&
            ratio <= 1.9);

    return AdaptiveLogoPresentation(
      fit: canCover ? BoxFit.cover : BoxFit.contain,
      padding: EdgeInsets.zero,
      backdropColor:
          analysis.edgeColor ?? analysis.backdropColor ?? neutralBackdrop,
    );
  }

  @override
  State<AdaptiveLogoBox> createState() => _AdaptiveLogoBoxState();
}

class _AdaptiveLogoBoxState extends State<AdaptiveLogoBox> {
  StoreVisualAnalysis? _analysis;
  String _activeUrl = '';

  @override
  void initState() {
    super.initState();
    _syncAnalysis();
  }

  @override
  void didUpdateWidget(covariant AdaptiveLogoBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl.trim() != widget.imageUrl.trim()) {
      _syncAnalysis();
    }
  }

  void _syncAnalysis() {
    final trimmed = widget.imageUrl.trim();
    _activeUrl = trimmed;
    _analysis = trimmed.isEmpty
        ? const StoreVisualAnalysis(kind: StoreVisualKind.none)
        : StoreImageClassifier.cachedPixelAnalysis(trimmed);

    if (trimmed.isNotEmpty && _analysis == null) {
      StoreImageClassifier.probeNetworkImage(trimmed).then((analysis) {
        if (!mounted || analysis == null || _activeUrl != trimmed) return;
        setState(() => _analysis = analysis);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trimmed = widget.imageUrl.trim();
    final hasUrl = trimmed.isNotEmpty;
    final radius = BorderRadius.circular(widget.borderRadius);
    final iconSize =
        widget.fallbackIconSize ?? (widget.size * 0.46).clamp(18.0, 32.0);
    final iconColor =
        widget.fallbackIconColor ??
        (isDark ? const Color(0xFF00E699) : AppColors.primaryGreen);
    final fallbackBg =
        widget.fallbackBackgroundColor ??
        (isDark ? const Color(0xFF0F3D3F) : const Color(0xFFEAF7F1));

    final fallback = SizedBox.expand(
      child: ColoredBox(
        color: fallbackBg,
        child: Center(
          child: Icon(
            widget.fallbackIcon,
            color: iconColor,
            size: iconSize,
          ),
        ),
      ),
    );

    final presentation = hasUrl
        ? AdaptiveLogoBox.resolvePresentation(
            analysis: _analysis,
            isDark: isDark,
            boxSize: widget.size,
          )
        : AdaptiveLogoPresentation(
            fit: BoxFit.contain,
            padding: EdgeInsets.zero,
            backdropColor: fallbackBg,
          );

    final box = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: presentation.backdropColor,
        borderRadius: radius,
        boxShadow: widget.boxShadow,
      ),
      foregroundDecoration: widget.borderColor != null
          ? BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: widget.borderColor!,
                width: widget.borderWidth,
              ),
            )
          : null,
      child: ClipRRect(
        borderRadius: radius,
        child: hasUrl
            ? Padding(
                padding: presentation.padding,
                child: Image.network(
                  trimmed,
                  fit: presentation.fit,
                  alignment: Alignment.center,
                  errorBuilder: (_, _, _) => fallback,
                ),
              )
            : fallback,
      ),
    );

    if (widget.onTap == null) return box;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: radius,
        child: box,
      ),
    );
  }
}
