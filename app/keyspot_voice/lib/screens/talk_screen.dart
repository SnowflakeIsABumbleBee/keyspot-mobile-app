import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../data/demo_data.dart';
import '../logic/app_state.dart';
import '../theme.dart';
import '../widgets/widgets.dart';

/// Startansicht: großer Knopf, darunter die Antwort.
class TalkScreen extends StatefulWidget {
  const TalkScreen({super.key, required this.state});
  final AppState state;

  @override
  State<TalkScreen> createState() => _TalkScreenState();
}

class _TalkScreenState extends State<TalkScreen> {
  final _input = TextEditingController();
  final _answerKey = GlobalKey();
  Object? _lastAnswer;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  String get _greeting {
    final h = DateTime.now().hour;
    final hello = h < 11 ? 'Guten Morgen' : h < 18 ? 'Hallo' : 'Guten Abend';
    return '$hello, ${widget.state.session?.firstName ?? AppConfig.userName}';
  }

  void _scrollToAnswerIfNew() {
    final s = widget.state;
    final current = s.pending ?? s.cards;
    if (current != null && !identical(current, _lastAnswer)) {
      _lastAnswer = current;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _answerKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    _scrollToAnswerIfNew();
    final hint = s.thinking
        ? 'Whisper und Gemma arbeiten auf deinem PC ...'
        : s.listening
        ? 'Ich höre zu. Nach gut zwei Sekunden Pause geht es von selbst weiter.'
        : s.server.available
            ? 'Tippen und sprechen. Erkennung mit Whisper und Gemma auf deinem PC.'
            : s.voice.sttAvailable
            ? 'Tippen, sprechen, nochmal tippen.'
            : 'Kein Mikrofon erkannt: Tippen spielt einen Beispielsatz ab.';
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        if (!s.driveMode) ...[
          Text(_greeting, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const Text('Was soll ich für dich vorbereiten?', style: mutedStyle),
        ],
        const SizedBox(height: 8),
        Center(
          child: TalkButton(
            listening: s.listening,
            onPressed: s.pressTalk,
            size: s.driveMode ? 250 : 190,
          ),
        ),
        LevelBars(active: s.listening, level: s.level),
        const SizedBox(height: 10),
        Text(
          s.heard.isEmpty ? 'Sag zum Beispiel: „Was gibt es Neues?“' : s.heard,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 17, color: s.heard.isEmpty ? Ks.muted : Ks.soft, fontWeight: FontWeight.w500),
        ),
        if (s.recordStatus.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(s.recordStatus,
              textAlign: TextAlign.center,
              style: TextStyle(color: s.listening ? Ks.lime : Ks.soft, fontSize: 14, fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 6),
        Text(hint, textAlign: TextAlign.center, style: const TextStyle(color: Ks.muted, fontSize: 12)),
        if (s.server.available) ...[
          const SizedBox(height: 10),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: s.wakeWord,
                  onChanged: s.setWakeWord,
                  activeThumbColor: Ks.lime,
                  title: const Text('Weckwort „keyspot“', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Wie „Hey Google“: „keyspot, hol mir neue Ausschreibungen“.',
                      style: TextStyle(color: Ks.muted, fontSize: 12)),
                ),
                if (s.wakeWord)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Datenschutz: Das Mikrofon hört dauerhaft mit, solange der Schalter an ist. '
                      'Kurze Abschnitte gehen nur an deinen eigenen PC. Abschnitte ohne „keyspot“ '
                      'werden sofort gelöscht, nur Sätze mit Weckwort landen im Aufnahmeordner.',
                      style: TextStyle(color: Ks.warn, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        KeyedSubtree(key: _answerKey, child: _answer(context)),
        if (!s.driveMode) ...[
          const SizedBox(height: 14),
          _typedInput(),
          if (s.history.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text('ZULETZT GESAGT', style: TextStyle(color: Ks.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.6)),
            for (final h in s.history.take(4))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(h, style: const TextStyle(color: Ks.soft, fontSize: 13)),
              ),
          ],
        ] else
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: Text('Fahrmodus: nur sprechen und hören. Das Handy bleibt in der Halterung.',
                textAlign: TextAlign.center, style: TextStyle(color: Ks.muted, fontSize: 12)),
          ),
      ],
    );
  }

