import 'package:material_ui/material_ui.dart';

import '../logic/app_state.dart';
import '../theme.dart';
import '../widgets/widgets.dart';

class SentScreen extends StatelessWidget {
  const SentScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        const Text('Verteilt', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const Text('Was du per Sprache verteilt hast. Im Prototyp geht nichts raus.', style: mutedStyle),
        const SizedBox(height: 12),
        if (state.sent.isEmpty)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Noch nichts verteilt', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 4),
              const Text('Drück den großen Knopf und sag zum Beispiel „Schick die Haftung an Recht und Los 2 an Jonas“.',
                  style: TextStyle(color: Ks.soft, fontSize: 13)),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => state.handle('Schick die Haftung an Recht und Los 2 an Jonas'),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Ks.line)),
                child: const Text('Beispiel ausprobieren'),
              ),
            ]),
          )
        else ...[
          for (final (i, e) in state.sent.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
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
          OutlinedButton(
            onPressed: state.clearSent,
            style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Ks.line)),
            child: const Text('Liste leeren'),
          ),
        ],
      ],
    );
  }

  static String _hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}
