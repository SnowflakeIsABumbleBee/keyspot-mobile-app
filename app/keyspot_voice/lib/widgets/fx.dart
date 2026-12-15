import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

// Moderne Oberflächen Elemente für keyspot Voice. Alle Animationen laufen
// einmal ab oder nur, solange sie sichtbar gebraucht werden, das schont
// den Akku.

/// Mesh Verlauf als Hintergrund: weiche Farbflecken statt flacher Fläche.
class MeshBackground extends StatelessWidget {
  const MeshBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _MeshPainter(), child: child);
}

class _MeshPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    void blob(Offset c, double r, Color color) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    blob(Offset(size.width * 0.9, size.height * 0.05), size.width * 0.75, Ks.petrol.withValues(alpha: 0.55));
    blob(Offset(size.width * 0.05, size.height * 0.35), size.width * 0.6, Ks.blue.withValues(alpha: 0.10));
    blob(Offset(size.width * 0.7, size.height * 0.75), size.width * 0.7, Ks.lime.withValues(alpha: 0.05));
  }

  @override
  bool shouldRepaint(_MeshPainter old) => false;
}

/// Leuchtender Verlaufsrand für Antworten der KI, dreht sich beim
/// Erscheinen einmal herum (wie bei den neuen KI Assistenten).
class GlowBorder extends StatelessWidget {
  const GlowBorder({super.key, required this.child, this.radius = 20});
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Container(
        padding: const EdgeInsets.all(1.6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius + 1.6),
          gradient: SweepGradient(
            transform: GradientRotation(v * 2 * math.pi),
            colors: const [Ks.lime, Ks.blue, Color(0xFFB98CFF), Ks.lime],
          ),
          boxShadow: [BoxShadow(color: Ks.blue.withValues(alpha: 0.25 * (1 - v) + 0.08), blurRadius: 24)],
        ),
        child: child,
      ),
      child: child,
    );
  }
}

/// Text, der wie beim Streamen einer KI Antwort nach und nach erscheint.
class StreamText extends StatelessWidget {
  const StreamText(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(text),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: (text.length * 14).clamp(250, 1400)),
      builder: (context, v, _) {
        final n = (text.length * v).round();
        return Text(n >= text.length ? text : text.substring(0, n), style: style);
      },
    );
  }
}

/// Schimmernder Platzhalter, solange keyspot nachdenkt.
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({super.key, this.height = 150});
  final double height;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _bar(double w, double h) => Container(
        width: w,
        height: h,
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(6)),
      );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment(-1.5 + 3 * _c.value, -0.3),
          end: Alignment(-0.5 + 3 * _c.value, 0.3),
          colors: [Colors.white10, Colors.white.withValues(alpha: 0.35), Colors.white10],
        ).createShader(r),
        child: child,
      ),
      child: Container(
        height: widget.height,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Ks.line),
          color: Ks.card,
        ),
        child: LayoutBuilder(
          builder: (context, c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _bar(c.maxWidth * 0.3, 10),
            _bar(c.maxWidth * 0.9, 20),
            _bar(c.maxWidth * 0.7, 20),
            _bar(c.maxWidth * 0.5, 12),
          ]),
        ),
      ),
    );
  }
}

/// Zahl, die beim Erscheinen hochzählt.
class CountUp extends StatelessWidget {
  const CountUp(this.value, {super.key, this.style, this.suffix = ''});
  final int value;
  final TextStyle? style;
  final String suffix;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.toDouble()),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Text('${v.round()}$suffix', style: style),
      );
}

/// Mini Verlaufskurve ohne Achsen.
class Sparkline extends StatelessWidget {
  const Sparkline(this.values, {super.key, this.color = Ks.lime, this.height = 28});
  final List<double> values;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          builder: (context, v, _) => CustomPaint(size: Size.infinite, painter: _SparkPainter(values, color, v)),
        ),
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color, this.progress);
  final List<double> values;
  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final lo = values.reduce(math.min), hi = values.reduce(math.max);
    final span = (hi - lo) == 0 ? 1 : hi - lo;
    Offset pt(int i) => Offset(
          size.width * i / (values.length - 1),
          size.height - 3 - (size.height - 6) * (values[i] - lo) / span,
        );
    final line = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < values.length; i++) {
      final a = pt(i - 1), b = pt(i);
      final mx = (a.dx + b.dx) / 2;
      line.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));
    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.progress != progress;
}

/// Wellenförmiger Fortschritt (Material 3 Expressive). Hier: wie viel der
/// Bearbeitungszeit bis zur Frist schon verbraucht ist.
class WavyProgress extends StatelessWidget {
  const WavyProgress({super.key, required this.value, this.color = Ks.lime});
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 12,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0, 1)),
          duration: const Duration(milliseconds: 1000),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => CustomPaint(size: Size.infinite, painter: _WavyPainter(v, color)),
        ),
      );
}

class _WavyPainter extends CustomPainter {
  _WavyPainter(this.value, this.color);
  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    final end = size.width * value;
    final wave = Path()..moveTo(0, mid);
    for (double x = 0; x <= end; x += 2) {
      wave.lineTo(x, mid + 3 * math.sin(x / 5));
    }
    canvas.drawPath(
      wave,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    if (end + 8 < size.width) {
      canvas.drawLine(
        Offset(end + 8, mid),
        Offset(size.width, mid),
        Paint()
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round
          ..color = Colors.white12,
      );
    }
  }

