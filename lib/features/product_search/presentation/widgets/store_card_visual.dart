import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/store_profile.dart';

enum StoreVisualKind { photo, logo, none }

class StoreVisualAnalysis {
  const StoreVisualAnalysis({
    required this.kind,
    this.backdropColor,
    this.preferDarkBackdrop = false,
    this.needsLightBackdrop = false,
    this.hasTransparency = false,
    this.edgeColor,
    this.aspectRatio = 1.0,
    this.hasSafeHorizontalTrim = false,
    this.hasSafeVerticalTrim = false,
  });

  final StoreVisualKind kind;
  final Color? backdropColor;
  final bool preferDarkBackdrop;
  final bool needsLightBackdrop;
  final bool hasTransparency;
  final Color? edgeColor;
  final double aspectRatio;
  final bool hasSafeHorizontalTrim;
  final bool hasSafeVerticalTrim;
}

/// Classificador híbrido para distinguir fotografias de estabelecimentos
/// de logotipos/marcas comerciais, garantindo enquadramento sem cortes.
class StoreImageClassifier {
  StoreImageClassifier._();

  static const int _sampleSize = 48;
  static const int _maxCacheEntries = 240;
  static final LinkedHashMap<String, StoreVisualAnalysis> _cache =
      LinkedHashMap<String, StoreVisualAnalysis>();
  static final Map<String, Future<StoreVisualAnalysis?>> _inFlight = {};

  static const _logoTokens = <String>[
    'logo',
    'logotipo',
    'brand',
    'marca',
    'emblema',
    'simbolo',
    'wordmark',
    'monogram',
    'identidade',
    'clearbit.com',
    'ui-avatars.com',
    '/logos/',
  ];

  static const _photoTokens = <String>[
    'fachada',
    'storefront',
    'interior',
    'vitrine',
    'loja-foto',
    'images.unsplash.com/photo-',
  ];

  /// Retorna a análise de pixels em cache (se já inspecionada).
  static StoreVisualAnalysis? cachedPixelAnalysis(String url) =>
      _cache[url.trim()];

