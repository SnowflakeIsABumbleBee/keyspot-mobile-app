import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/app_state.dart';
import '../theme.dart';
import '../widgets/widgets.dart';

/// Drei kurze Fragen beim ersten Start. Daraus ergibt sich die Ansicht.
/// Standard ist Einfach, jederzeit im Profil änderbar.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.state});
  final AppState state;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Q {
  const _Q(this.title, this.why, this.answers);
  final String title;
  final String why;

  /// Antwort, Erklärung, Punkte Richtung „Alles“.
  final List<(String, String, IconData, int)> answers;
}

const _questions = [
  _Q('Wie vertraut bist du mit Apps?', 'Damit die App nicht zu viel auf einmal zeigt.', [
    ('Eher wenig', 'Ich will, dass es einfach geht.', Icons.sentiment_satisfied_rounded, 0),
    ('Ganz normal', 'WhatsApp, Mail, Kalender, das passt.', Icons.smartphone_rounded, 1),
    ('Sehr', 'Ich probiere gern alles aus.', Icons.rocket_launch_rounded, 2),
  ]),
  _Q('Was brauchst du von der App?', 'Du kannst später jederzeit mehr aufklappen.', [
    ('Nur das Wichtigste', 'Fristen, was zu tun ist, fertig.', Icons.task_alt_rounded, 0),
    ('Etwas mehr', 'Mit Überblick, aber nicht überladen.', Icons.view_agenda_rounded, 1),
    ('Alle Details', 'Grafiken, Kalkulation, Zeitplan, alles offen.', Icons.insights_rounded, 2),
  ]),
  _Q('Wo nutzt du sie meistens?', 'Unterwegs zählt Sprache mehr als Lesen.', [
    ('Unterwegs, im Auto', 'Vor allem sprechen und zuhören.', Icons.directions_car_rounded, 0),
    ('Mal so, mal so', 'Zwischen Terminen kurz nachsehen.', Icons.swap_horiz_rounded, 1),
    ('Am Schreibtisch', 'Ich schaue mir alles in Ruhe an.', Icons.desktop_windows_rounded, 2),
  ]),
];

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  final _points = <int>[];

  /// Bei „Unterwegs, im Auto“ gewählt: am Ende gleich in den Fahrmodus.
  bool _drive = false;

  Detail get _result {
    final sum = _points.fold<int>(0, (a, b) => a + b);
    if (sum <= 2) return Detail.easy;
    if (sum <= 4) return Detail.normal;
    return Detail.profi;
  }

  void _answer(int points) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_step == 2) _drive = points == 0;
      _points.add(points);
      _step++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final done = _step >= _questions.length;
    return Scaffold(
      backgroundColor: Ks.navy,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              for (var i = 0; i < _questions.length; i++)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 5,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i < _step ? Ks.lime : Colors.white12,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 22),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                child: done ? _summary() : _question(_questions[_step]),
              ),
            ),
            if (!done)
              TextButton(
                onPressed: () => widget.state.finishOnboarding(Detail.easy),
                child: const Text('Überspringen, Einfach nehmen', style: TextStyle(color: Ks.soft)),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _question(_Q q) => Column(
        key: ValueKey(q.title),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('FRAGE ${_step + 1} VON ${_questions.length}', style: kicker),
          const SizedBox(height: 8),
          Text(q.title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.2)),
          const SizedBox(height: 6),
          Text(q.why, style: const TextStyle(color: Ks.soft, fontSize: 15)),
          const SizedBox(height: 22),
          for (final a in q.answers)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: Ks.card,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _answer(a.$4),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: Ks.line)),
                    child: Row(children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(color: Ks.lime.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
                        child: Icon(a.$3, color: Ks.lime),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(a.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                          const SizedBox(height: 2),
                          Text(a.$2, style: const TextStyle(color: Ks.muted, fontSize: 13)),
                        ]),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: Ks.soft),
                    ]),
                  ),
                ),
              ),
            ),
        ],
      );

  Widget _summary() {
    final r = _result;
    return Column(
      key: const ValueKey('summary'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('DEINE ANSICHT', style: kicker),
        const SizedBox(height: 8),
        Text(r.label, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Ks.lime)),
        const SizedBox(height: 6),
        Text(r.explain, style: const TextStyle(color: Ks.soft, fontSize: 16, height: 1.4)),
        const SizedBox(height: 18),
        const Text('Lieber anders?', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        SegmentedButton<Detail>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: Ks.lime,
            selectedForegroundColor: Ks.navy,
            foregroundColor: Ks.soft,
            side: const BorderSide(color: Ks.line),
            padding: const EdgeInsets.symmetric(horizontal: 6),
          ),
          segments: [for (final d in Detail.values) ButtonSegment(value: d, label: FittedBox(fit: BoxFit.scaleDown, child: Text(d.label, maxLines: 1, softWrap: false)))],
          selected: {r},
          onSelectionChanged: (v) => setState(() {
            // Punkte so setzen, dass die Wahl gilt.
            _points
              ..clear()
              ..addAll(switch (v.first) {
                Detail.easy => [0, 0, 0],
                Detail.normal => [1, 1, 1],
                Detail.profi => [2, 2, 2],
              });
          }),
        ),
        const SizedBox(height: 10),
        const Text('Ändern kannst du das jederzeit im Profil, oben rechts.', style: TextStyle(color: Ks.muted, fontSize: 13)),
        const SizedBox(height: 14),
        SwitchListTile(
          value: _drive,
          onChanged: (v) => setState(() => _drive = v),
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.directions_car_rounded, color: Ks.lime),
          title: const Text('Gleich im Fahrmodus starten', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: const Text('Nur sprechen und hören. Ein und aus jederzeit über das Autosymbol oben rechts.',
              style: TextStyle(color: Ks.muted, fontSize: 13)),
        ),
        const Spacer(),
        FilledButton(
          onPressed: () => widget.state.finishOnboarding(r, drive: _drive),
          style: FilledButton.styleFrom(
            backgroundColor: Ks.lime,
            foregroundColor: Ks.navy,
            padding: const EdgeInsets.symmetric(vertical: 16),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          child: const Text('Los geht es'),
        ),
      ],
    );
  }
}
