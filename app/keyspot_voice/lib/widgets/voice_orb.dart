import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../logic/app_state.dart';
import '../theme.dart';

/// Was die Kugel gerade zeigt.
enum OrbMode { idle, listening, thinking, speaking }

/// Sprachkugel im Stil der neuen Sprachassistenten: eine weiche Form, die
/// zwischen Kreis und Blütenform wechselt (Formwechsel aus Material 3
/// Expressive), mit Leuchten und einem Punktekranz für das Weckwort.
/// Beim Zuhören folgt sie der Lautstärke, beim Nachdenken dreht sie sich
/// wie der neue Ladeindikator, beim Vorlesen atmet sie im Sprechtakt.
class VoiceOrb extends StatefulWidget {
  const VoiceOrb({super.key, required this.state, required this.onPressed, this.size = 200});

  final AppState state;
  final VoidCallback onPressed;
  final double size;

  @override
  State<VoiceOrb> createState() => _VoiceOrbState();
}

class _VoiceOrbState extends State<VoiceOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: const Duration(seconds: 60));

  // Weiche Übergänge zwischen den Zuständen.
  double _lobes = 6, _amp = 0.025, _level = 0, _glow = 0.3;

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  OrbMode get _mode {
    final s = widget.state;
    if (s.listening) return OrbMode.listening;
    if (s.thinking) return OrbMode.thinking;
    if (s.voice.speaking) return OrbMode.speaking;
    if (s.conversation) return OrbMode.listening;
    return OrbMode.idle;
  }

  /// Läuft nur, wenn sich etwas bewegt. In Ruhe steht die Kugel still,
  /// das spart Akku.
  void _syncClock() {
    final busy = _mode != OrbMode.idle || widget.state.wakeWord;
    if (busy && !_clock.isAnimating) _clock.repeat();
  }

  void _maybeRest(OrbMode mode) {
    final settled = (_amp - 0.025).abs() < 0.002 && (_lobes - 6).abs() < 0.05 && (_glow - 0.3).abs() < 0.01;
    if (mode == OrbMode.idle && !widget.state.wakeWord && settled && _clock.isAnimating) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _mode == OrbMode.idle && !widget.state.wakeWord) _clock.stop();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    _syncClock();
    final size = widget.size;
    return Semantics(
      button: true,
      label: widget.state.conversation ? 'Gespräch beenden' : widget.state.listening ? 'Fertig, Zuhören beenden' : 'Sprechen',
      child: GestureDetector(
        onTap: widget.onPressed,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: size * 1.45,
          height: size * 1.45,
          child: AnimatedBuilder(
            animation: _clock,
            builder: (context, _) {
              final mode = _mode;
              final t = _clock.value * 60; // Sekunden
              // Zielwerte je Zustand.
              final (lobes, amp, glow) = switch (mode) {
                OrbMode.idle => (6.0, 0.025, 0.30),
                OrbMode.listening => (7.0, 0.03 + 0.012 * widget.state.level, 0.55 + 0.04 * widget.state.level),
                OrbMode.thinking => (9.0, 0.07, 0.6),
                OrbMode.speaking => (5.0, 0.05 + 0.04 * math.sin(t * 9).abs(), 0.7),
              };
              _lobes += (lobes - _lobes) * 0.08;
              _amp += (amp - _amp) * 0.15;
              _glow += (glow - _glow) * 0.1;
              _level += (widget.state.level - _level) * 0.3;
              _maybeRest(mode);
              return CustomPaint(
                painter: _OrbPainter(
                  t: t,
                  lobes: _lobes,
                  amp: _amp,
                  glow: _glow,
                  mode: mode,
                  wake: widget.state.wakeWord,
                  level: _level,
                ),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                    child: Icon(
                      key: ValueKey(mode),
                      switch (mode) {
                        OrbMode.listening => Icons.stop_rounded,
                        OrbMode.thinking => Icons.auto_awesome_rounded,
                        OrbMode.speaking => Icons.graphic_eq_rounded,
                        OrbMode.idle => Icons.mic_rounded,
                      },
                      size: size * 0.26,
                      color: Ks.navy,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter({
    required this.t,
    required this.lobes,
    required this.amp,
    required this.glow,
    required this.mode,
    required this.wake,
    required this.level,
  });

  final double t, lobes, amp, glow, level;
  final OrbMode mode;
  final bool wake;

  Path _shape(Offset c, double r, double rot, double a, double n) {
    final p = Path();
    const steps = 120;
    for (var i = 0; i <= steps; i++) {
      final th = 2 * math.pi * i / steps;
      final rr = r * (1 + a * math.cos(n * (th + rot)));
      final pt = c + Offset(math.cos(th), math.sin(th)) * rr;
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 1.45 / 2;

    // Leuchten hinter der Kugel.
    canvas.drawCircle(
      c,
      r * 1.25,
      Paint()
        ..shader = RadialGradient(colors: [
          Ks.lime.withValues(alpha: 0.35 * glow),
          Ks.blue.withValues(alpha: 0.18 * glow),
          Colors.transparent,
        ], stops: const [0.0, 0.55, 1.0]).createShader(Rect.fromCircle(center: c, radius: r * 1.4)),
    );

    final spin = switch (mode) {
      OrbMode.thinking => t * 1.6,
      OrbMode.speaking => t * 0.4,
      _ => t * 0.12,
    };

    // Zweite, durchsichtige Form versetzt dahinter: wirkt räumlich.
    canvas.drawPath(
      _shape(c, r * 1.04, -spin * 0.7, amp * 1.3, (lobes - 1).clamp(3, 12)),
      Paint()..color = Ks.blue.withValues(alpha: 0.25),
    );

    final body = _shape(c, r, spin, amp, lobes);
    canvas.drawPath(
      body,
      Paint()
        ..shader = SweepGradient(
          transform: GradientRotation(t * 0.5),
          colors: const [Ks.lime, Color(0xFFE9FFC9), Color(0xFF7FE3FF), Ks.lime],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    // Glanzlicht oben links.
    canvas.drawPath(
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.5),
          radius: 0.9,
          colors: [Colors.white.withValues(alpha: 0.55), Colors.white.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // Punktekranz: Weckwort ist an, die App hört auf „keyspot“.
    if (wake || mode == OrbMode.listening) {
      const dots = 36;
      for (var i = 0; i < dots; i++) {
        final th = 2 * math.pi * i / dots + t * 0.25;
        final wobble = mode == OrbMode.listening
            ? (level / 10) * (0.5 + 0.5 * math.sin(i * 1.3 + t * 8))
            : 0.25 + 0.25 * math.sin(i * 0.7 + t * 2);
        final rr = r * (1.22 + 0.1 * wobble);
        canvas.drawCircle(
          c + Offset(math.cos(th), math.sin(th)) * rr,
          1.6 + 1.6 * wobble,
          Paint()..color = (mode == OrbMode.listening ? Ks.lime : Ks.soft).withValues(alpha: 0.35 + 0.5 * wobble),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_OrbPainter old) => true;
}
