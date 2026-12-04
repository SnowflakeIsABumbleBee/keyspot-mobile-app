/// Weitere Bedienelemente und Effekte (zweite Runde, Dezember 2026).
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// In Widget Tests laufen keine Endlosanimationen.
final bool _inTest = Platform.environment.containsKey('FLUTTER_TEST');

// ------------------------------------------------------------------ Ladeanzeige mit Formwechsel

/// Ladeanzeige im Stil von Material 3 Expressive: eine Form, die sich dreht und
/// zwischen Kreis, Blüte und Stern hin und her verwandelt.
class MorphLoader extends StatefulWidget {
  const MorphLoader({super.key, this.size = 48});
  final double size;

  @override
  State<MorphLoader> createState() => _MorphLoaderState();
}

class _MorphLoaderState extends State<MorphLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void initState() {
    super.initState();
    _inTest ? _c.value = 0.3 : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(size: Size.square(widget.size), painter: _MorphPainter(_c.value)),
      );
}

class _MorphPainter extends CustomPainter {
  _MorphPainter(this.t);
  final double t;

  @override
  void paint(Canvas c, Size s) {
    final center = s.center(Offset.zero);
    final r = s.width / 2;
    // Zahl der Blätter und ihre Tiefe wechseln weich.
    final phase = (t * 3) % 1;
    final lobes = [4, 6, 9][(t * 3).floor() % 3];
    final depth = 0.18 * math.sin(phase * math.pi);
    final path = Path();
    for (var i = 0; i <= 120; i++) {
      final a = i / 120 * 2 * math.pi;
      final rr = r * (0.78 + depth * math.cos(lobes * a));
      final p = center + Offset(math.cos(a + t * 2 * math.pi), math.sin(a + t * 2 * math.pi)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    c.drawPath(path, Paint()..shader = const SweepGradient(colors: [Ks.lime, Ks.blue, Ks.lime]).createShader(Offset.zero & s));
  }

  @override
  bool shouldRepaint(_MorphPainter o) => o.t != t;
}

// ------------------------------------------------------------------ FAB Menü

/// FAB Menü (Material 3 Expressive): ein runder Knopf, der sich zu mehreren
/// beschrifteten Aktionen auffächert.
class FabMenu extends StatefulWidget {
  const FabMenu({super.key, required this.actions});
  final List<(IconData, String, VoidCallback)> actions;

  @override
  State<FabMenu> createState() => _FabMenuState();
}

class _FabMenuState extends State<FabMenu> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, a) in widget.actions.indexed)
            AnimatedSlide(
              duration: Duration(milliseconds: 180 + i * 40),
              curve: Curves.easeOutBack,
              offset: _open ? Offset.zero : const Offset(0, 0.6),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 160),
                opacity: _open ? 1 : 0,
                child: IgnorePointer(
                  ignoring: !_open,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        setState(() => _open = false);
                        a.$3();
                      },
                      icon: Icon(a.$1),
                      label: Text(a.$2),
                      style: FilledButton.styleFrom(
                        backgroundColor: Ks.petrol,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          FloatingActionButton(
            heroTag: 'fabmenu',
            backgroundColor: Ks.lime,
            foregroundColor: Ks.navy,
            shape: _open ? const CircleBorder() : RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _open = !_open);
            },
            child: AnimatedRotation(
              turns: _open ? 0.125 : 0,
              duration: const Duration(milliseconds: 200),
              child: const Icon(Icons.add_rounded, size: 28),
            ),
          ),
        ],
      );
}

// ------------------------------------------------------------------ Zählwerk

/// Zählwerk: jede Ziffer rollt einzeln auf ihren Wert wie bei einem Kilometerzähler.
class Odometer extends StatelessWidget {
  const Odometer({super.key, required this.value, this.style = const TextStyle(fontSize: 40, fontWeight: FontWeight.w800)});
  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final digits = '$value'.split('');
    final h = (style.fontSize ?? 40) * 1.2;
    final st = style.copyWith(height: 1.2, fontFeatures: const [FontFeature.tabularFigures()]);
    final w = (style.fontSize ?? 40) * 0.62;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (final (i, d) in digits.indexed)
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: double.parse(d) + 10),
          duration: Duration(milliseconds: 900 + i * 250),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => SizedBox(
            height: h,
            width: w,
            child: ClipRect(
              child: OverflowBox(
                minWidth: w,
                maxWidth: w,
                maxHeight: double.infinity,
                alignment: Alignment.topCenter,
                child: Transform.translate(
                  offset: Offset(0, -(v % 10) * h),
                  child: Column(children: [for (var n = 0; n < 11; n++) SizedBox(height: h, child: Text('${n % 10}', style: st, textAlign: TextAlign.center))]),
                ),
              ),
            ),
          ),
        ),
    ]);
  }
}

