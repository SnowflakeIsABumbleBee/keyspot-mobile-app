/// Grafische Darstellungen, alle selbst gezeichnet (CustomPainter), ohne
/// zusätzliche Pakete. Jede Animation läuft einmal ein und bleibt dann stehen.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

const _palette = [Ks.lime, Ks.blue, Color(0xFFB98CFF), Ks.warn, Color(0xFF7FE3FF), Ks.red, Ks.soft];

/// Läuft einmal von 0 auf 1 und baut damit den Inhalt.
class Grow extends StatelessWidget {
  const Grow({super.key, required this.builder, this.ms = 900});
  final Widget Function(double t) builder;
  final int ms;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: ms),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => builder(t),
      );
}

TextPainter _text(String s, {double size = 10, Color color = Ks.muted, FontWeight weight = FontWeight.w500}) =>
    TextPainter(text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color, fontWeight: weight)), textDirection: TextDirection.ltr)
      ..layout();

// ------------------------------------------------------------------ 1 Netzdiagramm

/// Netzdiagramm (Radar): mehrere Werte 0 bis 100 auf Achsen im Kreis.
class RadarChart extends StatelessWidget {
  const RadarChart({super.key, required this.values, this.size = 220});
  final Map<String, int> values;
  final double size;

  @override
  Widget build(BuildContext context) => Grow(builder: (t) => CustomPaint(size: Size.square(size), painter: _RadarPainter(values, t)));
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.values, this.t);
  final Map<String, int> values;
  final double t;

  @override
  void paint(Canvas c, Size s) {
    final center = s.center(Offset.zero);
    final r = s.width / 2 - 34;
    final n = values.length;
    Offset at(int i, double f) {
      final a = -math.pi / 2 + 2 * math.pi * i / n;
      return center + Offset(math.cos(a), math.sin(a)) * r * f;
    }

    final grid = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke;
    for (final f in [0.25, 0.5, 0.75, 1.0]) {
      c.drawPath(Path()..addPolygon([for (var i = 0; i < n; i++) at(i, f)], true), grid);
    }
    for (var i = 0; i < n; i++) {
      c.drawLine(center, at(i, 1), grid);
    }
    final keys = values.keys.toList();
    final pts = [for (var i = 0; i < n; i++) at(i, values[keys[i]]! / 100 * t)];
    final area = Path()..addPolygon(pts, true);
    c.drawPath(area, Paint()..color = Ks.lime.withValues(alpha: 0.22));
    c.drawPath(area, Paint()
      ..color = Ks.lime
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    for (final p in pts) {
      c.drawCircle(p, 3.5, Paint()..color = Ks.lime);
    }
    for (var i = 0; i < n; i++) {
      final tp = _text(keys[i].split(' ').first, color: Ks.soft);
      final p = at(i, 1.22);
      tp.paint(c, p - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_RadarPainter o) => o.t != t;
}

// ------------------------------------------------------------------ 2 Wasserfall

/// Wasserfalldiagramm: wie sich eine Summe Schritt für Schritt aufbaut.
class WaterfallChart extends StatelessWidget {
  const WaterfallChart({super.key, required this.steps, this.height = 170, this.totalLabel = 'Summe'});
  final List<(String, double)> steps;
  final String totalLabel;
  final double height;

  @override
  Widget build(BuildContext context) =>
      Grow(builder: (t) => CustomPaint(size: Size(double.infinity, height), painter: _WaterfallPainter(steps, totalLabel, t)));
}

class _WaterfallPainter extends CustomPainter {
  _WaterfallPainter(this.steps, this.totalLabel, this.t);
  final List<(String, double)> steps;
  final String totalLabel;
  final double t;

  @override
  void paint(Canvas c, Size s) {
    final total = steps.fold<double>(0, (a, b) => a + b.$2);
    final n = steps.length + 1;
    final w = s.width / n;
    final h = s.height - 22;
    var run = 0.0;
    for (var i = 0; i < n; i++) {
      final isTotal = i == steps.length;
      final v = isTotal ? total : steps[i].$2;
      final from = isTotal ? 0.0 : run;
      final top = h - (from + v) / total * h * t;
      final bottom = h - from / total * h * t;
      final rect = RRect.fromRectAndRadius(Rect.fromLTRB(i * w + 4, top, (i + 1) * w - 4, bottom), const Radius.circular(4));
      c.drawRRect(rect, Paint()..color = isTotal ? Ks.lime : _palette[(i + 1) % _palette.length].withValues(alpha: 0.85));
      if (!isTotal && i < steps.length - 1) {
        c.drawLine(Offset((i + 1) * w - 4, top), Offset((i + 1) * w + 4, top), Paint()..color = Colors.white24);
      }
      final label = _text(isTotal ? totalLabel : steps[i].$1.split(' ').first, size: 9);
      label.paint(c, Offset(i * w + (w - label.width) / 2, h + 6));
      run += isTotal ? 0 : v;
    }
  }

  @override
  bool shouldRepaint(_WaterfallPainter o) => o.t != t;
}

// ------------------------------------------------------------------ 3 Ring mit Mitte

/// Ringdiagramm (Donut) mit Wert in der Mitte.
class DonutChart extends StatelessWidget {
  const DonutChart({super.key, required this.parts, required this.center, this.caption = '', this.size = 140});
  final List<(String, double, Color)> parts;
  final String center;
  final String caption;
  final double size;

  @override
  Widget build(BuildContext context) => Grow(
        builder: (t) => SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _DonutPainter(parts, t),
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                if (caption.isNotEmpty) Text(caption, style: const TextStyle(color: Ks.muted, fontSize: 10)),
              ]),
            ),
          ),
        ),
      );
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.parts, this.t);
  final List<(String, double, Color)> parts;
  final double t;

  @override
  void paint(Canvas c, Size s) {
    final total = parts.fold<double>(0, (a, b) => a + b.$2);
    final rect = Offset.zero & s;
    var start = -math.pi / 2;
    for (final p in parts) {
      final sweep = p.$2 / total * 2 * math.pi * t;
      c.drawArc(rect.deflate(10), start + 0.03, math.max(0, sweep - 0.06), false, Paint()
        ..color = p.$3
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.butt);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter o) => o.t != t;
}