  @override
  bool shouldRepaint(_WavyPainter old) => old.value != value || old.color != color;
}

/// Gestaffelter Auftritt: Listeneinträge gleiten nacheinander herein.
class Stagger extends StatelessWidget {
  const Stagger({super.key, required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final delay = (index * 0.12).clamp(0.0, 0.6);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 450 + (delay * 1000).round()),
      builder: (context, t, child) {
        final v = Curves.easeOutCubic.transform(((t - delay) / (1 - delay)).clamp(0.0, 1.0));
        return Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 24 * (1 - v)), child: child));
      },
      child: child,
    );
  }
}

/// Konfetti, einmal beim Erscheinen. Für erledigte Aufgaben.
class ConfettiBurst extends StatelessWidget {
  const ConfettiBurst({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1600),
          builder: (context, v, _) => v >= 1 ? const SizedBox.shrink() : CustomPaint(size: Size.infinite, painter: _ConfettiPainter(v)),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);
  final double t;
  static const _colors = [Ks.lime, Ks.blue, Ks.soft, Ks.warn, Color(0xFFB98CFF)];

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    final origin = Offset(size.width / 2, size.height * 0.35);
    for (var i = 0; i < 70; i++) {
      final angle = rnd.nextDouble() * 2 * math.pi;
      final speed = 120 + rnd.nextDouble() * 260;
      final p = origin +
          Offset(math.cos(angle) * speed * t, math.sin(angle) * speed * t + 380 * t * t);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(t * 10 + i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -2, 8, 4), const Radius.circular(1)),
        Paint()..color = _colors[i % _colors.length].withValues(alpha: 1 - t),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// Überlappende Avatare: wer an etwas mitarbeitet.
class AvatarStack extends StatelessWidget {
  const AvatarStack(this.initials, {super.key, this.size = 30});
  final List<String> initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final shown = initials.take(4).toList();
    return SizedBox(
      width: size + (shown.length - 1) * size * 0.62,
      height: size,
      child: Stack(children: [
        for (var i = 0; i < shown.length; i++)
          Positioned(
            left: i * size * 0.62,
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: [Ks.petrol, const Color(0xFF2B5D7A), const Color(0xFF39406B), const Color(0xFF285446)][i % 4],
                border: Border.all(color: Ks.deep, width: 2),
              ),
              child: Text(shown[i], style: TextStyle(color: Ks.soft, fontSize: size * 0.36, fontWeight: FontWeight.w700)),
            ),
          ),
      ]),
    );
  }
}

/// Weiche Kanten oben und unten an scrollbaren Listen.
class FadeEdges extends StatelessWidget {
  const FadeEdges({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
          stops: [0, 0.03, 0.95, 1],
        ).createShader(r),
        child: child,
      );
}

/// Split Button (Material 3 Expressive): Hauptaktion links, Auswahl rechts.
class SplitButton extends StatelessWidget {
  const SplitButton({super.key, required this.label, required this.onPressed, required this.options});
  final String label;
  final VoidCallback onPressed;
  final Map<String, VoidCallback> options;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Material(
        color: Ks.lime,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(left: Radius.circular(20), right: Radius.circular(6)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(label, style: const TextStyle(color: Ks.navy, fontWeight: FontWeight.w800, fontSize: 13)),
          ),
        ),
      ),
      const SizedBox(width: 2),
      MenuAnchor(
        style: const MenuStyle(backgroundColor: WidgetStatePropertyAll(Ks.navy)),
        menuChildren: [
          for (final e in options.entries)
            MenuItemButton(onPressed: e.value, child: Text(e.key, style: const TextStyle(color: Colors.white))),
        ],
        builder: (context, controller, _) => Material(
          color: Ks.lime,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.horizontal(left: Radius.circular(6), right: Radius.circular(20)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => controller.isOpen ? controller.close() : controller.open(),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Icon(Icons.expand_more_rounded, color: Ks.navy, size: 22),
            ),
          ),
        ),
      ),
    ]);
  }
}

/// Kleine Glasfläche mit Unschärfe dahinter.
class GlassPanel extends StatelessWidget {
  const GlassPanel({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.radius = 20});
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white.withValues(alpha: 0.09), Colors.white.withValues(alpha: 0.03)],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: child,
      );
}

/// Countdown Schild: wie viel Zeit bis zur Frist bleibt, farbig nach Dringlichkeit.
class CountdownChip extends StatelessWidget {
  const CountdownChip({super.key, required this.daysLeft, this.until});
  final int daysLeft;

  /// Genauer Fristzeitpunkt. Dann stimmen Tage und Stunden mit dem Countdown überein.
  final DateTime? until;

  @override
  Widget build(BuildContext context) {
    final c = daysLeft <= 14 ? Ks.red : daysLeft <= 30 ? Ks.warn : Ks.lime;
    final left = until?.difference(DateTime.now());
    final overdue = left == null ? daysLeft < 0 : left.isNegative;
    final hours = left == null ? (24 - DateTime.now().hour) % 24 : (left.isNegative ? 0 : left.inHours % 24);
    final days = left == null ? math.max(0, daysLeft - 1) : (left.isNegative ? 0 : left.inDays);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.4)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.timer_outlined, size: 14, color: c),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            overdue
                ? 'überfällig'
                : days >= 2
                    ? '$days Tage'
                    : days == 1
                        ? '1 Tag $hours h'
                        : '$hours Std.',
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ]),
    );
  }
}