// ------------------------------------------------------------------ Laufband

/// Laufband wie ein Nachrichtenticker, läuft endlos von rechts nach links.
class Marquee extends StatefulWidget {
  const Marquee({super.key, required this.items, this.height = 34});
  final List<String> items;
  final double height;

  @override
  State<Marquee> createState() => _MarqueeState();
}

class _MarqueeState extends State<Marquee> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(seconds: 6 * widget.items.length));

  @override
  void initState() {
    super.initState();
    if (!_inTest) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final row = Row(mainAxisSize: MainAxisSize.min, children: [
      for (final s in widget.items) ...[
        const Icon(Icons.bolt_rounded, size: 14, color: Ks.lime),
        const SizedBox(width: 4),
        Text(s, style: const TextStyle(color: Ks.soft, fontSize: 13)),
        const SizedBox(width: 28),
      ],
    ]);
    return SizedBox(
      height: widget.height,
      child: ClipRect(
        child: LayoutBuilder(builder: (context, box) {
          return AnimatedBuilder(
            animation: _c,
            builder: (context, child) => OverflowBox(
              maxWidth: double.infinity,
              alignment: Alignment.centerLeft,
              child: FractionalTranslation(translation: Offset(-_c.value * 0.5, 0), child: child),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [row, row]),
          );
        }),
      ),
    );
  }
}

// ------------------------------------------------------------------ Klappzahlen

/// Klappzahlen Uhr (Split Flap) für den Countdown bis zur Frist.
class FlipCountdown extends StatefulWidget {
  const FlipCountdown({super.key, required this.until});
  final DateTime until;

  @override
  State<FlipCountdown> createState() => _FlipCountdownState();
}

class _FlipCountdownState extends State<FlipCountdown> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    if (!_inTest) _t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.until.difference(DateTime.now());
    final left = d.isNegative ? Duration.zero : d;
    final parts = [
      (left.inDays, 'Tage'),
      (left.inHours % 24, 'Std'),
      (left.inMinutes % 60, 'Min'),
      (left.inSeconds % 60, 'Sek'),
    ];
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      for (final p in parts)
        Column(children: [
          _Flap(text: p.$1.toString().padLeft(2, '0')),
          const SizedBox(height: 4),
          Text(p.$2, style: const TextStyle(color: Ks.muted, fontSize: 10)),
        ]),
    ]);
  }
}

class _Flap extends StatelessWidget {
  const _Flap({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (child, a) => AnimatedBuilder(
          animation: a,
          child: child,
          builder: (context, child) => Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.002)
              ..rotateX((1 - a.value) * math.pi / 2),
            child: child,
          ),
        ),
        child: Container(
          key: ValueKey(text),
          width: 58,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0E3A52), Color(0xFF07283A)], stops: [0.5, 0.5]),
            border: Border.all(color: Ks.line),
          ),
          alignment: Alignment.center,
          child: Text(text, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()])),
        ),
      );
}

// ------------------------------------------------------------------ Zum Bestätigen schieben

/// Zum Bestätigen schieben: verhindert, dass man aus Versehen etwas abschickt.
class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({super.key, required this.label, required this.onConfirmed});
  final String label;
  final VoidCallback onConfirmed;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm> {
  double _x = 0;
  bool _done = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        const knob = 52.0;
        final max = box.maxWidth - knob - 8;
        return Container(
          height: 60,
          decoration: BoxDecoration(color: Ks.lime.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(30), border: Border.all(color: Ks.lime.withValues(alpha: 0.4))),
          child: Stack(alignment: Alignment.centerLeft, children: [
            Center(
              child: Opacity(
                opacity: (1 - _x / max).clamp(0.2, 1),
                child: Text(_done ? 'Gesendet' : widget.label, style: const TextStyle(color: Ks.lime, fontWeight: FontWeight.w700)),
              ),
            ),
            AnimatedPositioned(
              duration: Duration(milliseconds: _x == 0 || _done ? 220 : 0),
              left: 4 + (_done ? max : _x),
              child: GestureDetector(
                onHorizontalDragUpdate: _done ? null : (d) => setState(() => _x = (_x + d.delta.dx).clamp(0, max)),
                onHorizontalDragEnd: _done
                    ? null
                    : (_) {
                        if (_x > max * 0.85) {
                          HapticFeedback.heavyImpact();
                          setState(() => _done = true);
                          widget.onConfirmed();
                        } else {
                          setState(() => _x = 0);
                        }
                      },
                child: Container(
                  width: knob,
                  height: knob,
                  decoration: const BoxDecoration(color: Ks.lime, shape: BoxShape.circle),
                  child: Icon(_done ? Icons.check_rounded : Icons.double_arrow_rounded, color: Ks.navy),
                ),
              ),
            ),
          ]),
        );
      });
}

