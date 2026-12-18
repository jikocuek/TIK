import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Palet AMOLED: hitam murni + satu aksen.
class C {
  static const bg = Color(0xFF000000);
  static const surface = Color(0xFF0F0F11);
  static const surface2 = Color(0xFF1C1C1E);
  static const line = Color(0xFF232326);
  static const text2 = Color(0xFF8E8E93);
  static const accent = Color(0xFFFE2C55);
}

// ───────────────────────── Logo yang "terbentuk" ─────────────────────────

class LogoPainter extends CustomPainter {
  LogoPainter({required this.progress, required this.fill, this.opacity = 1});

  /// 0..1 — seberapa jauh garis logo tergambar.
  final double progress;

  /// 0..1 — isi putih pada kotak setelah garis selesai.
  final double fill;
  final double opacity;

  static final _rr = RRect.fromRectAndRadius(
      const Rect.fromLTWH(6, 6, 88, 88), const Radius.circular(28));

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);
    final w = size.width < 48 ? 6.5 : 4.5;

    final outline = Path()..addRRect(_rr);
    final arrow = Path()
      ..moveTo(50, 28)
      ..lineTo(50, 60)
      ..moveTo(37, 48)
      ..lineTo(50, 61)
      ..lineTo(63, 48);
    final tray = Path()
      ..moveTo(34, 74)
      ..lineTo(66, 74);

    double seg(double a, double b) =>
        Curves.easeInOutCubic.transform(((progress - a) / (b - a)).clamp(0.0, 1.0));

    if (fill > 0) {
      canvas.drawRRect(
          _rr, Paint()..color = Colors.white.withValues(alpha: fill * opacity));
    }

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    line.color = Colors.white.withValues(alpha: opacity);
    _draw(canvas, outline, seg(0, 0.55), line);

    line.color =
        Color.lerp(Colors.white, Colors.black, fill)!.withValues(alpha: opacity);
    _draw(canvas, arrow, seg(0.45, 0.8), line);
    _draw(canvas, tray, seg(0.7, 1.0), line);
    canvas.restore();
  }

  void _draw(Canvas c, Path p, double t, Paint paint) {
    if (t <= 0) return;
    for (final m in p.computeMetrics()) {
      c.drawPath(m.extractPath(0, m.length * t), paint);
    }
  }

  @override
  bool shouldRepaint(LogoPainter o) =>
      o.progress != progress || o.fill != fill || o.opacity != opacity;
}

class LogoMark extends StatelessWidget {
  const LogoMark(
      {super.key,
      required this.size,
      this.progress = 1,
      this.fill = 1,
      this.opacity = 1});
  final double size;
  final double progress;
  final double fill;
  final double opacity;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter:
            LogoPainter(progress: progress, fill: fill, opacity: opacity),
      );
}

/// Indikator loading: logo tergambar, terisi, lalu memudar — berulang.
class LogoLoader extends StatefulWidget {
  const LogoLoader({super.key, this.size = 72});
  final double size;

  @override
  State<LogoLoader> createState() => _LogoLoaderState();
}

class _LogoLoaderState extends State<LogoLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = _c.value;
        final p = (t / 0.6).clamp(0.0, 1.0);
        final f = ((t - 0.6) / 0.15).clamp(0.0, 1.0);
        final o = t > 0.88 ? 1 - ((t - 0.88) / 0.12) : 1.0;
        return LogoMark(size: widget.size, progress: p, fill: f, opacity: o);
      },
    );
  }
}

// ───────────────────────── Tombol & komponen ─────────────────────────

class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: on ? (_) => setState(() => _down = true) : null,
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: on
          ? () {
              HapticFeedback.selectionClick();
              widget.onTap!();
            }
          : null,
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: _down ? 0.8 : 1,
          duration: const Duration(milliseconds: 140),
          child: widget.child,
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(
      {super.key, required this.label, required this.onTap, this.loading = false});
  final String label;
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: loading ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        height: 54,
        decoration: BoxDecoration(
          color: loading ? const Color(0xFF3A3A3C) : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            label,
            key: ValueKey(label),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
              color: loading ? C.text2 : Colors.black,
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu berkelompok gaya iOS (inset grouped).
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      rows.add(children[i]);
      if (i != children.length - 1) {
        rows.add(const Padding(
          padding: EdgeInsets.only(left: 70),
          child: Divider(height: 1, thickness: 1, color: C.line),
        ));
      }
    }
    return Container(
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: C.line),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Column(children: rows),
      ),
    );
  }
}

class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: C.surface2,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: Colors.white),
      );
}

/// Baris aksi: ikon, judul, subjudul, dan tombol Simpan / progres / centang.
class DownloadRow extends StatelessWidget {
  const DownloadRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.progress,
    required this.done,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final double? progress;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final busy = progress != null && !done;
    return Pressable(
      onTap: (busy || done) ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            IconBadge(icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: C.text2)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (c, a) =>
                  ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
              child: done
                  ? Container(
                      key: const ValueKey('done'),
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.check_rounded,
                          size: 20, color: Colors.black),
                    )
                  : busy
                      ? SizedBox(
                          key: const ValueKey('busy'),
                          width: 34,
                          height: 34,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: progress),
                            duration: const Duration(milliseconds: 250),
                            builder: (_, v, __) => Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: 34,
                                  height: 34,
                                  child: CircularProgressIndicator(
                                    value: v,
                                    strokeWidth: 2.5,
                                    color: C.accent,
                                    backgroundColor: C.line,
                                  ),
                                ),
                                Text('${(v * 100).round()}',
                                    style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        )
                      : Container(
                          key: const ValueKey('idle'),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(actionLabel,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black)),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