// ------------------------------------------------------------------ 4 Tacho

/// Tacho (Gauge) für einen Wert 0 bis 100, mit Zeiger.
class GaugeMeter extends StatelessWidget {
  const GaugeMeter({super.key, required this.value, required this.label, this.width = 180});
  final int value;
  final String label;
  final double width;

  @override
  Widget build(BuildContext context) => Grow(
        ms: 1200,
        builder: (t) => SizedBox(
          width: width,
          height: width * 0.62,
          child: CustomPaint(
            painter: _GaugePainter(value * t),
            child: Align(
              alignment: const Alignment(0, 0.85),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('${(value * t).round()}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                Text(label, style: const TextStyle(color: Ks.muted, fontSize: 11)),
              ]),
            ),
          ),
        ),
      );
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.v);
  final double v;

  @override
  void paint(Canvas c, Size s) {
    final r = s.width / 2 - 10;
    final center = Offset(s.width / 2, s.height - 6);
    final rect = Rect.fromCircle(center: center, radius: r);
    const segs = [(0.0, 0.5, Ks.red), (0.5, 0.75, Ks.warn), (0.75, 1.0, Ks.lime)];
    for (final (a, b, col) in segs) {
      c.drawArc(rect, math.pi + a * math.pi, (b - a) * math.pi - 0.02, false, Paint()
        ..color = col.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12);
    }
    final ang = math.pi + v / 100 * math.pi;
    final tip = center + Offset(math.cos(ang), math.sin(ang)) * (r - 16);
    c.drawLine(center, tip, Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round);
    c.drawCircle(center, 6, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_GaugePainter o) => o.v != v;
}

