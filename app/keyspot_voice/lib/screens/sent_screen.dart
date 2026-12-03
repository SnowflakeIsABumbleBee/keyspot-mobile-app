import 'package:material_ui/material_ui.dart';

import '../logic/app_state.dart';
import '../theme.dart';
import '../widgets/fx.dart';
import '../widgets/viz.dart';
import '../widgets/widgets.dart';

class SentScreen extends StatelessWidget {
  const SentScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final people = {for (final e in state.sent) e.item.person.initials}.toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Row(children: [
          const Expanded(
            child: Text('Verteilt', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
          ),
          if (people.isNotEmpty) AvatarStack(people),
        ]),
        const Text('Was du per Sprache verteilt hast. Im Prototyp geht nichts raus.', style: mutedStyle),
        const SizedBox(height: 16),
        if (state.sent.isEmpty)
          GlassPanel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.forward_to_inbox_rounded, color: Ks.lime, size: 32),
              const SizedBox(height: 8),
              const Text('Noch nichts verteilt', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 4),
              const Text('Sag zum Beispiel „Schick die Haftung an Recht und Los 2 an Jonas“.',
                  style: TextStyle(color: Ks.soft, fontSize: 13)),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () => state.handle('Schick die Haftung an Recht und Los 2 an Jonas'),
                child: const Text('Beispiel ausprobieren'),
              ),
            ]),
          )
        else ...[
          GlassPanel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('WAS WOHIN GING', style: kicker),
              const SizedBox(height: 10),
              SankeyFlow(links: _flows()),
            ]),
          ),
          const SizedBox(height: 14),
          // Zeitleiste: jede Aufgabe ein Punkt, verbunden durch eine Linie.
          for (final (i, e) in state.sent.indexed)
            Stagger(
              index: i,
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SizedBox(
                    width: 28,
                    child: Column(children: [
                      Container(
                        width: 14,
                        height: 14,
                        margin: const EdgeInsets.only(top: 18),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i % 3 == 2 ? Ks.lime : Ks.blue,
                          boxShadow: [BoxShadow(color: (i % 3 == 2 ? Ks.lime : Ks.blue).withValues(alpha: 0.5), blurRadius: 8)],
                        ),
                      ),
                      if (i < state.sent.length - 1) Expanded(child: Container(width: 2, color: Ks.line)),
                    ]),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassPanel(
                        radius: 16,
                        padding: const EdgeInsets.all(12),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(e.item.part.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                              const SizedBox(height: 2),
                              Text('${e.tender}, ${_hhmm(e.time)} Uhr', style: const TextStyle(color: Ks.muted, fontSize: 12)),
                              const SizedBox(height: 6),
                              Tag(i % 3 == 2 ? 'gelesen' : 'zugestellt', ok: true),
                            ]),
                          ),
                          Avatar(e.item.person.initials),
                          const SizedBox(width: 8),
                          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(e.item.person.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            Text(e.item.person.team, style: mutedStyle),
                          ]),
                        ]),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: () {
              final backup = [...state.sent];
              state.clearSent();
              // Rückgängig in der Meldung statt Sicherheitsabfrage.
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(
                  content: const Text('Liste geleert'),
                  action: SnackBarAction(label: 'Rückgängig', textColor: Ks.navy, onPressed: () => state.restoreSent(backup)),
                ));
            },
            icon: const Icon(Icons.delete_sweep_outlined),
            style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Ks.line)),
            label: const Text('Liste leeren'),
          ),
        ],
      ],
    );
  }

  List<(String, String, double)> _flows() {
    final m = <(String, String), double>{};
    for (final e in state.sent) {
      final k = (e.tender.split(',').first, e.item.person.team);
      m[k] = (m[k] ?? 0) + 1;
    }
    return [for (final e in m.entries) (e.key.$1, e.key.$2, e.value)];
  }

  static String _hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}