// ------------------------------------------------------------------ Gedrückt halten

/// Gedrückt halten zum Bestätigen, mit Ring, der sich füllt.
class HoldToConfirm extends StatefulWidget {
  const HoldToConfirm({super.key, required this.label, required this.onConfirmed, this.icon = Icons.verified_rounded});
  final String label;
  final IconData icon;
  final VoidCallback onConfirmed;

  @override
  State<HoldToConfirm> createState() => _HoldToConfirmState();
}

class _HoldToConfirmState extends State<HoldToConfirm> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        HapticFeedback.heavyImpact();
        widget.onConfirmed();
        _c.reset();
      }
    });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTapDown: (_) => _c.forward(),
        onTapUp: (_) => _c.reverse(),
        onTapCancel: () => _c.reverse(),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(colors: [Ks.lime, Ks.lime, Ks.petrol, Ks.petrol], stops: [0, _c.value, _c.value, 1]),
              border: Border.all(color: Ks.lime),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(widget.icon, color: _c.value > 0.5 ? Ks.navy : Ks.lime, size: 20),
              const SizedBox(width: 8),
              Text(_c.value > 0 ? 'Halten …' : widget.label,
                  style: TextStyle(color: _c.value > 0.5 ? Ks.navy : Colors.white, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      );
}

// ------------------------------------------------------------------ Kippkarte

/// Karte, die sich beim Wischen mit dem Finger räumlich neigt (Tilt mit Lichtreflex).
class TiltCard extends StatefulWidget {
  const TiltCard({super.key, required this.child});
  final Widget child;

  @override
  State<TiltCard> createState() => _TiltCardState();
}

class _TiltCardState extends State<TiltCard> {
  Offset _tilt = Offset.zero;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        return GestureDetector(
          onPanUpdate: (d) => setState(() {
            final x = (d.localPosition.dx / box.maxWidth - 0.5).clamp(-0.5, 0.5);
            final y = (d.localPosition.dy / 160 - 0.5).clamp(-0.5, 0.5);
            _tilt = Offset(x, y);
          }),
          onPanEnd: (_) => setState(() => _tilt = Offset.zero),
          child: TweenAnimationBuilder<Offset>(
            tween: Tween(end: _tilt),
            duration: const Duration(milliseconds: 160),
            builder: (context, o, child) => Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..rotateX(-o.dy * 0.35)
                ..rotateY(o.dx * 0.35),
              child: Stack(fit: StackFit.passthrough, children: [
                child!,
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: RadialGradient(
                          center: Alignment(o.dx * 2, o.dy * 2),
                          radius: 0.9,
                          colors: [Colors.white.withValues(alpha: o == Offset.zero ? 0 : 0.14), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
            child: widget.child,
          ),
        );
      });
}

// ------------------------------------------------------------------ Polarlicht

/// Polarlicht Hintergrund: weiche Farbflächen, die langsam wandern.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, required this.child});
  final Widget child;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 18));

  @override
  void initState() {
    super.initState();
    if (!_inTest) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final a = _c.value * 2 * math.pi;
          Widget blob(Color col, double dx, double dy, double size) => Positioned(
                left: dx,
                top: dy,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [col.withValues(alpha: 0.28), col.withValues(alpha: 0)])),
                ),
              );
          return Stack(children: [
            blob(Ks.lime, 40 + 60 * math.sin(a), -80 + 40 * math.cos(a), 320),
            blob(Ks.blue, 180 + 70 * math.cos(a * 1.3), 120 + 50 * math.sin(a), 360),
            blob(const Color(0xFFB98CFF), -60 + 50 * math.sin(a * 0.7), 380 + 60 * math.cos(a * 0.9), 300),
            child!,
          ]);
        },
        child: widget.child,
      );
}

// ------------------------------------------------------------------ Live Status Kapsel

/// Live Status Kapsel wie die Dynamic Island: zeigt kurz, was gerade passiert.
class LivePill extends StatelessWidget {
  const LivePill({super.key, required this.text, this.icon = Icons.graphic_eq_rounded, this.visible = true});
  final String text;
  final IconData icon;
  final bool visible;

  @override
  Widget build(BuildContext context) => AnimatedSize(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutBack,
        child: !visible
            ? const SizedBox(width: 0, height: 0)
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(22), border: Border.all(color: Ks.line)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, size: 16, color: Ks.lime),
                  const SizedBox(width: 8),
                  Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                ]),
              ),
      );
}

// ------------------------------------------------------------------ Phasen Schritte

/// Schrittanzeige für die Phasen bis zur Abgabe.
class PhaseStepper extends StatelessWidget {
  const PhaseStepper({super.key, required this.phases, required this.current});
  final List<String> phases;
  final int current;