// ------------------------------------------------------------------ 5 Kalender Heatmap

/// Kalender Heatmap wie bei GitHub: ein Kästchen je Tag, je dunkler, desto mehr.
class CalendarHeatmap extends StatelessWidget {
  const CalendarHeatmap({super.key, required this.counts, this.weeks = 12});

  /// Anzahl je Tag (nur das Datum zählt).
  final Map<DateTime, int> counts;
  final int weeks;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final end = DateTime(today.year, today.month, today.day);
    final start = end.subtract(Duration(days: weeks * 7 - 1 + (end.weekday - 1)));
    final max = counts.values.fold<int>(1, math.max);
    return LayoutBuilder(builder: (context, box) {
      final cell = math.min(14.0, (box.maxWidth - 20) / (weeks + 1) - 3);
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [
          for (final d in ['Mo', '', 'Mi', '', 'Fr', '', 'So'])
            SizedBox(height: cell + 3, width: 20, child: Text(d, style: const TextStyle(color: Ks.muted, fontSize: 8))),
        ]),
        for (var w = 0; w <= weeks; w++)
          Column(children: [
            for (var d = 0; d < 7; d++)
              Builder(builder: (context) {
                final day = start.add(Duration(days: w * 7 + d));
                if (day.isAfter(end)) return SizedBox(width: cell + 3, height: cell + 3);
                final n = counts[DateTime(day.year, day.month, day.day)] ?? 0;
                return Tooltip(
                  message: '${day.day}.${day.month}.: $n',
                  child: Container(
                    width: cell,
                    height: cell,
                    margin: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      color: n == 0 ? Colors.white10 : Ks.lime.withValues(alpha: 0.25 + 0.75 * n / max),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                );
              }),
          ]),
      ]);
    });
  }
}

// ------------------------------------------------------------------ 6 Schlagwortwolke

/// Schlagwortwolke: häufige Begriffe größer.
class WordCloud extends StatelessWidget {
  const WordCloud({super.key, required this.words, this.onTap});
  final Map<String, int> words;
  final ValueChanged<String>? onTap;

  @override
  Widget build(BuildContext context) {
    final max = words.values.fold<int>(1, math.max);
    final list = words.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    return Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
      for (final (i, e) in list.indexed)
        GestureDetector(
          onTap: onTap == null ? null : () => onTap!(e.key),
          child: Text(
            e.key,
            style: TextStyle(
              fontSize: 12 + 14 * e.value / max,
              fontWeight: e.value == max ? FontWeight.w800 : FontWeight.w600,
              color: _palette[i % _palette.length].withValues(alpha: 0.55 + 0.45 * e.value / max),
            ),
          ),
        ),
    ]);
  }
}

// ------------------------------------------------------------------ 7 Gantt

/// Gantt Balken: Aufgaben auf einer Zeitachse bis zur Abgabe.
class GanttChart extends StatelessWidget {
  const GanttChart({super.key, required this.rows, required this.start, required this.end});

  /// Titel, Beginn, Ende, Farbe.
  final List<(String, DateTime, DateTime, Color)> rows;
  final DateTime start;
  final DateTime end;

  @override
  Widget build(BuildContext context) {
    final span = end.difference(start).inHours.toDouble();
    final now = DateTime.now();
    return Grow(
      builder: (t) => LayoutBuilder(builder: (context, box) {
        const labelW = 110.0;
        final w = box.maxWidth - labelW;
        final nowX = (now.difference(start).inHours / span).clamp(0.0, 1.0) * w;
        return Stack(children: [
          Column(children: [
            for (final r in rows)
              SizedBox(
                height: 24,
                child: Row(children: [
                  SizedBox(
                    width: labelW,
                    child: Text(r.$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Ks.soft, fontSize: 11)),
                  ),
                  Expanded(
                    child: Stack(children: [
                      Positioned(
                        left: (r.$2.difference(start).inHours / span).clamp(0.0, 1.0) * w,
                        width: math.max(6, (r.$3.difference(r.$2).inHours / span) * w * t),
                        top: 6,
                        height: 12,
                        child: DecoratedBox(decoration: BoxDecoration(color: r.$4, borderRadius: BorderRadius.circular(6))),
                      ),
                    ]),
                  ),
                ]),
              ),
          ]),
          Positioned(
            left: labelW + nowX,
            top: 0,
            bottom: 0,
            child: Container(width: 2, color: Ks.red.withValues(alpha: 0.8)),
          ),
        ]);
      }),
    );
  }
}