  /// Classificação síncrona imediata a partir dos metadados explícitos e URL.
  /// Retorna `null` quando a URL é ambígua e precisa de inspeção dos pixels.
  static StoreVisualAnalysis? classifyUrlSync(
    String url, {
    String explicitKind = 'auto',
  }) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) {
      return const StoreVisualAnalysis(kind: StoreVisualKind.none);
    }

    final normalizedKind = explicitKind.trim().toLowerCase();
    if (normalizedKind == 'logo') {
      return const StoreVisualAnalysis(kind: StoreVisualKind.logo);
    }
    if (normalizedKind == 'photo') {
      return const StoreVisualAnalysis(kind: StoreVisualKind.photo);
    }

    final cached = _cache[trimmed];
    if (cached != null) return cached;

    final lower = trimmed.toLowerCase();
    final pathOnly = Uri.tryParse(lower)?.path ?? lower;

    if (pathOnly.endsWith('.svg') || lower.contains('image/svg+xml')) {
      return const StoreVisualAnalysis(kind: StoreVisualKind.logo);
    }

    for (final token in _logoTokens) {
      if (lower.contains(token)) {
        return const StoreVisualAnalysis(kind: StoreVisualKind.logo);
      }
    }

    for (final token in _photoTokens) {
      if (lower.contains(token)) {
        return const StoreVisualAnalysis(kind: StoreVisualKind.photo);
      }
    }

    return null;
  }

  /// Analisa os bytes RGBA crus (`width * height * 4`) para determinar se a imagem
  /// é um logotipo (fundo transparente ou moldura sólida uniforme) ou uma foto,
  /// extraindo também cor de borda, proporção e margens seguras para enquadramento.
  static StoreVisualAnalysis analyzeRgba(
    Uint8List rgbaBytes,
    int width,
    int height, {
    double? naturalAspectRatio,
  }) {
    final aspectRatio =
        (naturalAspectRatio != null && naturalAspectRatio > 0)
            ? naturalAspectRatio
            : (height > 0 ? width / height : 1.0);

    if (width < 4 || height < 4 || rgbaBytes.length < width * height * 4) {
      return StoreVisualAnalysis(
        kind: StoreVisualKind.photo,
        aspectRatio: aspectRatio,
      );
    }

    final totalPixels = width * height;
    var transparentCount = 0;
    var opaqueLumSum = 0.0;
    var opaqueCount = 0;

    int offset(int x, int y) => ((y * width) + x) * 4;

    // Contagem de transparência + luminância média dos pixels opacos.
    final quantizedBuckets = <int, int>{};
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final i = offset(x, y);
        final r = rgbaBytes[i];
        final g = rgbaBytes[i + 1];
        final b = rgbaBytes[i + 2];
        final a = rgbaBytes[i + 3];

        if (a < 235) {
          transparentCount++;
        }
        if (a >= 200) {
          opaqueCount++;
          opaqueLumSum += 0.299 * r + 0.587 * g + 0.114 * b;
          final bucket = ((r >> 4) << 8) | ((g >> 4) << 4) | (b >> 4);
          quantizedBuckets[bucket] = (quantizedBuckets[bucket] ?? 0) + 1;
        }
      }
    }

    if (transparentCount / totalPixels >= 0.04) {
      final avgLum = opaqueCount > 0 ? opaqueLumSum / opaqueCount : 0.0;
      return StoreVisualAnalysis(
        kind: StoreVisualKind.logo,
        hasTransparency: true,
        preferDarkBackdrop: opaqueCount > 0 && avgLum >= 195,
        needsLightBackdrop: opaqueCount > 0 && avgLum < 85,
        aspectRatio: aspectRatio,
      );
    }

    bool closeColor(
      (int, int, int) a,
      (int, int, int) b,
      int maxChannelDelta,
    ) {
      return (a.$1 - b.$1).abs() <= maxChannelDelta &&
          (a.$2 - b.$2).abs() <= maxChannelDelta &&
          (a.$3 - b.$3).abs() <= maxChannelDelta;
    }

    (int, int, int) rgbAt(int x, int y) {
      final i = offset(x, y);
      return (rgbaBytes[i], rgbaBytes[i + 1], rgbaBytes[i + 2]);
    }

    // Amostra dos 4 cantos (com 1 px de recuo para evitar artefato de borda).
    final cornerColors = [
      rgbAt(1, 1),
      rgbAt(width - 2, 1),
      rgbAt(1, height - 2),
      rgbAt(width - 2, height - 2),
    ];

    // Escolhe o canto com mais cantos irmãos semelhantes.
    var bestCorner = cornerColors.first;
    var bestCornerMatches = 0;
    for (final candidate in cornerColors) {
      final count = cornerColors
          .where((other) => closeColor(candidate, other, 30))
          .length;
      if (count > bestCornerMatches) {
        bestCornerMatches = count;
        bestCorner = candidate;
      }
    }

    // Amostra média do perímetro completo para adaptar a moldura à cor real de borda.
    var perimR = 0;
    var perimG = 0;
    var perimB = 0;
    var perimCount = 0;
    for (var x = 1; x < width - 1; x++) {
      final top = rgbAt(x, 1);
      final bot = rgbAt(x, height - 2);
      perimR += top.$1 + bot.$1;
      perimG += top.$2 + bot.$2;
      perimB += top.$3 + bot.$3;
      perimCount += 2;
    }
    for (var y = 1; y < height - 1; y++) {
      final left = rgbAt(1, y);
      final right = rgbAt(width - 2, y);
      perimR += left.$1 + right.$1;
      perimG += left.$2 + right.$2;
      perimB += left.$3 + right.$3;
      perimCount += 2;
    }
    final avgR = perimCount > 0 ? (perimR / perimCount).round() : bestCorner.$1;
    final avgG = perimCount > 0 ? (perimG / perimCount).round() : bestCorner.$2;
    final avgB = perimCount > 0 ? (perimB / perimCount).round() : bestCorner.$3;
    final sampledEdgeColor = (avgR >= 236 && avgG >= 236 && avgB >= 236)
        ? Colors.white
        : Color.fromARGB(255, avgR, avgG, avgB);

    // Verifica se as faixas externas laterais/verticais contêm apenas fundo uniforme
    // (permite preechimento integral via BoxFit.cover sem cortar texto/símbolo).
    final stripW = (width * 0.14).round().clamp(1, 8);
    var leftStripOk = 0;
    var rightStripOk = 0;
    final horizStripSamples = (height - 2) * stripW;
    for (var y = 1; y < height - 1; y++) {
      final leftEdge = rgbAt(1, y);
      final rightEdge = rgbAt(width - 2, y);
      for (var dx = 0; dx < stripW; dx++) {
        if (closeColor(rgbAt(1 + dx, y), leftEdge, 42)) leftStripOk++;
        if (closeColor(rgbAt(width - 2 - dx, y), rightEdge, 42)) rightStripOk++;
      }
    }
    final hasSafeHorizontalTrim = horizStripSamples > 0 &&
        (leftStripOk / horizStripSamples) >= 0.86 &&
        (rightStripOk / horizStripSamples) >= 0.86;

    final stripH = (height * 0.14).round().clamp(1, 8);
    var topStripOk = 0;
    var bottomStripOk = 0;
    final vertStripSamples = (width - 2) * stripH;
    for (var x = 1; x < width - 1; x++) {
      final topEdge = rgbAt(x, 1);
      final botEdge = rgbAt(x, height - 2);
      for (var dy = 0; dy < stripH; dy++) {
        if (closeColor(rgbAt(x, 1 + dy), topEdge, 42)) topStripOk++;
        if (closeColor(rgbAt(x, height - 2 - dy), botEdge, 42)) bottomStripOk++;
      }
    }
    final hasSafeVerticalTrim = vertStripSamples > 0 &&
        (topStripOk / vertStripSamples) >= 0.86 &&
        (bottomStripOk / vertStripSamples) >= 0.86;

    if (bestCornerMatches < 3) {
      return StoreVisualAnalysis(
        kind: StoreVisualKind.photo,
        edgeColor: sampledEdgeColor,
        aspectRatio: aspectRatio,
        hasSafeHorizontalTrim: hasSafeHorizontalTrim,
        hasSafeVerticalTrim: hasSafeVerticalTrim,
      );
    }

    var topMatches = 0;
    var bottomMatches = 0;
    var leftMatches = 0;
    var rightMatches = 0;

    for (var x = 1; x < width - 1; x++) {
      if (closeColor(rgbAt(x, 1), bestCorner, 28)) topMatches++;
      if (closeColor(rgbAt(x, height - 2), bestCorner, 28)) bottomMatches++;
    }

    for (var y = 1; y < height - 1; y++) {
      if (closeColor(rgbAt(1, y), bestCorner, 28)) leftMatches++;
      if (closeColor(rgbAt(width - 2, y), bestCorner, 28)) rightMatches++;
    }

    final horizDenom = (width - 2).clamp(1, width);
    final vertDenom = (height - 2).clamp(1, height);
    final topRatio = topMatches / horizDenom;
    final bottomRatio = bottomMatches / horizDenom;
    final leftRatio = leftMatches / vertDenom;
    final rightRatio = rightMatches / vertDenom;
    final perimeterRatio =
        (topMatches + bottomMatches + leftMatches + rightMatches) /
        ((horizDenom * 2) + (vertDenom * 2));

    var contrastInterior = 0;
    for (var y = 2; y < height - 2; y++) {
      for (var x = 2; x < width - 2; x++) {
        if (!closeColor(rgbAt(x, y), bestCorner, 36)) {
          contrastInterior++;
        }
      }
    }
    final interiorTotal = ((width - 4) * (height - 4)).clamp(1, totalPixels);
    final interiorContrastRatio = contrastInterior / interiorTotal;

    final sortedCounts = quantizedBuckets.values.toList()
      ..sort((a, b) => b.compareTo(a));
    final top12Sum = sortedCounts.take(12).fold<int>(0, (sum, c) => sum + c);
    final dominant12Coverage = opaqueCount > 0 ? top12Sum / opaqueCount : 0.0;

    final symmetricBorders =
        (topRatio >= 0.62 && bottomRatio >= 0.62) ||
        (leftRatio >= 0.62 && rightRatio >= 0.62);
    final relaxedSymmetricBorders =
        (topRatio >= 0.50 && bottomRatio >= 0.50) ||
        (leftRatio >= 0.50 && rightRatio >= 0.50);

    final isSolidLogo =
        (perimeterRatio >= 0.68 &&
            symmetricBorders &&
            interiorContrastRatio >= 0.02) ||
        (perimeterRatio >= 0.52 &&
            relaxedSymmetricBorders &&
            dominant12Coverage >= 0.86 &&
            interiorContrastRatio >= 0.03);

    if (!isSolidLogo) {
      return StoreVisualAnalysis(
        kind: StoreVisualKind.photo,
        edgeColor: sampledEdgeColor,
        aspectRatio: aspectRatio,
        hasSafeHorizontalTrim: hasSafeHorizontalTrim,
        hasSafeVerticalTrim: hasSafeVerticalTrim,
      );
    }

    final isNearWhite =
        bestCorner.$1 >= 236 && bestCorner.$2 >= 236 && bestCorner.$3 >= 236;
    final backdrop = isNearWhite
        ? Colors.white
        : Color.fromARGB(255, bestCorner.$1, bestCorner.$2, bestCorner.$3);

    return StoreVisualAnalysis(
      kind: StoreVisualKind.logo,
      backdropColor: backdrop,
      edgeColor: backdrop,
      aspectRatio: aspectRatio,
      hasSafeHorizontalTrim: hasSafeHorizontalTrim,
      hasSafeVerticalTrim: hasSafeVerticalTrim,
    );
  }

  /// Redimensiona um `ui.Image` para 48×48 e classifica pelos pixels reais.
  static Future<StoreVisualAnalysis> analyzeUiImage(ui.Image source) async {
    ui.Picture? picture;
    ui.Image? sampled;
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final srcRect = Rect.fromLTWH(
        0,
        0,
        source.width.toDouble(),
        source.height.toDouble(),
      );
      final dstRect = Rect.fromLTWH(
        0,
        0,
        _sampleSize.toDouble(),
        _sampleSize.toDouble(),
      );
      canvas.drawImageRect(source, srcRect, dstRect, Paint());
      picture = recorder.endRecording();
      sampled = await picture.toImage(_sampleSize, _sampleSize);
      final data = await sampled.toByteData(format: ui.ImageByteFormat.rawRgba);
      final naturalRatio = source.height > 0
          ? source.width / source.height
          : 1.0;
      if (data == null) {
        return StoreVisualAnalysis(
          kind: StoreVisualKind.photo,
          aspectRatio: naturalRatio,
        );
      }
      return analyzeRgba(
        data.buffer.asUint8List(),
        _sampleSize,
        _sampleSize,
        naturalAspectRatio: naturalRatio,
      );
    } catch (_) {
      return const StoreVisualAnalysis(kind: StoreVisualKind.photo);
    } finally {
      sampled?.dispose();
      picture?.dispose();
    }
  }

  /// Resolve e armazena em cache a classificação de uma URL de rede.
  static Future<StoreVisualAnalysis?> probeNetworkImage(
    String url, {
    ImageConfiguration configuration = ImageConfiguration.empty,
  }) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return Future.value(null);
    final cached = _cache[trimmed];
    if (cached != null) return Future.value(cached);
    final existing = _inFlight[trimmed];
    if (existing != null) return existing;

    final completer = Completer<StoreVisualAnalysis?>();
    _inFlight[trimmed] = completer.future;

    final provider = NetworkImage(trimmed);
    final stream = provider.resolve(configuration);
    late ImageStreamListener listener;
    listener = ImageStreamListener(
      (imageInfo, _) async {
        stream.removeListener(listener);
        try {
          final analysis = await analyzeUiImage(imageInfo.image);
          _storeCache(trimmed, analysis);
          if (!completer.isCompleted) completer.complete(analysis);
        } catch (_) {
          if (!completer.isCompleted) completer.complete(null);
        } finally {
          _inFlight.remove(trimmed);
        }
      },
      onError: (_, _) {
        stream.removeListener(listener);
        _inFlight.remove(trimmed);
        if (!completer.isCompleted) completer.complete(null);
      },
    );
    stream.addListener(listener);
    return completer.future;
  }

  static void _storeCache(String url, StoreVisualAnalysis analysis) {
    if (_cache.length >= _maxCacheEntries) {
      _cache.remove(_cache.keys.first);
    }
    _cache[url] = analysis;
  }
}

