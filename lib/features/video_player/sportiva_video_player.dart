import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';

/// Lettore video dimostrativo con play/pausa, ripetizione, loop e schermo
/// intero. I pulsanti sono grandi e selezionabili anche col telecomando.
class SportivaVideoPlayer extends StatefulWidget {
  const SportivaVideoPlayer({
    super.key,
    required this.url,
    this.isSample = false,
    this.autoplay = false,
    this.muted = true,
  });

  final String url;
  final bool isSample;
  final bool autoplay;
  final bool muted;

  @override
  State<SportivaVideoPlayer> createState() => _SportivaVideoPlayerState();
}

class _SportivaVideoPlayerState extends State<SportivaVideoPlayer> {
  VideoPlayerController? _controller;
  bool _error = false;
  bool _loop = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didUpdateWidget(covariant SportivaVideoPlayer old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) {
      _controller?.dispose();
      _controller = null;
      _init();
    }
  }

  Future<void> _init() async {
    setState(() => _error = false);
    final uri = Uri.tryParse(widget.url);
    if (uri == null || widget.url.isEmpty) {
      setState(() => _error = true);
      return;
    }
    final c = VideoPlayerController.networkUrl(uri);
    _controller = c;
    try {
      await c.initialize();
      await c.setLooping(_loop);
      if (widget.muted) await c.setVolume(0);
      if (widget.autoplay) await c.play();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _toggleLoop() {
    setState(() => _loop = !_loop);
    _controller?.setLooping(_loop);
  }

  Future<void> _openFullscreen() async {
    final c = _controller;
    if (c == null) return;
    await Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: true,
        pageBuilder: (_, _, _) => _FullscreenVideo(controller: c, loop: _loop, onToggleLoop: _toggleLoop),
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final ready = c != null && c.value.isInitialized && !_error;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        color: AppColors.black,
        child: AspectRatio(
          aspectRatio: ready ? c.value.aspectRatio : 16 / 9,
          child: _error
              ? _ErrorPanel(onRetry: _init)
              : !ready
              ? const Center(child: CircularProgressIndicator())
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    VideoPlayer(c),
                    _Controls(controller: c, loop: _loop, onToggleLoop: _toggleLoop, onFullscreen: _openFullscreen),
                    if (widget.isSample)
                      Positioned(
                        top: 10,
                        left: 10,
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(40)),
                          child: const DemoBadge(text: 'Video di esempio'),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.videocam_off_outlined, color: AppColors.textSecondary, size: 36),
          const SizedBox(height: 8),
          Text(
            'Video non disponibile.\nControlla la connessione o il link del video.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Riprova')),
        ],
      ),
    ),
  );
}

/// Controlli sovrapposti al video.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.controller,
    required this.loop,
    required this.onToggleLoop,
    this.onFullscreen,
    this.isFullscreen = false,
  });

  final VideoPlayerController controller;
  final bool loop;
  final VoidCallback onToggleLoop;
  final VoidCallback? onFullscreen;
  final bool isFullscreen;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, v, _) {
        final playing = v.isPlaying;
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.transparent, Color(0xAA000000)],
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: IconButton.filled(
                    iconSize: isFullscreen ? 48 : 36,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.lime.withValues(alpha: 0.92),
                      foregroundColor: AppColors.onLime,
                      padding: const EdgeInsets.all(14),
                    ),
                    tooltip: playing ? 'Pausa' : 'Play',
                    onPressed: () => playing ? controller.pause() : controller.play(),
                    icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Ripeti dall\'inizio',
                      color: Colors.white,
                      onPressed: () {
                        controller.seekTo(Duration.zero);
                        controller.play();
                      },
                      icon: const Icon(Icons.replay_rounded),
                    ),
                    IconButton(
                      tooltip: loop ? 'Ripetizione continua attiva' : 'Ripetizione continua disattivata',
                      color: loop ? AppColors.lime : Colors.white70,
                      onPressed: onToggleLoop,
                      icon: const Icon(Icons.repeat_rounded),
                    ),
                    Expanded(
                      child: VideoProgressIndicator(
                        controller,
                        allowScrubbing: true,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                        colors: const VideoProgressColors(
                          playedColor: AppColors.lime,
                          bufferedColor: Colors.white24,
                          backgroundColor: Colors.white12,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: isFullscreen ? 'Esci da schermo intero' : 'Schermo intero',
                      color: Colors.white,
                      onPressed: isFullscreen ? () => Navigator.of(context).maybePop() : onFullscreen,
                      icon: Icon(isFullscreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FullscreenVideo extends StatefulWidget {
  const _FullscreenVideo({required this.controller, required this.loop, required this.onToggleLoop});
  final VideoPlayerController controller;
  final bool loop;
  final VoidCallback onToggleLoop;

  @override
  State<_FullscreenVideo> createState() => _FullscreenVideoState();
}

class _FullscreenVideoState extends State<_FullscreenVideo> {
  late bool _loop = widget.loop;

  bool get _isMobile => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android);

  @override
  void initState() {
    super.initState();
    if (_isMobile) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    }
  }

  @override
  void dispose() {
    if (_isMobile) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations([]);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Center(
          child: AspectRatio(
            aspectRatio: c.value.aspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                VideoPlayer(c),
                _Controls(
                  controller: c,
                  loop: _loop,
                  isFullscreen: true,
                  onToggleLoop: () {
                    widget.onToggleLoop();
                    setState(() => _loop = !_loop);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