// ------------------------------------------------------------------ 8 Aktivitätsringe

/// Aktivitätsringe wie bei Fitness Apps: mehrere Fortschritte ineinander.
class ActivityRings extends StatelessWidget {
  const ActivityRings({super.key, required this.rings, this.size = 120});

  /// Bezeichnung, Anteil 0 bis 1, Farbe.
  final List<(String, double, Color)> rings;
  final double size;

  @override
  Widget build(BuildContext context) => Row(children: [
        Grow(ms: 1400, builder: (t) => CustomPaint(size: Size.square(size), painter: _RingsPainter(rings, t))),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final r in rings)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  Container(width: 10, height: 10, decoration: BoxDecoration(color: r.$3, shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(r.$1, style: const TextStyle(color: Ks.soft, fontSize: 12))),
                  Text('${(r.$2 * 100).round()} %', style: TextStyle(color: r.$3, fontWeight: FontWeight.w800, fontSize: 12)),
                ]),
              ),
          ]),
        ),
      ]);
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.rings, this.t);
  final List<(String, double, Color)> rings;
  final double t;

  @override
  void paint(Canvas c, Size s) {
    const stroke = 12.0;
    for (final (i, r) in rings.indexed) {
      final rect = (Offset.zero & s).deflate(stroke / 2 + i * (stroke + 3));
      c.drawArc(rect, 0, 2 * math.pi, false, Paint()
        ..color = r.$3.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke);
      c.drawArc(rect, -math.pi / 2, 2 * math.pi * r.$2.clamp(0, 1) * t, false, Paint()
        ..color = r.$3
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(_RingsPainter o) => o.t != t;
}

// ------------------------------------------------------------------ 9 Bullet Chart

/// Bullet Chart: Wert gegen eure Grenze, mit Bereichen gut, knapp, zu hoch.
class BulletBar extends StatelessWidget {
  const BulletBar({super.key, required this.label, required this.value, required this.limit, required this.max, this.unit = '%'});
  final String label;
  final double value;
  final double limit;
  final double max;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final over = value > limit;
    return Grow(
      builder: (t) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(label, style: const TextStyle(color: Ks.soft, fontSize: 12))),
          Text('${_n(value)} $unit  ·  Grenze ${_n(limit)} $unit',
              style: TextStyle(color: over ? Ks.red : Ks.lime, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 4),
        LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth;
          return SizedBox(
            height: 18,
            child: Stack(children: [
              Row(children: [
                Container(width: w * limit / max * 0.8, color: Ks.lime.withValues(alpha: 0.12)),
                Container(width: w * limit / max * 0.2, color: Ks.warn.withValues(alpha: 0.14)),
                Expanded(child: Container(color: Ks.red.withValues(alpha: 0.12))),
              ]),
              Positioned(
                left: 0,
                top: 5,
                height: 8,
                width: w * (value / max).clamp(0, 1) * t,
                child: DecoratedBox(decoration: BoxDecoration(color: over ? Ks.red : Ks.lime, borderRadius: BorderRadius.circular(4))),
              ),
              Positioned(left: w * limit / max - 1, top: 0, bottom: 0, child: Container(width: 3, color: Colors.white)),
            ]),
          );
        }),
      ]),
    );
  }

  static String _n(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1).replaceAll('.', ',');
}

// ------------------------------------------------------------------ 10 Trichter

