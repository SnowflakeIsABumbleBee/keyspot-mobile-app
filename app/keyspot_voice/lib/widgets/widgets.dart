import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../logic/app_state.dart';
import '../theme.dart';
import 'fx.dart';

/// Der große Sprechknopf. Pulsiert, solange zugehört wird.
class TalkButton extends StatefulWidget {
  const TalkButton({super.key, required this.listening, required this.onPressed, this.size = 190});

  final bool listening;
  final VoidCallback onPressed;
  final double size;

  @override
  State<TalkButton> createState() => _TalkButtonState();
}

class _TalkButtonState extends State<TalkButton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didUpdateWidget(TalkButton old) {
    super.didUpdateWidget(old);
    if (widget.listening && !_pulse.isAnimating) _pulse.repeat();
    if (!widget.listening) _pulse.stop();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Semantics(
      button: true,
      label: widget.listening ? 'Fertig, Zuhören beenden' : 'Sprechen',
      child: SizedBox(
        width: s + 60,
        height: s + 60,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) => Stack(
            alignment: Alignment.center,
            children: [
              if (widget.listening)
                for (final offset in [0.0, 0.5])
                  Builder(builder: (_) {
                    final v = (_pulse.value + offset) % 1.0;
                    return Container(
                      width: s * (1 + 0.28 * v),
                      height: s * (1 + 0.28 * v),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Ks.lime.withValues(alpha: 0.7 * (1 - v)), width: 2),
                      ),
                    );
                  })
              else
                Container(
                  width: s + 40,
                  height: s + 40,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Ks.lime.withValues(alpha: 0.05)),
                ),
              child!,
            ],
          ),
          child: GestureDetector(
            onTap: widget.onPressed,
            child: Container(
              width: s,
              height: s,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  center: const Alignment(-0.3, -0.4),
                  colors: widget.listening
                      ? const [Colors.white, Color(0xFFD9FFAD), Ks.lime]
                      : const [Color(0xFFE4FFBE), Ks.lime, Color(0xFFA9E85A)],
                ),
                boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 30, offset: Offset(0, 14))],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(widget.listening ? Icons.stop_rounded : Icons.mic_rounded, size: s * 0.36, color: Ks.navy),
                  const SizedBox(height: 4),
                  Text(
                    widget.listening ? 'FERTIG' : 'SPRECHEN',
                    style: const TextStyle(color: Ks.navy, fontWeight: FontWeight.w800, letterSpacing: 2, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Balken, die mit der Lautstärke mitgehen.
class LevelBars extends StatelessWidget {
  const LevelBars({super.key, required this.active, required this.level});
  final bool active;
  final double level;

  @override
  Widget build(BuildContext context) {
    // speech_to_text liefert grob -2 bis 10.
    final norm = ((level + 2) / 12).clamp(0.0, 1.0);
    return SizedBox(
      height: 30,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 14; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 4,
              height: active ? 6 + 22 * norm * (0.5 + 0.5 * math.sin(i * 1.7).abs()) : 6,
              decoration: BoxDecoration(
                color: Ks.lime.withValues(alpha: active ? 1 : 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}

Color toneColor(Tone t) => switch (t) {
      Tone.red => Ks.red,
      Tone.warn => Ks.warn,
      Tone.normal => Ks.lime,
    };

/// Eine Karte, eine Aussage.
class AnswerCard extends StatelessWidget {
  const AnswerCard({super.key, required this.card, required this.state, this.large = false});
  final InfoCard card;
  final AppState state;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 170),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Ks.line),
        gradient: const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [Color(0xE6022537), Color(0xBF004669)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(card.kicker.toUpperCase(),
                    style: const TextStyle(color: Ks.soft, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.4)),
                const SizedBox(height: 8),
                StreamText(card.big,
                    style: TextStyle(
                        fontSize: card.big.length > 70 ? (large ? 24 : 19) : (large ? 32 : 26),
                        fontWeight: card.big.length > 70 ? FontWeight.w600 : FontWeight.w700,
                        height: card.big.length > 70 ? 1.35 : 1.15)),
                if (card.small != null) ...[
                  const SizedBox(height: 8),
                  Text(card.small!, style: const TextStyle(color: Ks.soft, fontSize: 15)),
                ],
                if (card.source != null) ...[
                  const SizedBox(height: 12),
                  SourceChip(label: card.source!, state: state),
                ],
              ],
            ),
          ),
          Container(
            height: 3,
            decoration: BoxDecoration(
              gradient: card.tone == Tone.normal
                  ? const LinearGradient(colors: [Ks.lime, Ks.blue])
                  : null,
              color: card.tone == Tone.normal ? null : toneColor(card.tone),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fundstelle. Im echten Produkt öffnet sie das Dokument an der Stelle.
class SourceChip extends StatelessWidget {
  const SourceChip({super.key, required this.label, required this.state, this.prefix = 'Quelle: '});
  final String label;
  final String prefix;
  final AppState state;

  /// Kürzel der Fundstellen in Klartext.
  static const _docs = {
    'VB': 'Vergabebekanntmachung',
    'LV': 'Leistungsverzeichnis',
    'ITT': 'Aufforderung zur Angebotsabgabe',
    'NT': 'Nachtrag',
    'Vertrag': 'Vertragsentwurf',
    'Spez.': 'Technische Spezifikation',
    'Anlage': 'Anlage zur Ausschreibung',
    'D': 'Dokument aus dem Paket vom PC',
  };

  static String _docName(String label) {
    final first = label.split(' ').first;
    for (final e in _docs.entries) {
      if (first == e.key || (first.startsWith(e.key) && RegExp(r'^\d+$').hasMatch(first.substring(e.key.length)))) {
        final n = first.substring(e.key.length);
        return n.isEmpty ? e.value : '${e.value} $n';
      }
    }
    return label;
  }

  /// Kleines Blatt mit der Fundstelle. Im echten Produkt springt es direkt an die Stelle im Dokument.
  void _open(BuildContext context) {
    final page = RegExp(r'S\. ?[\d ,bis]+').firstMatch(label)?.group(0)?.trim();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Ks.navy,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.description_outlined, color: Ks.lime, size: 26),
              const SizedBox(width: 10),
              Expanded(child: Text(_docName(label), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
            ]),
            const SizedBox(height: 8),
            Text(page == null ? 'Fundstelle: $label' : 'Fundstelle: $label, Seite ${page.replaceFirst(RegExp(r'^S\. ?'), '')}',
                style: const TextStyle(color: Ks.soft, fontSize: 15)),
            const SizedBox(height: 12),
            const Text(
              'Im echten Produkt öffnet sich hier das Dokument direkt an dieser Stelle. '
              'Im Prototyp gibt es nur Demodaten, deshalb steht hier nur, woher die Angabe stammt.',
              style: TextStyle(color: Ks.muted, fontSize: 13, height: 1.4),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _open(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: Ks.soft.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.description_outlined, size: 13, color: Ks.soft),
          const SizedBox(width: 4),
          Flexible(
            child: Text('$prefix$label',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Ks.soft, fontSize: 12, fontWeight: FontWeight.w600, decoration: TextDecoration.underline,
                    decorationColor: Ks.soft)),
          ),
        ]),
      ),
    );
  }
}

