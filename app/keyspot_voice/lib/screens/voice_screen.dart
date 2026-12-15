import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../logic/app_state.dart';
import '../theme.dart';
import '../widgets/detail.dart';
import '../widgets/fx2.dart';
import '../widgets/viz.dart';
import '../widgets/widgets.dart';

/// Stimmtest, Vorlesen und Datenschutz Schalter.
class VoiceScreen extends StatelessWidget {
  const VoiceScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final r = s.trainingResult;
    final sentence = trainingSentences[s.trainingIndex];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        const ScreenHeader(title: 'Stimme', what: 'Soll keyspot vorlesen, und wie schnell? Hier stellst du es ein.'),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: s.readAloud,
                  onChanged: s.setReadAloud,
                  activeThumbColor: Ks.navy,
                  activeTrackColor: Ks.lime,
                  title: const Text('Antworten vorlesen', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: const Text('Jede Karte wird gesprochen, auch im Fahrmodus.', style: TextStyle(color: Ks.muted, fontSize: 12)),
                ),
                const Divider(color: Ks.line, height: 1),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: false,
                  onChanged: (_) => s.toast('Im Prototyp gibt es keine Audioaufnahme. Die App bekommt nur den erkannten Text, nie den Ton.'),
                  title: const Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Aufnahmen speichern', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      Tag('nicht im Prototyp'),
                    ],
                  ),
                  subtitle: const Text(
                    'Standard aus. Gespeichert wird nur der erkannte Text, auf diesem Gerät.',
                    style: TextStyle(color: Ks.muted, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Expanded(child: Text('Tempo beim Vorlesen', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                Text('${(s.speechRate * 2).toStringAsFixed(1)} x', style: const TextStyle(color: Ks.lime, fontWeight: FontWeight.w900, fontSize: 18)),
              ]),
              const SizedBox(height: 8),
              SegmentedButton<double>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: Ks.lime,
                  selectedForegroundColor: Ks.navy,
                  foregroundColor: Ks.soft,
                  side: const BorderSide(color: Ks.line),
                ),
                segments: const [
                  ButtonSegment(value: 0.35, label: Text('Ruhig')),
                  ButtonSegment(value: 0.5, label: Text('Normal')),
                  ButtonSegment(value: 0.65, label: Text('Zügig')),
                ],
                selected: {[0.35, 0.5, 0.65].reduce((a, b) => (a - s.speechRate).abs() < (b - s.speechRate).abs() ? a : b)},
                onSelectionChanged: (v) => s.setRate(v.first),
              ),
              Slider(
                value: s.speechRate,
                min: 0.3,
                max: 0.8,
                divisions: 10,
                activeColor: Ks.lime,
                label: s.speechRate.toStringAsFixed(2),
                onChanged: s.setRate,
              ),
              OutlinedButton(
                onPressed: () => s.sayNow('Frist ${demoDateWords('15.01.2027')}, noch ${tenderById('t1')?.daysLeft ?? 0} Tage. Vertragsstrafe über eurer Grenze.'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Ks.line),
                ),
                child: const Text('Probe hören'),
              ),
              const SizedBox(height: 6),
              const Text(
                'Die Stimme kommt vom Handy. Auf Android unter Einstellungen, Bedienungshilfen, Sprachausgabe.',
                style: TextStyle(color: Ks.muted, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        DetailSection(
          state: s,
          icon: Icons.spellcheck_rounded,
          title: 'Stimmtest',
          hint: 'Prüfen, ob keyspot deine Fachbegriffe versteht',
          child: Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Stimmtest mit keyspot Begriffen', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  Tag(s.voice.sttAvailable ? 'echt' : 'simuliert', ok: s.voice.sttAvailable),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Lies den Satz vor. Grün wurde erkannt, rot nicht. Was rot ist, kommt ins eigene Wörterbuch. Das bringt mehr als Stimmtraining.',
                style: TextStyle(color: Ks.soft, fontSize: 13),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(12)),
                child: r == null
                    ? Text(sentence, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500))
                    : Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          for (var i = 0; i < r.words.length; i++)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                              decoration: BoxDecoration(
                                color: (r.recognized[i] ? Ks.lime : Ks.red).withValues(alpha: r.recognized[i] ? 0.18 : 0.28),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(r.words[i], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 6),
              Text('Erkannt: ${s.trainingHeard.isEmpty ? '…' : s.trainingHeard}', style: const TextStyle(color: Ks.muted, fontSize: 12)),
              if (r != null) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      '${r.percent} %',
                      style: const TextStyle(color: Ks.lime, fontSize: 28, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        r.missed.isEmpty ? 'Alles erkannt' : 'Fürs Wörterbuch: ${r.missed.take(4).join(', ')}',
                        style: const TextStyle(color: Ks.soft, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: s.pressTraining,
                      style: FilledButton.styleFrom(backgroundColor: Ks.lime, foregroundColor: Ks.navy),
                      child: Text(s.listening && s.trainingMode ? 'Fertig' : 'Satz vorsprechen'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: s.nextTraining,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Ks.line),
                      ),
                      child: const Text('Nächster Satz'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        ),
        DetailSection(
          state: s,
          icon: Icons.tune_rounded,
          title: 'Stimm Konsole',
          hint: 'Technik im Blick: Erkennung, Tempo, Datenschutz',
          onlyFrom: Detail.normal,
          child: NeonPanel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: Text('STIMM KONSOLE', style: kicker)),
              LivePill(
                text: s.listening ? 'hört zu' : 'bereit',
                icon: s.listening ? Icons.graphic_eq_rounded : Icons.power_settings_new_rounded,
              ),
            ]),
            const SizedBox(height: 12),
            Equalizer(active: s.listening),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: Column(children: [
                  GaugeMeter(value: r?.percent ?? 0, label: '', width: 150),
                  const SizedBox(height: 4),
                  Text(r == null ? 'Noch kein Stimmtest' : 'Zuletzt erkannt',
                      style: const TextStyle(color: Ks.muted, fontSize: 11)),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _stat(Icons.hearing_rounded, 'Erkennung', s.server.available ? 'Whisper am PC' : s.voice.sttAvailable ? 'auf dem Handy' : 'simuliert',
                      s.server.available || s.voice.sttAvailable),
                  _stat(Icons.record_voice_over_rounded, 'Vorlesen', s.readAloud ? 'an' : 'aus', s.readAloud),
                  _stat(Icons.speed_rounded, 'Tempo', '${(s.speechRate * 2).toStringAsFixed(1)} x', true),
                  _stat(Icons.lock_rounded, 'Ton gespeichert', 'nie', true),
                ]),
              ),
            ]),
          ]),
        ),
        ),
      ],
    );
  }

  Widget _stat(IconData icon, String label, String value, bool ok) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Icon(icon, size: 16, color: ok ? Ks.lime : Ks.warn),
          const SizedBox(width: 6),
          Expanded(child: Text(label, style: const TextStyle(color: Ks.muted, fontSize: 11))),
          Text(value, style: TextStyle(color: ok ? Colors.white : Ks.warn, fontSize: 11, fontWeight: FontWeight.w700)),
        ]),
      );
}