/// Trichter: wie viele Ausschreibungen in jeder Stufe übrig bleiben.
class FunnelChart extends StatelessWidget {
  const FunnelChart({super.key, required this.stages, this.colors, this.onTap, this.selected});
  final List<(String, int)> stages;
  final List<Color>? colors;
  final ValueChanged<int>? onTap;
  final int? selected;

  @override
  Widget build(BuildContext context) {
    final max = stages.map((s) => s.$2).fold<int>(1, math.max).toDouble();
    return Grow(
      builder: (t) => Column(children: [
        for (final (i, s) in stages.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth * (0.45 + 0.55 * s.$2 / max) * (0.4 + 0.6 * t);
              final c = colors?[i] ?? _palette[i % _palette.length];
              final on = selected == i;
              return Center(
                child: GestureDetector(
                  onTap: onTap == null ? null : () => onTap!(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: w,
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: c.withValues(alpha: on ? 1 : 0.85),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: on ? Colors.white : Colors.transparent, width: 2),
                      boxShadow: on ? [BoxShadow(color: c.withValues(alpha: 0.6), blurRadius: 12)] : null,
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Flexible(
                        child: Text('${s.$1}  ${s.$2}',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Ks.navy, fontWeight: FontWeight.w800, fontSize: 12)),
                      ),
                      if (onTap != null) const Icon(Icons.chevron_right_rounded, size: 16, color: Ks.navy),
                    ]),
                  ),
                ),
              );
            }),
          ),
      ]),
    );
  }
}

// ------------------------------------------------------------------ 11 Sankey

/// Sankey Fluss: Teile einer Ausschreibung fließen zu Personen.
class SankeyFlow extends StatelessWidget {
  const SankeyFlow({super.key, required this.links, this.height = 180});

  /// Von, nach, Gewicht.
  final List<(String, String, double)> links;
  final double height;

  @override
  Widget build(BuildContext context) =>
      Grow(builder: (t) => CustomPaint(size: Size(double.infinity, height), painter: _SankeyPainter(links, t)));
}

class _SankeyPainter extends CustomPainter {
  _SankeyPainter(this.links, this.t);
  final List<(String, String, double)> links;
  final double t;

