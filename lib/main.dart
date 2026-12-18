import 'dart:math' as math;
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'tiktok_service.dart';

const kPink = Color(0xFFFE2C55);
const kCyan = Color(0xFF25F4EE);
const kPurple = Color(0xFF7B3FF2);
const kBg = Color(0xFF07070D);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: kBg,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const TikDlApp());
}

class TikDlApp extends StatelessWidget {
  const TikDlApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TikDL',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kPink,
          brightness: Brightness.dark,
          surface: kBg,
        ),
      ),
      home: const SplashPage(),
    );
  }
}

// ───────────────────────── Background aurora animasi ─────────────────────────

class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key});

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 18))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(
          painter: _AuroraPainter(_c.value),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = kBg);
    void blob(Color col, int fx, int fy, double ph, double r) {
      final cx = s.width * (0.5 + 0.42 * math.sin(t * 2 * math.pi * fx + ph));
      final cy = s.height * (0.5 + 0.42 * math.cos(t * 2 * math.pi * fy + ph));
      final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
      canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            col.withValues(alpha: 0.32),
            col.withValues(alpha: 0),
          ]).createShader(rect),
      );
    }

    blob(kPink, 1, 1, 0, s.width * 0.85);
    blob(kCyan, 1, 2, 2.1, s.width * 0.75);
    blob(kPurple, 2, 1, 4.2, s.width * 0.7);
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => old.t != t;
}

// ───────────────────────── Komponen UI ─────────────────────────

class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: br,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: br,
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          ),
          child: child,
        ),
      ),
    );
  }
}

class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: enabled
          ? () {
              HapticFeedback.lightImpact();
              widget.onTap!();
            }
          : null,
      child: AnimatedScale(
        scale: _down ? 0.95 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kPink, kPurple],
        ),
        boxShadow: [
          BoxShadow(
              color: kPink.withValues(alpha: 0.5),
              blurRadius: 30,
              offset: const Offset(-6, 6)),
          BoxShadow(
              color: kCyan.withValues(alpha: 0.4),
              blurRadius: 30,
              offset: const Offset(6, -6)),
        ],
      ),
      child: Icon(Icons.arrow_downward_rounded,
          size: size * 0.55, color: Colors.white),
    );
  }
}