/// Exibe a imagem da loja respeitando a natureza visual do ativo:
/// - **Fotografia da fachada/loja**: preenchimento integral (`BoxFit.cover`).
/// - **Logotipo da empresa**: centralizado, proporção intacta (`BoxFit.contain`),
///   tamanho contido, folga ao redor e fundo neutro/branco discreto.
/// - **Ausente / falha**: placeholder elegante com ícone de loja.
class StoreCardVisual extends StatefulWidget {
  const StoreCardVisual({
    required this.store,
    this.compact = false,
    this.maxLogoFraction = 0.72,
    this.logoPadding,
    this.placeholderIconSize = 28,
    super.key,
  });

  final StoreProfile store;
  final bool compact;
  final double maxLogoFraction;
  final EdgeInsetsGeometry? logoPadding;
  final double placeholderIconSize;

  @override
  State<StoreCardVisual> createState() => _StoreCardVisualState();
}

class _StoreCardVisualState extends State<StoreCardVisual> {
  StoreVisualAnalysis? _resolvedAnalysis;
  String _activeUrl = '';

  String get _effectiveUrl {
    final cover = widget.store.coverPhotoUrl.trim();
    if (cover.isNotEmpty) return cover;
    return widget.store.logoUrl.trim();
  }

  String get _effectiveExplicitKind {
    if (widget.store.coverPhotoUrl.trim().isNotEmpty) return 'photo';
    return widget.store.imageKind;
  }

