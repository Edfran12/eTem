import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../product_search/presentation/widgets/store_profile_sections.dart';
import '../../domain/entities/supplier.dart';

/// Card de vídeo do fornecedor com suporte misto:
/// - Player integrado (`video_player`) para MP4/Cloudinary
/// - Miniatura + abertura externa (`url_launcher`) para YouTube, Reels, etc.
class SupplierVideoPlayerCard extends StatefulWidget {
  const SupplierVideoPlayerCard({
    required this.video,
    required this.tokens,
    this.urlLauncher,
    this.isFeatured = false,
    super.key,
  });

  final SupplierVideo video;
  final StoreThemeTokens tokens;
  final Future<bool> Function(Uri uri)? urlLauncher;
  final bool isFeatured;

  @override
  State<SupplierVideoPlayerCard> createState() =>
      _SupplierVideoPlayerCardState();
}

class _SupplierVideoPlayerCardState extends State<SupplierVideoPlayerCard> {
  VideoPlayerController? _controller;
  bool _initializing = false;
  bool _isPlaying = false;
  bool _isMuted = false;
  bool _playerFailed = false;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _launchExternal() async {
    final uri = Uri.tryParse(widget.video.videoUrl.trim());
    if (uri == null || !uri.hasScheme) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Link de vídeo inválido ou indisponível.'),
        ),
      );
      return;
    }

    final launcher = widget.urlLauncher;
    var ok = false;
    if (launcher != null) {
      ok = await launcher(uri);
    } else {
      try {
        ok =
            await launchUrl(uri, mode: LaunchMode.externalApplication) ||
            await launchUrl(uri, mode: LaunchMode.platformDefault);
      } catch (_) {
        ok = false;
      }
    }

    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível abrir o vídeo neste dispositivo.'),
        ),
      );
    }
  }

  Future<void> _startNativePlayer() async {
    if (_initializing) return;
    if (_controller != null && _controller!.value.isInitialized) {
      await _togglePlayPause();
      return;
    }
    final url = widget.video.videoUrl.trim();
    if (url.isEmpty) return;

    setState(() {
      _initializing = true;
      _playerFailed = false;
    });

    VideoPlayerController? created;
    try {
      created = VideoPlayerController.networkUrl(Uri.parse(url));
      await created.initialize();
      created.addListener(() {
        if (!mounted || _controller == null) return;
        final playing = _controller!.value.isPlaying;
        if (playing != _isPlaying) {
          setState(() => _isPlaying = playing);
        }
      });
      await created.play();
      if (!mounted) {
        await created.dispose();
        return;
      }
      setState(() {
        _controller = created;
        _initializing = false;
        _isPlaying = true;
      });
    } catch (_) {
      await created?.dispose();
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _playerFailed = true;
      });
    }
  }

  Future<void> _togglePlayPause() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (ctrl.value.isPlaying) {
      await ctrl.pause();
    } else {
      await ctrl.play();
    }
  }

  Future<void> _toggleMute() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    final nextMuted = !_isMuted;
    await ctrl.setVolume(nextMuted ? 0.0 : 1.0);
    if (mounted) setState(() => _isMuted = nextMuted);
  }

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final tokens = widget.tokens;
    final platform = SupplierVideoSource.platformLabelForUrl(video.videoUrl);
    final thumbUrl = video.effectiveThumbnailUrl;
    final isReady =
        _controller != null &&
        _controller!.value.isInitialized &&
        !_playerFailed;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surfaceBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: widget.isFeatured
              ? tokens.brandGreen.withValues(alpha: 0.45)
              : tokens.borderColor,
        ),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Área visual 16:9 (player interno ou miniatura externa)
          AspectRatio(
            aspectRatio: 16 / 9,
            child: isReady
                ? Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      ColoredBox(
                        color: Colors.black,
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: _controller!.value.aspectRatio,
                            child: VideoPlayer(_controller!),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: GestureDetector(
                          onTap: _togglePlayPause,
                          behavior: HitTestBehavior.translucent,
                          child: Center(
                            child: AnimatedOpacity(
                              opacity: _isPlaying ? 0.0 : 1.0,
                              duration: const Duration(milliseconds: 180),
                              child: Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 34,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.black87],
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            VideoProgressIndicator(
                              _controller!,
                              allowScrubbing: true,
                              colors: const VideoProgressColors(
                                playedColor: AppColors.primaryGreen,
                                bufferedColor: Colors.white38,
                                backgroundColor: Colors.white24,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                InkWell(
                                  onTap: _togglePlayPause,
                                  child: Icon(
                                    _isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                InkWell(
                                  onTap: _toggleMute,
                                  child: Icon(
                                    _isMuted
                                        ? Icons.volume_off_rounded
                                        : Icons.volume_up_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                                const Spacer(),
                                InkWell(
                                  onTap: _launchExternal,
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.open_in_new_rounded,
                                        color: Colors.white70,
                                        size: 16,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Abrir link',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      if (thumbUrl.isNotEmpty)
                        Image.network(
                          thumbUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _VideoPlaceholderBg(
                            tokens: tokens,
                            isNative: video.isNativePlayable,
                          ),
                        )
                      else
                        _VideoPlaceholderBg(
                          tokens: tokens,
                          isNative: video.isNativePlayable,
                        ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.2),
                              Colors.black.withValues(alpha: 0.65),
                            ],
                          ),
                        ),
                      ),
                      // Badges superiores (plataforma e duração)
                      Positioned(
                        top: 10,
                        left: 10,
                        right: 10,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    video.isNativePlayable
                                        ? Icons.play_circle_filled_rounded
                                        : Icons.smart_display_rounded,
                                    size: 14,
                                    color: AppColors.primaryGreen,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    platform,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            if (video.durationLabel.trim().isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.68),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  video.durationLabel.trim(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Botão central de reprodução
                      Center(
                        child: _initializing
                            ? const CircularProgressIndicator(
                                color: AppColors.primaryGreen,
                              )
                            : InkWell(
                                onTap: video.isNativePlayable && !_playerFailed
                                    ? _startNativePlayer
                                    : _launchExternal,
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryGreen,
                                    borderRadius: BorderRadius.circular(999),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x4D000000),
                                        blurRadius: 16,
                                        offset: Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        video.isNativePlayable && !_playerFailed
                                            ? Icons.play_arrow_rounded
                                            : Icons.open_in_new_rounded,
                                        color: Colors.white,
                                        size: 22,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        video.isNativePlayable && !_playerFailed
                                            ? 'Reproduzir vídeo'
                                            : 'Assistir vídeo',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
          ),

          // Título e descrição do vídeo
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (widget.isFeatured)
                      Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.softGreenBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Em destaque',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: tokens.brandGreenText,
                          ),
                        ),
                      ),
                    Expanded(
                      child: Text(
                        video.title.trim().isEmpty
                            ? 'Vídeo institucional'
                            : video.title.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: tokens.titleColor,
                        ),
                      ),
                    ),
                  ],
                ),
                if (video.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    video.description.trim(),
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: tokens.bodyColor,
                    ),
                  ),
                ],
                if (_playerFailed) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: tokens.mutedColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Player interno indisponível; toque para abrir externamente.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: tokens.mutedColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VideoPlaceholderBg extends StatelessWidget {
  const _VideoPlaceholderBg({required this.tokens, required this.isNative});

  final StoreThemeTokens tokens;
  final bool isNative;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF073B3A), Color(0xFF0D5C4B)],
        ),
      ),
      child: Center(
        child: Icon(
          isNative ? Icons.videocam_rounded : Icons.smart_display_rounded,
          size: 52,
          color: Colors.white.withValues(alpha: 0.16),
        ),
      ),
    );
  }
}