  Widget _answer(BuildContext context) {
    final s = widget.state;
    final plan = s.pending;
    if (plan != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(child: Text('VERTEILEN, ${plan.tender.toUpperCase()}', style: kicker)),
            if (plan.suggested) const Tag('Vorschlag'),
          ]),
          const SizedBox(height: 8),
          for (final i in plan.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(i.part.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          const SizedBox(height: 4),
                          SourceChip(label: i.part.pages, state: s, prefix: ''),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(Icons.chevron_right_rounded, color: Ks.lime),
                    ),
                    Avatar(i.person.initials),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(i.person.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          Text(i.person.team, style: mutedStyle),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          FilledButton(
            onPressed: s.confirmSend,
            style: FilledButton.styleFrom(
              backgroundColor: Ks.lime,
              foregroundColor: Ks.navy,
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            child: const Text('Ja, senden'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: s.cancelPlan,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Ks.line),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: const Text('Abbrechen'),
          ),
          const SizedBox(height: 8),
          const Text('Oder sag einfach „Ja, senden“.', textAlign: TextAlign.center, style: TextStyle(color: Ks.muted, fontSize: 12)),
        ],
      );
    }
    final cards = s.cards;
    if (cards != null) {
      final card = cards[s.cardIndex];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const Expanded(child: Text('SCHLAG AUF SCHLAG', style: kicker)),
            Text('${s.cardIndex + 1} von ${cards.length}', style: mutedStyle),
          ]),
          const SizedBox(height: 8),
          GestureDetector(
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v < -200) s.step(1);
              if (v > 200) s.step(-1);
            },
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: AnswerCard(key: ValueKey(card), card: card, state: s, large: s.driveMode),
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            for (var i = 0; i < cards.length; i++)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= s.cardIndex ? Ks.lime : Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            _ctrl(Icons.chevron_left_rounded, 'Zurück', s.cardIndex > 0 ? () => s.step(-1) : null),
            const SizedBox(width: 8),
            _ctrl(Icons.volume_up_rounded, 'Vorlesen', () => s.readFrom(s.cardIndex, force: true)),
            const SizedBox(width: 8),
            _ctrl(Icons.chevron_right_rounded, 'Weiter', s.cardIndex < cards.length - 1 ? () => s.step(1) : null, main: true),
          ]),
        ],
      );
    }
    if (s.driveMode) return const SizedBox.shrink();
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final c in sampleCommands.take(3))
          ActionChip(
            label: Text(c.replaceAll(' an Ausschreibungen?', '').replaceAll('?', '')),
            labelStyle: const TextStyle(color: Ks.soft, fontSize: 13),
            backgroundColor: Ks.card,
            side: const BorderSide(color: Ks.line),
            shape: const StadiumBorder(),
            onPressed: () => s.handle(c),
          ),
      ],
    );
  }

  Widget _ctrl(IconData icon, String label, VoidCallback? onTap, {bool main = false}) {
    return Expanded(
      child: Material(
        color: main ? Ks.lime : Ks.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: main ? Ks.lime : Ks.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Opacity(
            opacity: onTap == null ? 0.4 : 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(children: [
                Icon(icon, color: main ? Ks.navy : Colors.white),
                const SizedBox(height: 2),
                Text(label, style: TextStyle(color: main ? Ks.navy : Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _typedInput() {
    void submit() {
      final v = _input.text.trim();
      if (v.isEmpty) return;
      _input.clear();
      FocusScope.of(context).unfocus();
      widget.state.handle(v);
    }

    return Row(children: [
      Expanded(
        child: TextField(
          controller: _input,
          onSubmitted: (_) => submit(),
          textInputAction: TextInputAction.send,
          decoration: const InputDecoration(hintText: 'Oder hier tippen', isDense: true),
        ),
      ),
      const SizedBox(width: 8),
      FilledButton(
        onPressed: submit,
        style: FilledButton.styleFrom(
          backgroundColor: Ks.petrol,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        child: const Text('Los'),
      ),
    ]);
  }
}