  @override
  void initState() {
    super.initState();
    _syncAnalysis();
  }

  @override
  void didUpdateWidget(covariant StoreCardVisual oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store.coverPhotoUrl != widget.store.coverPhotoUrl ||
        oldWidget.store.logoUrl != widget.store.logoUrl ||
        oldWidget.store.imageKind != widget.store.imageKind) {
      _syncAnalysis();
    }
  }

  void _syncAnalysis() {
    final url = _effectiveUrl;
    _activeUrl = url;
    final explicit = _effectiveExplicitKind.trim().toLowerCase();
    final pixelCached = url.isEmpty
        ? null
        : StoreImageClassifier.cachedPixelAnalysis(url);

    if (pixelCached != null) {
      _resolvedAnalysis = _applyExplicitKind(pixelCached, explicit);
      return;
    }

    _resolvedAnalysis = StoreImageClassifier.classifyUrlSync(
      url,
      explicitKind: _effectiveExplicitKind,
    );

    if (url.isNotEmpty) {
      StoreImageClassifier.probeNetworkImage(url).then((analysis) {
        if (!mounted || analysis == null || _activeUrl != url) return;
        setState(
          () => _resolvedAnalysis = _applyExplicitKind(analysis, explicit),
        );
      });
    }
  }

  StoreVisualAnalysis _applyExplicitKind(
    StoreVisualAnalysis pixelAnalysis,
    String explicit,
  ) {
    final forcedKind = explicit == 'logo'
        ? StoreVisualKind.logo
        : (explicit == 'photo' ? StoreVisualKind.photo : pixelAnalysis.kind);
    return StoreVisualAnalysis(
      kind: forcedKind,
      backdropColor: pixelAnalysis.backdropColor ?? pixelAnalysis.edgeColor,
      preferDarkBackdrop: pixelAnalysis.preferDarkBackdrop,
      needsLightBackdrop: pixelAnalysis.needsLightBackdrop,
      hasTransparency: pixelAnalysis.hasTransparency,
      edgeColor: pixelAnalysis.edgeColor,
      aspectRatio: pixelAnalysis.aspectRatio,
      hasSafeHorizontalTrim: pixelAnalysis.hasSafeHorizontalTrim,
      hasSafeVerticalTrim: pixelAnalysis.hasSafeVerticalTrim,
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = _effectiveUrl;
    if (url.isEmpty) {
      return StorePlaceholderVisual(
        store: widget.store,
        iconSize: widget.placeholderIconSize,
      );
    }

    final analysis =
        _resolvedAnalysis ??
        const StoreVisualAnalysis(kind: StoreVisualKind.photo);

    if (analysis.kind == StoreVisualKind.logo) {
      return _buildLogoPresentation(context, url, analysis);
    }

    return Image.network(
      url,
      fit: BoxFit.cover,
      alignment: Alignment.center,
      errorBuilder: (_, _, _) => StorePlaceholderVisual(
        store: widget.store,
        iconSize: widget.placeholderIconSize,
      ),
    );
  }

  Widget _buildLogoPresentation(
    BuildContext context,
    String url,
    StoreVisualAnalysis analysis,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultLightBackdrop = const Color(0xFFF8FAFC);
    final defaultDarkLogoCanvas = const Color(0xFFF4F7F6);
    final backdropColor = analysis.preferDarkBackdrop
        ? const Color(0xFF0E3437)
        : (analysis.backdropColor ??
              (isDark ? defaultDarkLogoCanvas : defaultLightBackdrop));
    final dividerColor = isDark
        ? const Color(0xFF174549)
        : const Color(0xFFE5ECE9);

    final padding =
        widget.logoPadding ??
        EdgeInsets.symmetric(
          horizontal: widget.compact ? 8 : 18,
          vertical: widget.compact ? 8 : 14,
        );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: backdropColor,
        border: widget.compact
            ? Border.all(color: dividerColor)
            : Border(bottom: BorderSide(color: dividerColor)),
      ),
      child: Padding(
        padding: padding,
        child: Center(
          child: FractionallySizedBox(
            widthFactor: widget.maxLogoFraction,
            heightFactor: widget.compact ? 0.88 : 0.84,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: widget.compact ? 48 : 136,
                maxHeight: widget.compact ? 48 : 70,
              ),
              child: Image.network(
                url,
                fit: BoxFit.contain,
                alignment: Alignment.center,
                errorBuilder: (_, _, _) => StorePlaceholderVisual(
                  store: widget.store,
                  iconSize: widget.placeholderIconSize,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Placeholder elegante com ícone de loja quando não há imagem ou logo.
class StorePlaceholderVisual extends StatelessWidget {
  const StorePlaceholderVisual({
    required this.store,
    this.iconSize = 28,
    super.key,
  });

  final StoreProfile store;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradientColors = isDark
        ? const [Color(0xFF0D3A3C), Color(0xFF082628)]
        : const [Color(0xFFE9F8F2), Color(0xFFD6EFE5)];
    final badgeColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.white.withValues(alpha: 0.86);
    final ringColor = isDark
        ? const Color(0xFF00E699).withValues(alpha: 0.28)
        : AppColors.primaryGreen.withValues(alpha: 0.22);
    final iconColor = isDark ? const Color(0xFF00E699) : AppColors.darkTeal;
    final badgeDiameter = (iconSize * 1.85).clamp(38.0, 56.0);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
      ),
      child: Center(
        child: Container(
          width: badgeDiameter,
          height: badgeDiameter,
          decoration: BoxDecoration(
            color: badgeColor,
            shape: BoxShape.circle,
            border: Border.all(color: ringColor, width: 1.4),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12073B3A),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.storefront_rounded,
            size: iconSize,
            color: iconColor,
          ),
        ),
      ),
    );
  }
}