  @override
  void paint(Canvas c, Size s) {
    final left = <String, double>{};
    final right = <String, double>{};
    for (final l in links) {
      left[l.$1] = (left[l.$1] ?? 0) + l.$3;
      right[l.$2] = (right[l.$2] ?? 0) + l.$3;
    }
    final total = links.fold<double>(0, (a, b) => a + b.$3);
    const gap = 6.0;
    double scale(Map<String, double> m) => (s.height - gap * (m.length - 1)) / total;
    Map<String, double> tops(Map<String, double> m) {
      final out = <String, double>{};
      var y = 0.0;
      for (final e in m.entries) {
        out[e.key] = y;
        y += e.value * scale(m) + gap;
      }
      return out;
    }

    final lt = tops(left), rt = tops(right);
    final lOff = {for (final k in left.keys) k: 0.0}, rOff = {for (final k in right.keys) k: 0.0};
    const nodeW = 8.0;
    final x0 = s.width * 0.32, x1 = s.width * 0.68;
    final colors = {for (final (i, k) in left.keys.indexed) k: _palette[i % _palette.length]};
    for (final l in links) {
      final hL = l.$3 * scale(left), hR = l.$3 * scale(right);
      final yL = lt[l.$1]! + lOff[l.$1]!, yR = rt[l.$2]! + rOff[l.$2]!;
      lOff[l.$1] = lOff[l.$1]! + hL;
      rOff[l.$2] = rOff[l.$2]! + hR;
      final xm = x0 + (x1 - x0) * t;
      final p = Path()
        ..moveTo(x0 + nodeW, yL)
        ..cubicTo((x0 + xm) / 2 + 20, yL, (x0 + xm) / 2 - 20, yR, xm, yR)
        ..lineTo(xm, yR + hR)
        ..cubicTo((x0 + xm) / 2 - 20, yR + hR, (x0 + xm) / 2 + 20, yL + hL, x0 + nodeW, yL + hL)
        ..close();
      c.drawPath(p, Paint()..color = colors[l.$1]!.withValues(alpha: 0.35));
    }
    for (final e in left.entries) {
      c.drawRect(Rect.fromLTWH(x0, lt[e.key]!, nodeW, e.value * scale(left)), Paint()..color = colors[e.key]!);
      final tp = _text(e.key, color: Ks.soft);
      tp.paint(c, Offset(x0 - tp.width - 6, lt[e.key]! + e.value * scale(left) / 2 - tp.height / 2));
    }
    for (final e in right.entries) {
      c.drawRect(Rect.fromLTWH(x1, rt[e.key]!, nodeW, e.value * scale(right)), Paint()..color = Colors.white70);
      final tp = _text(e.key, color: Ks.soft);
      tp.paint(c, Offset(x1 + nodeW + 6, rt[e.key]! + e.value * scale(right) / 2 - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_SankeyPainter o) => o.t != t;
}

// ------------------------------------------------------------------ 12 Blasendiagramm

/// Blasendiagramm: Frist (x) gegen Passung (y), Größe nach Auftragswert.
class BubbleChart extends StatelessWidget {
  const BubbleChart({super.key, required this.points, this.height = 200, this.onTap, this.colors});

  /// Farbe je Blase, sonst nach Passung.
  final List<Color>? colors;

  /// Bezeichnung, Tage bis Frist, Passung, Wert in Mio.
  final List<(String, double, double, double)> points;
  final double height;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) => Grow(
        builder: (t) => LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth;
          final maxX = points.map((p) => p.$2).fold<double>(1, math.max);
          final maxV = points.map((p) => p.$4).fold<double>(0.1, math.max);
          final minS = points.map((p) => p.$3).fold<double>(100, math.min);
          final maxS = points.map((p) => p.$3).fold<double>(0, math.max);
          const pad = 30.0;
          return SizedBox(
            height: height,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(child: CustomPaint(painter: _AxesPainter())),
              // Große Blasen zuerst, damit kleine obenauf liegen und antippbar bleiben.
              for (final (i, p) in (points.indexed.toList()..sort((a, b) => b.$2.$4.compareTo(a.$2.$4))))
                Builder(builder: (context) {
                  final d = (14 + 34 * math.sqrt(p.$4 / maxV)) * t;
                  final x = pad + (w - 2 * pad) * p.$2 / maxX;
                  final y = pad + (height - 2 * pad - 12) * (1 - (p.$3 - minS) / math.max(1, maxS - minS));
                  return Positioned(
                    left: x - d / 2,
                    top: y - d / 2,
                    child: GestureDetector(
                      onTap: onTap == null ? null : () => onTap!(i),
                      child: Tooltip(
                        message: '${p.$1}: ${p.$3.round()} Passung, ${p.$2.round()} Tage',
                        child: Container(
                          width: d,
                          height: d,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: (colors?[i] ?? (p.$3 >= 80 ? Ks.lime : p.$3 >= 65 ? Ks.blue : Ks.muted)).withValues(alpha: 0.7),
                            border: Border.all(color: Colors.white24),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              const Positioned(left: 0, bottom: 0, child: Text('Frist bald', style: TextStyle(color: Ks.muted, fontSize: 9))),
              const Positioned(right: 0, bottom: 0, child: Text('Frist später', style: TextStyle(color: Ks.muted, fontSize: 9))),
              const Positioned(left: 0, top: 0, child: Text('hohe Passung', style: TextStyle(color: Ks.muted, fontSize: 9))),
            ]),
          );
        }),
      );
}

class _AxesPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = Colors.white12;
    for (var i = 1; i < 4; i++) {
      c.drawLine(Offset(0, s.height * i / 4), Offset(s.width, s.height * i / 4), p);
    }
  }

  @override
  bool shouldRepaint(_AxesPainter o) => false;
}
