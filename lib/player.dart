import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import 'l10n.dart';
import 'widgets.dart';

String _fmt(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

/// Preview video lengkap: play/pause, seek, mute, fullscreen.
class VideoPreview extends StatefulWidget {
  const VideoPreview({super.key, required this.url, required this.cover});
  final String url;
  final String cover;

  @override
  State<VideoPreview> createState() => _VideoPreviewState();
}

class _VideoPreviewState extends State<VideoPreview> {
  late final VideoPlayerController _c;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _c = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..setLooping(true);
    _c.initialize().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      _c.play();
    }).catchError((_) {
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _openFullscreen() {
    Navigator.of(context).push(PageRouteBuilder(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (_, __, ___) => _FullscreenPlayer(controller: _c),
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.sizeOf(context);
    final maxW = mq.width - 40;
    final maxH = mq.height * 0.52;
    final ar = _ready
        ? (_c.value.aspectRatio == 0 ? 9 / 16 : _c.value.aspectRatio)
        : 9 / 16;
    double w = maxW;
    double h = w / ar;
    if (h > maxH) {
      h = maxH;
      w = h * ar;
    }

    // Bingkai mengikuti rasio video asli: tanpa bar hitam, ukuran pas.
    return Center(
      child: RepaintBoundary(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          width: w,
          height: h,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: C.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: C.line),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (widget.cover.isNotEmpty)
                Image.network(
                  widget.cover,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              if (!_ready)
                ColoredBox(color: Colors.black.withValues(alpha: 0.55)),
              AnimatedOpacity(
                opacity: _ready ? 1 : 0,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                child: _ready
                    ? PlayerSurface(
                        controller: _c, onFullscreen: _openFullscreen)
                    : const SizedBox.shrink(),
              ),
              if (!_ready)
                Center(
                  child: _failed
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.videocam_off_outlined,
                                color: C.text2, size: 30),
                            const SizedBox(height: 8),
                            Text(tr('preview_err'),
                                style: const TextStyle(color: C.text2)),
                          ],
                        )
                      : const LogoLoader(size: 44),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Video + kontrol (dipakai embedded dan fullscreen).
class PlayerSurface extends StatefulWidget {
  const PlayerSurface({
    super.key,
    required this.controller,
    required this.onFullscreen,
    this.fullscreen = false,
  });
  final VideoPlayerController controller;
  final VoidCallback onFullscreen;
  final bool fullscreen;

  @override
  State<PlayerSurface> createState() => _PlayerSurfaceState();
}

class _PlayerSurfaceState extends State<PlayerSurface> {
  bool _visible = true;
  Timer? _timer;
  double? _drag;

  VideoPlayerController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 3), () {
      if (mounted && _c.value.isPlaying && _drag == null) {
        setState(() => _visible = false);
      }
    });
  }

  void _toggle() {
    setState(() => _visible = !_visible);
    if (_visible) _schedule();
  }

  void _playPause() {
    _c.value.isPlaying ? _c.pause() : _c.play();
    setState(() => _visible = true);
    _schedule();
  }

  Widget _icon(IconData i, VoidCallback onTap) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(i, color: Colors.white, size: 22),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        VideoPlayer(_c),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          child: AnimatedOpacity(
            opacity: _visible ? 1 : 0,
            duration: const Duration(milliseconds: 220),
            child: IgnorePointer(
              ignoring: !_visible,
              child: LayoutBuilder(
                builder: (_, box) => ValueListenableBuilder<VideoPlayerValue>(
                  valueListenable: _c,
                  builder: (_, v, __) => _overlay(v, box.maxWidth < 280),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _overlay(VideoPlayerValue v, bool compact) {
    final dur = v.duration.inMilliseconds.toDouble();
    final max = dur <= 0 ? 1.0 : dur;
    final pos =
        (_drag ?? v.position.inMilliseconds.toDouble()).clamp(0.0, max).toDouble();

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.center,
          end: Alignment.bottomCenter,
          colors: [Colors.black.withValues(alpha: 0.15), Colors.black.withValues(alpha: 0.75)],
        ),
      ),
      child: Stack(
        children: [
          Center(
            child: GestureDetector(
              onTap: _playPause,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Icon(
                    v.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    key: ValueKey(v.isPlaying),
                    size: 34,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 8,
            right: 4,
            bottom: 4,
            child: Row(
              children: [
                if (!compact)
                  Text(_fmt(Duration(milliseconds: pos.round())),
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Colors.white)),
                if (compact) const SizedBox(width: 8),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 5),
                      overlayShape: SliderComponentShape.noOverlay,
                      activeTrackColor: Colors.white,
                      inactiveTrackColor: Colors.white30,
                      thumbColor: Colors.white,
                    ),
                    child: Slider(
                      min: 0,
                      max: max,
                      value: pos,
                      onChangeStart: (_) => _timer?.cancel(),
                      onChanged: (x) => setState(() => _drag = x),
                      onChangeEnd: (x) {
                        _c.seekTo(Duration(milliseconds: x.round()));
                        setState(() => _drag = null);
                        _schedule();
                      },
                    ),
                  ),
                ),
                if (!compact)
                  Text(_fmt(v.duration),
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Colors.white)),
                _icon(
                  v.volume == 0
                      ? Icons.volume_off_rounded
                      : Icons.volume_up_rounded,
                  () {
                    HapticFeedback.selectionClick();
                    _c.setVolume(v.volume == 0 ? 1 : 0);
                  },
                ),
                _icon(
                  widget.fullscreen
                      ? Icons.fullscreen_exit_rounded
                      : Icons.fullscreen_rounded,
                  widget.onFullscreen,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FullscreenPlayer extends StatefulWidget {
  const _FullscreenPlayer({required this.controller});
  final VideoPlayerController controller;

  @override
  State<_FullscreenPlayer> createState() => _FullscreenPlayerState();
}

class _FullscreenPlayerState extends State<_FullscreenPlayer> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    if (widget.controller.value.aspectRatio > 1) {
      SystemChrome.setPreferredOrientations(
          [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    }
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.controller.value.aspectRatio;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: AspectRatio(
          aspectRatio: ar == 0 ? 9 / 16 : ar,
          child: PlayerSurface(
            controller: widget.controller,
            fullscreen: true,
            onFullscreen: () => Navigator.of(context).pop(),
          ),
        ),
      ),
    );
  }
}
