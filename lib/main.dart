import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n.dart';
import 'player.dart';
import 'tiktok_service.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: C.bg,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  try {
    final p = await SharedPreferences.getInstance();
    final saved = p.getString('lang');
    lang.value = saved ??
        (PlatformDispatcher.instance.locale.languageCode == 'id' ? 'id' : 'en');
  } catch (_) {}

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
        fontFamily: 'Inter',
        scaffoldBackgroundColor: C.bg,
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        colorScheme: const ColorScheme.dark(
          primary: Colors.white,
          surface: C.bg,
        ),
        pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        }),
      ),
      home: const SplashPage(),
    );
  }
}

// ───────────────────────── Splash: logo terbentuk ─────────────────────────

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1700))
    ..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2300), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => const HomePage(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
          child: child,
        ),
      ));
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) {
            final t = _c.value;
            final p = (t / 0.7).clamp(0.0, 1.0);
            final f = Curves.easeOut.transform(((t - 0.7) / 0.3).clamp(0.0, 1.0));
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LogoMark(size: 96, progress: p, fill: f),
                const SizedBox(height: 22),
                Opacity(
                  opacity: f,
                  child: Transform.translate(
                    offset: Offset(0, (1 - f) * 8),
                    child: const Text('TikDL',
                        style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.6)),
                  ),
                ),
              ],
            );
          },
        ),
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
  String _errKey = 'err_generic';
  final Map<String, double> _prog = {};
  final Set<String> _done = {};
  final ValueNotifier<int> _dl = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    lang.addListener(_onLang);
  }

  void _onLang() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    lang.removeListener(_onLang);
    _ctrl.dispose();
    _dl.dispose();
    super.dispose();
  }

  String _keyOf(Object e) {
    if (e is TikException) return e.key;
    return 'err_generic';
  }

  Future<void> _paste() async {
    final d = await Clipboard.getData('text/plain');
    final t = d?.text?.trim();
    if (t != null && t.isNotEmpty) setState(() => _ctrl.text = t);
  }

  Future<void> _fetch() async {
    final url = _ctrl.text.trim();
    if (url.isEmpty) {
      _toast(tr('empty_link'));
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
        _errKey = _keyOf(e);
        _phase = Phase.error;
      });
    }
  }

  Future<void> _download(String key, String url) async {
    final info = _info!;
    setState(() => _prog[key] = 0);
    void onP(double p) {
      if (!mounted) return;
      _prog[key] = p;
      _dl.value++;
    }

    try {
      bool saved = true;
      if (key == 'audio') {
        saved = await TikService.saveAudio(url, '${info.id}.mp3', onP);
      } else {
        await TikService.saveVideo(url, '${info.id}_$key.mp4', onP);
      }
      if (!mounted) return;
      if (saved) {
        setState(() => _done.add(key));
        _toast(tr(key == 'audio' ? 'saved_audio' : 'saved_video'));
      } else {
        setState(() => _prog.remove(key));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _prog.remove(key));
      _toast(tr(_keyOf(e)));
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        backgroundColor: const Color(0xFF2C2C2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 3),
        content: Text(msg,
            style: const TextStyle(
                fontWeight: FontWeight.w500, color: Colors.white)),
      ));
  }

  void _pickLanguage() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.surface,
      barrierColor: Colors.black54,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                      color: C.line, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 18),
              Text(tr('language'),
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4)),
              const SizedBox(height: 14),
              GroupCard(children: [
                _langRow(ctx, 'en', 'English'),
                _langRow(ctx, 'id', 'Bahasa Indonesia'),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _langRow(BuildContext ctx, String code, String name) {
    final sel = lang.value == code;
    return Pressable(
      onTap: () async {
        lang.value = code;
        Navigator.of(ctx).pop();
        try {
          final p = await SharedPreferences.getInstance();
          await p.setString('lang', code);
        } catch (_) {}
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(name,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w500)),
            ),
            AnimatedOpacity(
              opacity: sel ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: const Icon(Icons.check_rounded, size: 22),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _topBar(),
              const SizedBox(height: 20),
              _hero(),
              _input()
                  .animate(delay: 160.ms)
                  .fadeIn(duration: 500.ms)
                  .slideY(begin: 0.08, curve: Curves.easeOutCubic),
              const SizedBox(height: 12),
              PrimaryButton(
                label: _phase == Phase.loading ? tr('searching') : tr('find'),
                loading: _phase == Phase.loading,
                onTap: _fetch,
              )
                  .animate(delay: 220.ms)
                  .fadeIn(duration: 500.ms)
                  .slideY(begin: 0.08, curve: Curves.easeOutCubic),
              const SizedBox(height: 28),
              AnimatedSize(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                switchInCurve: Curves.easeOutCubic,
                layoutBuilder: (cur, prev) => Stack(
                  alignment: Alignment.topCenter,
                  children: [...prev, if (cur != null) cur],
                ),
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(
                            begin: const Offset(0, 0.04), end: Offset.zero)
                        .animate(a),
                    child: c,
                  ),
                ),
                child: _body(),
              )),
              const SizedBox(height: 28),
              Text(tr('disclaimer'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: C.text2)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero() {
    final idle = _phase == Phase.idle;
    return AnimatedSize(
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: idle
          ? Padding(
              padding: const EdgeInsets.only(bottom: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Text(tr('headline'),
                          style: const TextStyle(
                              fontSize: 34,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1.1))
                      .animate()
                      .fadeIn(duration: 500.ms)
                      .slideY(begin: 0.06, curve: Curves.easeOutCubic),
                  const SizedBox(height: 12),
                  Text(tr('sub'),
                          style: const TextStyle(
                              fontSize: 15, height: 1.4, color: C.text2))
                      .animate(delay: 80.ms)
                      .fadeIn(duration: 500.ms),
                ],
              ),
            )
          : const SizedBox(width: double.infinity, height: 20),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        const LogoMark(size: 30),
        const SizedBox(width: 10),
        const Text('TikDL',
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
        const Spacer(),
        Pressable(
          onTap: _pickLanguage,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: C.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: C.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.language_rounded, size: 16, color: C.text2),
                const SizedBox(width: 6),
                Text(lang.value.toUpperCase(),
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ],
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _input() {
    return Container(
      height: 56,
      padding: const EdgeInsets.only(left: 16, right: 6),
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.line),
      ),
      child: Row(
        children: [
          const Icon(Icons.link_rounded, size: 20, color: C.text2),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _ctrl,
              maxLines: 1,
              cursorColor: Colors.white,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _fetch(),
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: tr('hint'),
                hintStyle: const TextStyle(color: C.text2),
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _ctrl,
            builder: (_, v, __) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (c, a) =>
                  FadeTransition(opacity: a, child: ScaleTransition(scale: a, child: c)),
              child: v.text.isEmpty
                  ? Pressable(
                      key: const ValueKey('paste'),
                      onTap: _paste,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: C.surface2,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(tr('paste'),
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                      ),
                    )
                  : Pressable(
                      key: const ValueKey('clear'),
                      onTap: _ctrl.clear,
                      child: const Padding(
                        padding: EdgeInsets.all(10),
                        child: Icon(Icons.cancel_rounded,
                            size: 20, color: C.text2),
                      ),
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
        return _loading();
      case Phase.error:
        return _errorView();
      case Phase.result:
        return _result(_info!);
    }
  }

  Widget _featureRow(IconData icon, String t, String s) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            IconBadge(icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2)),
                  const SizedBox(height: 2),
                  Text(s,
                      style: const TextStyle(fontSize: 13, color: C.text2)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _idle() {
    return GroupCard(
      key: const ValueKey('idle'),
      children: [
        _featureRow(Icons.water_drop_outlined, tr('f1'), tr('f1s')),
        _featureRow(Icons.high_quality_outlined, tr('f2'), tr('f2s')),
        _featureRow(Icons.music_note_outlined, tr('f3'), tr('f3s')),
      ],
    )
        .animate(key: const ValueKey('idle-anim'), delay: 300.ms)
        .fadeIn(duration: 500.ms)
        .slideY(begin: 0.05, curve: Curves.easeOutCubic);
  }

  Widget _loading() {
    return SizedBox(
      key: const ValueKey('loading'),
      height: 220,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const LogoLoader(size: 76),
          const SizedBox(height: 22),
          Text(tr('looking'),
              style: const TextStyle(fontSize: 14, color: C.text2)),
        ],
      ),
    );
  }

  Widget _errorView() {
    return SizedBox(
      key: const ValueKey('error'),
      height: 220,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded, size: 36, color: C.text2),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(tr(_errKey),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, height: 1.4)),
          ),
          const SizedBox(height: 16),
          Pressable(
            onTap: _fetch,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: C.surface2,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(tr('retry'),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _result(TikInfo i) {
    final audioSub = [
      if (i.musicTitle.isNotEmpty) i.musicTitle else tr('original_sound'),
      if (i.musicAuthor.isNotEmpty) i.musicAuthor,
    ].join(' · ');

    return Column(
      key: ValueKey('result-${i.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VideoPreview(key: ValueKey('vp-${i.id}'), url: i.play, cover: i.cover),
        const SizedBox(height: 18),
        Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: C.surface2,
              backgroundImage: i.avatar.isEmpty ? null : NetworkImage(i.avatar),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(i.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            if (i.duration > 0)
              Text(
                  '${i.duration ~/ 60}:${(i.duration % 60).toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 13, color: C.text2)),
          ],
        ),
        if (i.title.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(i.title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 14, height: 1.4, color: Color(0xFFC7C7CC))),
        ],
        const SizedBox(height: 26),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(tr('download'),
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: C.text2)),
        ),
        ValueListenableBuilder<int>(
          valueListenable: _dl,
          builder: (_, __, ___) => GroupCard(children: [
          DownloadRow(
            icon: Icons.movie_outlined,
            title: tr('video'),
            subtitle: tr('video_s'),
            actionLabel: tr('save'),
            progress: _prog['sd'],
            done: _done.contains('sd'),
            onTap: () => _download('sd', i.play),
          ),
          if (i.hdplay.isNotEmpty)
            DownloadRow(
              icon: Icons.hd_outlined,
              title: tr('video_hd'),
              subtitle: tr('video_hd_s'),
              actionLabel: tr('save'),
              progress: _prog['hd'],
              done: _done.contains('hd'),
              onTap: () => _download('hd', i.hdplay),
            ),
          if (i.music.isNotEmpty)
            DownloadRow(
              icon: Icons.music_note_outlined,
              title: tr('audio'),
              subtitle: audioSub,
              actionLabel: tr('save'),
              progress: _prog['audio'],
              done: _done.contains('audio'),
              onTap: () => _download('audio', i.music),
            ),
        ])),
      ],
    )
        .animate(key: ValueKey('result-anim-${i.id}'))
        .fadeIn(duration: 450.ms)
        .slideY(begin: 0.04, curve: Curves.easeOutCubic);
  }
}