class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onTap,
    this.loading = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: loading ? null : onTap,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(colors: [kPink, kPurple]),
          boxShadow: [
            BoxShadow(
              color: kPink.withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (c, a) => ScaleTransition(
                scale: a, child: FadeTransition(opacity: a, child: c)),
            child: loading
                ? const SizedBox(
                    key: ValueKey('l'),
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.6, color: Colors.white),
                  )
                : Row(
                    key: const ValueKey('t'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.search_rounded, color: Colors.white),
                      const SizedBox(width: 8),
                      Text(label,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class DownloadTile extends StatelessWidget {
  const DownloadTile({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    required this.progress,
    required this.done,
    this.primary = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final double? progress;
  final bool done;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final busy = progress != null && !done;
    final br = BorderRadius.circular(16);
    return PressScale(
      onTap: busy ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        height: 54,
        decoration: BoxDecoration(
          borderRadius: br,
          gradient: done
              ? const LinearGradient(
                  colors: [Color(0xFF1DB954), Color(0xFF12A37F)])
              : primary
                  ? const LinearGradient(colors: [kPink, kPurple])
                  : null,
          color: (primary || done) ? null : Colors.white.withValues(alpha: 0.08),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        ),
        child: ClipRRect(
          borderRadius: br,
          child: Stack(
            children: [
              if (busy)
                Positioned.fill(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 250),
                    builder: (_, v, __) => Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: v.clamp(0.0, 1.0),
                        heightFactor: 1,
                        child: ColoredBox(
                            color: Colors.white.withValues(alpha: 0.22)),
                      ),
                    ),
                  ),
                ),
              Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (c, a) =>
                      ScaleTransition(scale: a, child: c),
                  child: Row(
                    key: ValueKey('$busy$done'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        done ? Icons.check_circle_rounded : icon,
                        color: Colors.white,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        done
                            ? 'Tersimpan'
                            : busy
                                ? '${((progress ?? 0) * 100).round()}%'
                                : label,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Splash ─────────────────────────

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2100), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (_, __, ___) => const HomePage(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween(begin: 1.06, end: 1.0)
                .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const AuroraBackground(),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Logo(size: 104)
                    .animate()
                    .scale(
                        begin: const Offset(0.2, 0.2),
                        duration: 900.ms,
                        curve: Curves.elasticOut)
                    .fadeIn(duration: 400.ms),
                const SizedBox(height: 24),
                ShaderMask(
                  shaderCallback: (r) => const LinearGradient(
                          colors: [kCyan, Colors.white, kPink])
                      .createShader(r),
                  child: const Text('TikDL',
                      style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                          color: Colors.white)),
                )
                    .animate(delay: 500.ms)
                    .fadeIn(duration: 600.ms)
                    .slideY(begin: 0.4, curve: Curves.easeOutCubic),
                const SizedBox(height: 6),
                Text('Download tanpa watermark',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6)))
                    .animate(delay: 800.ms)
                    .fadeIn(duration: 600.ms),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Home ─────────────────────────

enum Phase { idle, loading, result, error }

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _ctrl = TextEditingController();
  Phase _phase = Phase.idle;
  TikInfo? _info;
  String _error = '';
  final Map<String, double> _prog = {};
  final Set<String> _done = {};

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _clean(Object e) {
    if (e is DioException) {
      return 'Koneksi bermasalah. Periksa internet Anda lalu coba lagi.';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  Future<void> _paste() async {
    final d = await Clipboard.getData('text/plain');
    final t = d?.text?.trim();
    if (t != null && t.isNotEmpty) setState(() => _ctrl.text = t);
  }

  Future<void> _fetch() async {
    final url = _ctrl.text.trim();
    if (url.isEmpty) {
      _toast('Tempel link TikTok dulu ya', error: true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _phase = Phase.loading;
      _info = null;
      _prog.clear();
      _done.clear();
    });
    try {
      final r = await TikService.fetch(url);
      if (!mounted) return;
      setState(() {
        _info = r;
        _phase = Phase.result;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _clean(e);
        _phase = Phase.error;
      });
    }
  }

  Future<void> _download(String key, String url) async {
    final info = _info!;
    setState(() => _prog[key] = 0);
    try {
      await TikService.saveToGallery(url, '${info.id}_$key.mp4', (p) {
        if (mounted) setState(() => _prog[key] = p);
      });
      if (!mounted) return;
      setState(() => _done.add(key));
      _toast('Tersimpan di Galeri (album TikDL)');
    } catch (e) {
      if (!mounted) return;
      setState(() => _prog.remove(key));
      _toast('Gagal: ${_clean(e)}', error: true);
    }
  }

  void _toast(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        backgroundColor: const Color(0xFF1A1A26),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: (error ? kPink : kCyan).withValues(alpha: 0.5)),
        ),
        content: Row(children: [
          Icon(error ? Icons.error_outline_rounded : Icons.check_circle_rounded,
              color: error ? kPink : kCyan),
          const SizedBox(width: 10),
          Expanded(child: Text(msg)),
        ]),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const AuroraBackground(),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(),
                  const SizedBox(height: 32),
                  _input()
                      .animate(delay: 200.ms)
                      .fadeIn(duration: 500.ms)
                      .slideY(begin: 0.25, curve: Curves.easeOutCubic),
                  const SizedBox(height: 14),
                  GradientButton(
                    label: 'Cari Video',
                    loading: _phase == Phase.loading,
                    onTap: _fetch,
                  )
                      .animate(delay: 320.ms)
                      .fadeIn(duration: 500.ms)
                      .slideY(begin: 0.25, curve: Curves.easeOutCubic),
                  const SizedBox(height: 24),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 450),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (c, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(
                                begin: const Offset(0, 0.08), end: Offset.zero)
                            .animate(a),
                        child: c,
                      ),
                    ),
                    child: _body(),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Gunakan hanya untuk konten milik sendiri atau yang diizinkan kreatornya.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.35)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        const Logo(size: 52)
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .moveY(
                begin: -3,
                end: 3,
                duration: 1800.ms,
                curve: Curves.easeInOut),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShaderMask(
              shaderCallback: (r) =>
                  const LinearGradient(colors: [kCyan, Colors.white, kPink])
                      .createShader(r),
              child: const Text('TikDL',
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: Colors.white)),
            ),
            Text('Tanpa watermark • HD',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55), fontSize: 13)),
          ],
        ),
      ],
    ).animate().fadeIn(duration: 500.ms).slideX(begin: -0.1);
  }

  Widget _input() {
    return Glass(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      child: Row(
        children: [
          const Icon(Icons.link_rounded, color: kCyan),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _ctrl,
              maxLines: 1,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _fetch(),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'Tempel link TikTok di sini…',
                hintStyle: TextStyle(color: Colors.white38),
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _ctrl,
            builder: (_, v, __) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: v.text.isEmpty
                  ? TextButton.icon(
                      key: const ValueKey('paste'),
                      onPressed: _paste,
                      icon: const Icon(Icons.content_paste_rounded, size: 18),
                      label: const Text('Tempel'),
                    )
                  : IconButton(
                      key: const ValueKey('clear'),
                      onPressed: _ctrl.clear,
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    switch (_phase) {
      case Phase.idle:
        return _idle();
      case Phase.loading:
        return _skeleton();
      case Phase.error:
        return _errorView();
      case Phase.result:
        return _result(_info!);
    }
  }

  Widget _idle() {
    const items = [
      (Icons.water_drop_outlined, 'Tanpa watermark'),
      (Icons.hd_rounded, 'Kualitas HD'),
      (Icons.photo_library_outlined, 'Simpan ke Galeri'),
    ];
    return Wrap(
      key: const ValueKey('idle'),
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        for (var i = 0; i < items.length; i++)
          Glass(
            radius: 30,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(items[i].$1, size: 18, color: kCyan),
              const SizedBox(width: 8),
              Text(items[i].$2, style: const TextStyle(fontSize: 13)),
            ]),
          )
              .animate(delay: (500 + i * 120).ms)
              .fadeIn(duration: 450.ms)
              .slideY(begin: 0.5, curve: Curves.easeOutBack),
      ],
    );
  }

  Widget _skeleton() {
    Widget bar(double h, {double? w}) => Container(
          height: h,
          width: w,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
        );
    return Glass(
      key: const ValueKey('loading'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(200),
          const SizedBox(height: 16),
          bar(16, w: 160),
          const SizedBox(height: 10),
          bar(14),
          const SizedBox(height: 18),
          bar(54),
        ],
      ),
    )
        .animate(onPlay: (c) => c.repeat())
        .shimmer(duration: 1300.ms, color: Colors.white24);
  }

  Widget _errorView() {
    return Glass(
      key: const ValueKey('error'),
      child: Column(
        children: [
          const Icon(Icons.sentiment_dissatisfied_rounded,
                  size: 48, color: kPink)
              .animate()
              .shake(duration: 500.ms),
          const SizedBox(height: 12),
          Text(_error, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: _fetch,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }

  String _fmt(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  Widget _result(TikInfo i) {
    return Glass(
      key: ValueKey('result-${i.id}'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 230,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: Colors.white.withValues(alpha: 0.05)),
                  if (i.cover.isNotEmpty)
                    Image.network(
                      i.cover,
                      fit: BoxFit.cover,
                      frameBuilder: (c, child, frame, sync) => AnimatedOpacity(
                        opacity: frame == null ? 0 : 1,
                        duration: const Duration(milliseconds: 500),
                        child: child,
                      ),
                      errorBuilder: (_, __, ___) => const Icon(
                          Icons.movie_rounded,
                          size: 48,
                          color: Colors.white24),
                    ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.55)
                        ],
                      ),
                    ),
                  ),
                  const Center(
                    child: Icon(Icons.play_circle_fill_rounded,
                        size: 56, color: Colors.white70),
                  ),
                  if (i.duration > 0)
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(_fmt(i.duration),
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                    ),
                ],
              ),
            ),
          ).animate().fadeIn(duration: 500.ms).scale(
              begin: const Offset(0.96, 0.96), curve: Curves.easeOutCubic),
          const SizedBox(height: 14),
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.white12,
                backgroundImage:
                    i.avatar.isEmpty ? null : NetworkImage(i.avatar),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(i.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ).animate(delay: 150.ms).fadeIn().slideX(begin: -0.1),
          if (i.title.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(i.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        height: 1.35))
                .animate(delay: 220.ms)
                .fadeIn(),
          ],
          const SizedBox(height: 16),
          DownloadTile(
            label: 'Download Video',
            icon: Icons.download_rounded,
            primary: true,
            progress: _prog['sd'],
            done: _done.contains('sd'),
            onTap: () => _download('sd', i.play),
          ).animate(delay: 300.ms).fadeIn().slideY(begin: 0.4),
          if (i.hdplay.isNotEmpty) ...[
            const SizedBox(height: 10),
            DownloadTile(
              label: 'Download HD',
              icon: Icons.hd_rounded,
              progress: _prog['hd'],
              done: _done.contains('hd'),
              onTap: () => _download('hd', i.hdplay),
            ).animate(delay: 400.ms).fadeIn().slideY(begin: 0.4),
          ],
        ],
      ),
    );
  }
}
