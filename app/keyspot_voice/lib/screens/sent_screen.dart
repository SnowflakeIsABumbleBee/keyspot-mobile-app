import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../logic/app_state.dart';
import '../theme.dart';
import '../widgets/fx.dart';
import '../widgets/viz.dart';
import '../widgets/widgets.dart';

class SentScreen extends StatefulWidget {
  const SentScreen({super.key, required this.state});
  final AppState state;

  @override
  State<SentScreen> createState() => _SentScreenState();
}

class _SentScreenState extends State<SentScreen> {
  AppState get state => widget.state;

  /// Gesetzt, wenn oben eine Person angetippt wurde.
  String? _person;

  @override
  Widget build(BuildContext context) {
    final people = {for (final e in state.sent) e.item.person.initials}.toList();
    final shown = [for (final e in state.sent) if (_person == null || e.item.person.key == _person) e];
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
          _recipients(),
          const SizedBox(height: 14),
          GlassPanel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('WAS WOHIN GING', style: kicker),
              const SizedBox(height: 10),
              SankeyFlow(links: _flows()),
            ]),
          ),
          const SizedBox(height: 14),
          // Zeitleiste: jede Aufgabe ein Punkt, verbunden durch eine Linie.
          if (_person != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  label: Text('Nur ${personByKey(_person!).name}'),
                  labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  backgroundColor: Ks.lime.withValues(alpha: 0.15),
                  side: const BorderSide(color: Ks.lime),
                  deleteIconColor: Colors.white,
                  onDeleted: () => setState(() => _person = null),
                ),
              ),
            ),
          for (final (i, e) in shown.indexed)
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
                      if (i < shown.length - 1) Expanded(child: Container(width: 2, color: Ks.line)),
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

  /// Empfänger von A bis Z: Buchstabe, Avatar mit Leuchtring, Zahl der
  /// Aufgaben, Ausschreibungen und wann zuletzt. Antippen filtert unten.
  Widget _recipients() {
    final byPerson = <String, List<SentItem>>{};
    for (final e in state.sent) {
      byPerson.putIfAbsent(e.item.person.key, () => []).add(e);
    }
    final keys = byPerson.keys.toList()..sort((a, b) => personByKey(a).name.compareTo(personByKey(b).name));
    final max = byPerson.values.map((l) => l.length).fold<int>(1, (a, b) => a > b ? a : b);
    String? lastLetter;
    return Container(
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(colors: [Ks.lime, Ks.blue, Color(0xFFB98CFF)]),
        boxShadow: [BoxShadow(color: Ks.blue.withValues(alpha: 0.25), blurRadius: 24)],
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
        decoration: BoxDecoration(color: Ks.deep, borderRadius: BorderRadius.circular(21)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.hub_rounded, color: Ks.lime, size: 18),
            const SizedBox(width: 8),
            const Expanded(child: Text('EMPFÄNGER VON A BIS Z', style: kicker)),
            Text('${keys.length} Personen · ${state.sent.length} Aufgaben', style: const TextStyle(color: Ks.muted, fontSize: 11)),
          ]),
          const SizedBox(height: 10),
          for (final (i, k) in keys.indexed) ...() {
            final p = personByKey(k);
            final items = byPerson[k]!;
            final letter = p.name.substring(0, 1).toUpperCase();
            final newLetter = letter != lastLetter;
            lastLetter = letter;
            final on = _person == k;
            final tenders = {for (final e in items) e.tender}.toList();
            return [
              Stagger(
                index: i,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _person = on ? null : k),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: on ? Ks.lime.withValues(alpha: 0.10) : Colors.transparent,
                      border: Border.all(color: on ? Ks.lime : Colors.transparent),
                    ),
                    child: Row(children: [
                      SizedBox(
                        width: 22,
                        child: Text(newLetter ? letter : '',
                            style: const TextStyle(color: Ks.lime, fontWeight: FontWeight.w900, fontSize: 18, fontFamily: 'monospace')),
                      ),
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const SweepGradient(colors: [Ks.lime, Ks.blue, Color(0xFFB98CFF), Ks.lime]),
                          boxShadow: [BoxShadow(color: Ks.lime.withValues(alpha: 0.35), blurRadius: 10)],
                        ),
                        child: CircleAvatar(
                          radius: 19,
                          backgroundColor: Ks.navy,
                          child: Text(p.initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          Text('${p.team} · ${tenders.join(', ')}',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Ks.muted, fontSize: 11)),
                          const SizedBox(height: 5),
                          Grow(
                            builder: (t) => ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                value: items.length / max * t,
                                minHeight: 3,
                                backgroundColor: Colors.white10,
                                color: Ks.blue,
                              ),
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(width: 12),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text('${items.length}',
                            style: const TextStyle(color: Ks.lime, fontWeight: FontWeight.w900, fontSize: 20, fontFeatures: [FontFeature.tabularFigures()])),
                        Text('zuletzt ${_hhmm(items.first.time)}', style: const TextStyle(color: Ks.muted, fontSize: 10)),
                      ]),
                    ]),
                  ),
                ),
              ),
            ];
          }(),
        ]),
      ),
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