  @override
  Widget build(BuildContext context) => Row(children: [
        for (final (i, p) in phases.indexed) ...[
          Column(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < current ? Ks.lime : i == current ? Ks.blue : Colors.transparent,
                border: Border.all(color: i <= current ? Colors.transparent : Ks.muted),
              ),
              alignment: Alignment.center,
              child: i < current
                  ? const Icon(Icons.check_rounded, size: 16, color: Ks.navy)
                  : Text('${i + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: i == current ? Colors.white : Ks.muted)),
            ),
            const SizedBox(height: 4),
            SizedBox(width: 58, child: Text(p, textAlign: TextAlign.center, style: TextStyle(fontSize: 9, color: i == current ? Colors.white : Ks.muted))),
          ]),
          if (i < phases.length - 1)
            Expanded(
              child: Container(
                height: 3,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(color: i < current ? Ks.lime : Colors.white12, borderRadius: BorderRadius.circular(2)),
              ),
            ),
        ],
      ]);
}

// ------------------------------------------------------------------ Kanban

/// Kanban Brett: Spalten nach Status, Karten lassen sich in eine andere Spalte ziehen.
class KanbanBoard<T extends Object> extends StatelessWidget {
  const KanbanBoard({super.key, required this.columns, required this.itemsOf, required this.titleOf, required this.onMove, this.colorOf});
  final List<String> columns;
  final List<T> Function(String column) itemsOf;
  final String Function(T) titleOf;
  final Color Function(String column)? colorOf;
  final void Function(T item, String column) onMove;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 260,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final col in columns)
            DragTarget<T>(
              onAcceptWithDetails: (d) {
                HapticFeedback.mediumImpact();
                onMove(d.data, col);
              },
              builder: (context, cand, _) => Container(
                width: 170,
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cand.isNotEmpty ? Ks.lime.withValues(alpha: 0.1) : Ks.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: cand.isNotEmpty ? Ks.lime : Ks.line),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: colorOf?.call(col) ?? Ks.lime, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Expanded(child: Text(col.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Ks.soft))),
                    Text('${itemsOf(col).length}', style: const TextStyle(color: Ks.muted, fontSize: 11)),
                  ]),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView(children: [
                      for (final it in itemsOf(col))
                        LongPressDraggable<T>(
                          data: it,
                          feedback: Material(
                            color: Colors.transparent,
                            child: Container(
                              width: 150,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: Ks.petrol, borderRadius: BorderRadius.circular(10)),
                              child: Text(titleOf(it), style: const TextStyle(fontSize: 12)),
                            ),
                          ),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(10)),
                            child: Text(titleOf(it), style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                    ]),
                  ),
                ]),
              ),
            ),
        ]),
      );
}

// ------------------------------------------------------------------ Equalizer

/// Equalizer: Balken, die tanzen, solange [active] ist, sonst ruhig glimmen.
class Equalizer extends StatefulWidget {
  const Equalizer({super.key, required this.active, this.bars = 24, this.height = 56});
  final bool active;
  final int bars;
  final double height;

  @override
  State<Equalizer> createState() => _EqualizerState();
}

class _EqualizerState extends State<Equalizer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 2));

  @override
  void initState() {
    super.initState();
    if (!_inTest) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: widget.height,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            for (var i = 0; i < widget.bars; i++)
              Expanded(
                child: Center(
                  child: Container(
                    width: 4,
                    height: widget.height *
                        (widget.active
                            ? 0.2 + 0.8 * (0.5 + 0.5 * math.sin(_c.value * 2 * math.pi * 3 + i * 0.7)).abs() * (0.6 + 0.4 * math.sin(i * 1.3).abs())
                            : 0.12 + 0.1 * (0.5 + 0.5 * math.sin(_c.value * 2 * math.pi + i * 0.5))),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: const LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Ks.blue, Ks.lime]),
                      boxShadow: widget.active ? [BoxShadow(color: Ks.lime.withValues(alpha: 0.4), blurRadius: 6)] : null,
                    ),
                  ),
                ),
              ),
          ]),
        ),
      );
}

// ------------------------------------------------------------------ Neon Rahmen

/// Panel mit leuchtendem Verlaufsrahmen.
class NeonPanel extends StatelessWidget {
  const NeonPanel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.colors = const [Ks.lime, Ks.blue, Color(0xFFB98CFF)]});
  final Widget child;
  final EdgeInsets padding;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(colors: colors),
          boxShadow: [BoxShadow(color: colors[1].withValues(alpha: 0.22), blurRadius: 22)],
        ),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(color: Ks.deep, borderRadius: BorderRadius.circular(20.5)),
          child: child,
        ),
      );
}