/// Kreis mit Punktzahl, Farbe nach Passung.
class ScoreRing extends StatelessWidget {
  const ScoreRing({super.key, required this.score, this.size = 58});
  final int score;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = score >= 80 ? Ks.lime : score >= 60 ? Ks.warn : Ks.red;
    return SizedBox(
      width: size,
      height: size,
      // Füllt sich beim Erscheinen einmal auf.
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: score / 100),
        duration: const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => CustomPaint(
          painter: _RingPainter(v, color),
          child: Center(
            child: Semantics(
              label: 'Passung ${(v * 100).round()} von 100',
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('${(v * 100).round()}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17, height: 1)),
                if (size >= 52) const Text('Passung', style: TextStyle(color: Ks.muted, fontSize: 8, height: 1.3)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color);
  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = size.width * 0.1;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(r, 0, 2 * math.pi, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = stroke..color = Colors.white12);
    canvas.drawArc(r, -math.pi / 2, 2 * math.pi * value, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = stroke..strokeCap = StrokeCap.round..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}

/// Kleines Schild, zum Beispiel "Demo" oder "Vorschlag".
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.ok = false});
  final String text;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final c = ok ? Ks.lime : Ks.warn;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c.withValues(alpha: 0.35)),
      ),
      child: Text(text.toUpperCase(),
          style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1)),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar(this.initials, {super.key});
  final String initials;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: 17,
        backgroundColor: Ks.petrol,
        child: Text(initials, style: const TextStyle(color: Ks.soft, fontSize: 12, fontWeight: FontWeight.w700)),
      );
}

/// Abgerundete Fläche für Listen und Einstellungen.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(14)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Ks.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Ks.line),
        ),
        child: child,
      );
}

const kicker = TextStyle(color: Ks.lime, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.6);
const mutedStyle = TextStyle(color: Ks.muted, fontSize: 13);
