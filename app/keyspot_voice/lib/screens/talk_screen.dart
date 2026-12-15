import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../data/demo_data.dart';
import '../logic/app_state.dart';
import '../theme.dart';
import '../logic/question_log.dart' show signature;
import '../widgets/fx.dart';
import '../widgets/fx2.dart';
import '../widgets/viz.dart';
import '../widgets/voice_orb.dart';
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
  late int _seenSent = widget.state.sent.length;
  int _confetti = 0;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  String get _greeting {
    final h = DateTime.now().hour;
    final hello = h < 11
        ? 'Guten Morgen'
        : h < 18
        ? 'Hallo'
        : 'Guten Abend';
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
    if (s.sent.length > _seenSent) _confetti++;
    _seenSent = s.sent.length;
    final status = s.recordStatus.isNotEmpty
        ? s.recordStatus
        : s.thinking
        ? 'keyspot denkt nach …'
        : s.listening
        ? 'Ich höre zu …'
        : s.server.available
        ? 'Tippen oder „keyspot“ sagen'
        : s.voice.sttAvailable
        ? 'Tippen, sprechen, nochmal tippen'
        : 'Tippen spielt einen Beispielsatz ab';
    return MeshBackground(
      child: Stack(
        children: [
          ListView(
            // Unten Platz für die schwebende Eingabeleiste. Sie wächst mit der
            // Schriftgröße, daher der Abstand auch (Große Schrift im Profil).
            padding: EdgeInsets.fromLTRB(20, 0, 20, s.driveMode ? 24 : 40 + MediaQuery.textScalerOf(context).scale(80)),
            children: [
              if (!s.driveMode) ...[
                if (s.detail != Detail.easy) ...[
                  _statusRow(),
                  const SizedBox(height: 14),
                ] else
                  const SizedBox(height: 8),
                Text(_greeting, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
                const Text('Tippe auf den Kreis und sag, was du brauchst. Zum Beispiel: Was ist heute dringend?',
                    style: TextStyle(color: Ks.soft, fontSize: 15, height: 1.35)),
              ],
              Center(
                child: LivePill(
                  text: s.thinking ? 'keyspot denkt nach' : 'Ich höre zu',
                  icon: s.thinking ? Icons.auto_awesome_rounded : Icons.graphic_eq_rounded,
                  visible: s.listening || s.thinking,
                ),
              ),
              Center(
                child: VoiceOrb(state: s, onPressed: s.pressTalk, size: s.driveMode ? 240 : 170),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  s.heard.isEmpty ? '' : '„${s.heard}“',
                  key: ValueKey(s.heard),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.w500, height: 1.3),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                status,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: s.listening ? Ks.lime : Ks.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
              if (s.thinking) ...[
                const SizedBox(height: 10),
                const Center(child: MorphLoader(size: 44)),
              ],
              const SizedBox(height: 20),
              KeyedSubtree(key: _answerKey, child: _answer(context)),
              if (s.driveMode)
                const Padding(
                  padding: EdgeInsets.only(top: 14),
                  child: Text(
                    'Fahrmodus: nur sprechen und hören.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Ks.muted, fontSize: 12),
                  ),
                ),
            ],
          ),
          if (!s.driveMode) Positioned(left: 16, right: 16, bottom: 14, child: _floatingToolbar()),
          if (_confetti > 0) Positioned.fill(child: ConfettiBurst(key: ValueKey(_confetti))),
        ],
      ),
    );
  }

  /// Kleine Statuspillen oben: Verbindung zum eigenen PC und Weckwort.
  Widget _statusRow() {
    final s = widget.state;
    final online = s.server.available;
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _pill(
                  icon: s.sync.syncing ? Icons.sync_rounded : online ? Icons.usb_rounded : Icons.usb_off_rounded,
                  iconColor: online ? Ks.lime : Ks.warn,
                  label: online ? 'USB · ${_syncLabel(s.sync.lastSync)}' : 'Kein Kabel',
                  onTap: _syncSheet,
                ),
                if (online) ...[
                  const SizedBox(width: 8),
                  _pill(
                    icon: s.conversation ? Icons.forum_rounded : Icons.forum_outlined,
                    iconColor: s.conversation ? Ks.navy : Ks.soft,
                    label: s.conversation ? 'Gespräch läuft' : 'Gespräch',
                    selected: s.conversation,
                    onTap: () => s.conversation ? s.endConversation() : s.startConversation(),
                  ),
                  const SizedBox(width: 8),
                  _pill(
                    icon: s.wakeWord ? Icons.hearing_rounded : Icons.hearing_disabled_rounded,
                    iconColor: s.wakeWord ? Ks.navy : Ks.soft,
                    label: s.wakeWord ? 'Weckwort an' : 'Weckwort aus',
                    selected: s.wakeWord,
                    onTap: () => s.setWakeWord(!s.wakeWord),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (online)
          IconButton(
            tooltip: 'Was passiert mit meinen Aufnahmen?',
            onPressed: _privacySheet,
            icon: const Icon(Icons.shield_outlined, color: Ks.muted, size: 20),
          ),
      ],
    );
  }

  Widget _pill({
    required IconData icon,
    required Color iconColor,
    required String label,
    double iconSize = 16,
    bool selected = false,
    VoidCallback? onTap,
  }) {
    return Material(
      color: selected ? Ks.lime : Ks.card,
      shape: StadiumBorder(side: BorderSide(color: selected ? Ks.lime : Ks.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: iconSize, color: iconColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(color: selected ? Ks.navy : Ks.soft, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _syncLabel(DateTime? t) {
    if (t == null) return 'noch nie abgeglichen';
    final now = DateTime.now();
    final hm = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    if (t.year == now.year && t.month == now.month && t.day == now.day) return 'abgeglichen $hm';
    return 'abgeglichen ${t.day}.${t.month}. $hm';
  }

  /// Abgleich mit dem keyspot PC: nur per Kabel, Anzeige wann zuletzt.
  void _syncSheet() {
    final s = widget.state;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Ks.navy,
      builder: (ctx) => ListenableBuilder(
        listenable: s,
        builder: (ctx, _) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(s.sync.connected ? Icons.usb_rounded : Icons.usb_off_rounded,
                  color: s.sync.connected ? Ks.lime : Ks.warn, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(s.sync.connected ? 'Per Kabel mit ${s.sync.pcName} verbunden' : 'Kein Kabel verbunden',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 8),
            Text('Zuletzt synchronisiert: ${_syncLabel(s.sync.lastSync).replaceFirst('abgeglichen ', '')}',
                style: const TextStyle(color: Ks.soft, fontSize: 15)),
            const SizedBox(height: 10),
            Row(children: [
              Icon(s.pcSoftwareActive ? Icons.desktop_windows_rounded : Icons.desktop_access_disabled_rounded,
                  size: 18, color: s.pcSoftwareActive ? Ks.lime : Ks.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.pcSoftwareActive
                      ? 'keyspot Software auf dem PC ist aktiv. ${s.package.fromPc ? 'Geholt: ${s.package.name}' : 'Noch kein gescreentes Paket.'}'
                      : s.package.fromPc
                          ? 'keyspot Software gerade aus. Letztes Paket vom PC: ${s.package.name}'
                          : 'keyspot Software auf dem PC nicht gefunden.',
                  style: const TextStyle(color: Ks.soft, fontSize: 13),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            for (final line in const [
              (Icons.cloud_off_rounded, 'Keine Cloud. Die App spricht nur mit dem keyspot PC, und nur über das USB Kabel.'),
              (Icons.lock_rounded, 'Auf dem Handy liegen die Daten verschlüsselt (AES 256), der Schlüssel im Android Keystore.'),
              (Icons.sync_rounded, 'Sobald das Kabel steckt, gleicht die App automatisch ab, danach jede Minute.'),
              (Icons.backup_outlined, 'Keine Google Sicherung der App Daten, kein Umzug auf ein anderes Handy.'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(line.$1, color: Ks.lime, size: 20),
                  const SizedBox(width: 10),
                  Expanded(child: Text(line.$2, style: const TextStyle(color: Ks.soft, fontSize: 14, height: 1.35))),
                ]),
              ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: s.sync.connected && !s.sync.syncing ? s.syncNow : null,
                icon: s.sync.syncing
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.sync_rounded),
                label: Text(s.sync.connected ? 'Jetzt abgleichen' : 'Kabel anschließen zum Abgleichen'),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  void _privacySheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Ks.navy,
      builder: (_) => const Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Deine Aufnahmen', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            SizedBox(height: 10),
            Text(
              'Nichts geht in eine Cloud. Spracherkennung und Gemma laufen auf deinem keyspot PC, '
              'erreichbar nur über das USB Kabel. Auf dem Handy liegt alles verschlüsselt. '
              'Mit Weckwort hört das Mikrofon dauerhaft mit. Abschnitte ohne „keyspot“ werden sofort gelöscht, '
              'nur Sätze mit Weckwort landen im Aufnahmeordner. Im Gesprächsmodus wird jeder Abschnitt '
              'gespeichert, bis du „tschüss“ sagst oder auf die Kugel tippst.',
              style: TextStyle(color: Ks.soft, fontSize: 15, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  /// Schwebende Werkzeugleiste unten (Material 3 Expressive Floating Toolbar):
  /// Tippen statt Sprechen, Beispiele, Verlauf und Vorlesen stoppen.
  Widget _floatingToolbar() {
    final s = widget.state;
    void submit() {
      final v = _input.text.trim();
      if (v.isEmpty) return;
      _input.clear();
      FocusScope.of(context).unfocus();
      s.handle(v);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
          decoration: BoxDecoration(
            color: const Color(0xCC0A3247),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Ks.line),
            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 24, offset: Offset(0, 10))],
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Beispiele',
                onPressed: _examplesSheet,
                icon: const Icon(Icons.lightbulb_outline_rounded, color: Ks.soft),
              ),
              Expanded(
                child: TextField(
                  controller: _input,
                  onSubmitted: (_) => submit(),
                  textInputAction: TextInputAction.send,
                  style: const TextStyle(fontSize: 15),
                  decoration: const InputDecoration(
                    hintText: 'Frag keyspot …',
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              if (s.history.isNotEmpty || s.log.entries.isNotEmpty)
                IconButton(
                  tooltip: 'Zuletzt gesagt',
                  onPressed: _historySheet,
                  icon: const Icon(Icons.history_rounded, color: Ks.soft),
                ),
              IconButton.filled(
                tooltip: 'Senden',
                onPressed: submit,
                style: IconButton.styleFrom(
                  backgroundColor: Ks.lime,
                  foregroundColor: Ks.navy,
                  fixedSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.arrow_upward_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _examplesSheet() {
    final s = widget.state;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Ks.navy,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Frag zum Beispiel', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in exampleCommands)
                    ActionChip(
                      label: Text(c),
                      labelStyle: const TextStyle(color: Ks.soft, fontSize: 13),
                      backgroundColor: Ks.card,
                      side: const BorderSide(color: Ks.line),
                      shape: const StadiumBorder(),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        s.handle(c);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Häufige Fragen: dieselbe Bedeutung, egal wie formuliert, mit Anzahl.
  Widget _frequent() {
    final s = widget.state;
    final list = s.log.frequent();
    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.auto_awesome_rounded, size: 16, color: Ks.lime),
          SizedBox(width: 6),
          Text('DU FRAGST OFT', style: kicker),
        ]),
        const SizedBox(height: 8),
        for (final f in list)
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => s.handle(f.question),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Container(
                    width: 30,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    decoration: BoxDecoration(color: Ks.lime.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                    child: Text('${f.count}×', style: const TextStyle(color: Ks.lime, fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(f.question, style: const TextStyle(fontWeight: FontWeight.w600)),
                      if (f.variants.length > 1)
                        Text('${f.variants.length} Formulierungen', style: const TextStyle(color: Ks.muted, fontSize: 11)),
                    ]),
                  ),
                  const Icon(Icons.north_east_rounded, size: 16, color: Ks.muted),
                ]),
              ),
            ),
          ),
      ]),
    );
  }

  void _historySheet() {
    final s = widget.state;
    var query = '';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Ks.navy,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final found = s.log.search(query);
          String day(DateTime t) {
            final now = DateTime.now();
            final d = DateTime(t.year, t.month, t.day);
            final diff = DateTime(now.year, now.month, now.day).difference(d).inDays;
            return diff == 0 ? 'Heute' : diff == 1 ? 'Gestern' : '${t.day}.${t.month}.${t.year}';
          }

          final children = <Widget>[];
          if (query.isEmpty && s.log.entries.isNotEmpty) {
            final perDay = <DateTime, int>{};
            final words = <String, int>{};
            for (final e in s.log.entries) {
              final d = DateTime(e.time.year, e.time.month, e.time.day);
              perDay[d] = (perDay[d] ?? 0) + 1;
              for (final w in signature(e.question)) {
                if (w.length > 2) words[w] = (words[w] ?? 0) + 1;
              }
            }
            final top = (words.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).take(14);
            children.addAll([
              const Padding(padding: EdgeInsets.fromLTRB(16, 14, 16, 6), child: Text('WANN DU FRAGST', style: kicker)),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: CalendarHeatmap(counts: perDay, weeks: 12)),
              const Padding(padding: EdgeInsets.fromLTRB(16, 14, 16, 6), child: Text('WORÜBER DU FRAGST', style: kicker)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: WordCloud(words: Map.fromEntries(top), onTap: (w) => setSheet(() => query = w)),
              ),
            ]);
          }
          String? lastDay;
          for (final e in found) {
            final d = day(e.time);
            if (d != lastDay) {
              lastDay = d;
              children.add(Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Text(d.toUpperCase(), style: kicker),
              ));
            }
            children.add(ListTile(
              leading: const Icon(Icons.chat_bubble_outline_rounded, color: Ks.lime, size: 20),
              title: Text(e.question, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text(
                '${e.answer}${e.source.isEmpty ? '' : '  ·  ${e.source}'}',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Ks.muted, fontSize: 12),
              ),
              trailing: Text(
                '${e.time.hour.toString().padLeft(2, '0')}:${e.time.minute.toString().padLeft(2, '0')}',
                style: const TextStyle(color: Ks.muted, fontSize: 11),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                s.handle(e.question);
              },
            ));
          }
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.75,
            maxChildSize: 0.95,
            builder: (ctx, controller) => Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(children: [
                  const Expanded(child: Text('Deine Fragen', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
                  Text('${s.log.entries.length} gespeichert', style: mutedStyle),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SearchBar(
                  hintText: 'Im Verlauf suchen, zum Beispiel Frist',
                  leading: const Icon(Icons.search_rounded),
                  onChanged: (v) => setSheet(() => query = v),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Row(children: [
                  Icon(Icons.lock_outline_rounded, size: 14, color: Ks.muted),
                  SizedBox(width: 6),
                  Text('Liegt verschlüsselt nur auf diesem Handy', style: TextStyle(color: Ks.muted, fontSize: 12)),
                ]),
              ),
              Expanded(
                child: found.isEmpty
                    ? Center(child: Text(query.isEmpty ? 'Noch keine Fragen gestellt.' : 'Nichts gefunden zu „$query“.', style: mutedStyle))
                    : ListView(controller: controller, padding: const EdgeInsets.only(bottom: 16), children: children),
              ),
            ]),
          );
        },
      ),
    );
  }

  Widget _answer(BuildContext context) {
    final s = widget.state;
    final plan = s.pending;
    if (plan != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('VERTEILEN, ${plan.tender.toUpperCase()}', style: kicker)),
              if (plan.suggested) const Tag('Vorschlag'),
            ],
          ),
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
          const Text(
            'Oder sag einfach „Ja, senden“.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Ks.muted, fontSize: 12),
          ),
        ],
      );
    }
    final cards = s.cards;
    if (cards != null) {
      final card = cards[s.cardIndex];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: Text('ANTWORT', style: kicker)),
              Text('${s.cardIndex + 1} von ${cards.length}', style: mutedStyle),
            ],
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v < -200) s.step(1);
              if (v > 200) s.step(-1);
            },
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: GlowBorder(
                key: ValueKey(card),
                child: AnswerCard(card: card, state: s, large: s.driveMode),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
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
            ],
          ),
          const SizedBox(height: 10),
          _buttonGroup([
            (Icons.chevron_left_rounded, 'Zurück', s.cardIndex > 0 ? () => s.step(-1) : null, false),
            (Icons.volume_up_rounded, 'Vorlesen', () => s.readFrom(s.cardIndex, force: true), false),
            (Icons.volume_off_rounded, 'Stopp', () => s.voice.stopSpeaking(), false),
            (Icons.chevron_right_rounded, 'Weiter', s.cardIndex < cards.length - 1 ? () => s.step(1) : null, true),
          ]),
          if (s.followUps.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('DAZU PASST', style: kicker),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final q in s.followUps)
                ActionChip(
                  avatar: const Icon(Icons.subdirectory_arrow_right_rounded, size: 16, color: Ks.lime),
                  label: Text(q),
                  labelStyle: const TextStyle(color: Ks.soft, fontSize: 13),
                  backgroundColor: Ks.card,
                  side: const BorderSide(color: Ks.line),
                  shape: const StadiumBorder(),
                  onPressed: () => s.handle(q),
                ),
            ]),
          ],
        ],
      );
    }
    if (s.thinking) return const ShimmerBox();
    if (s.driveMode) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _bento(),
        if (s.detail != Detail.easy) ...[
          const SizedBox(height: 12),
          Marquee(items: [
            for (final t in (allTenders.toList()..sort((a, b) => a.daysLeft.compareTo(b.daysLeft))).take(5))
              '${t.title.split(',').first}: noch ${t.daysLeft} Tage',
          ]),
        ],
        if (s.log.frequent().isNotEmpty) ...[
          const SizedBox(height: 14),
          _frequent(),
        ],
        const SizedBox(height: 14),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final c in exampleCommands.take(5))
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    avatar: const Icon(Icons.north_east_rounded, size: 16, color: Ks.lime),
                    label: Text(c),
                    labelStyle: const TextStyle(color: Ks.soft, fontSize: 13),
                    backgroundColor: Ks.card,
                    side: const BorderSide(color: Ks.line),
                    shape: const StadiumBorder(),
                    onPressed: () => s.handle(c),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Bento Raster: der Tag auf einen Blick, jede Kachel startet eine Frage.
  Widget _bento() {
    final s = widget.state;
    final all = allTenders;
    final next = [...all]..sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
    // Mindesthöhe statt fester Höhe: bei großer Schrift wächst die Kachel mit
    // ihrem Inhalt, statt unten abgeschnitten zu werden.
    Widget tile(Widget child, VoidCallback onTap, {double height = 118}) => ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: GlassPanel(padding: const EdgeInsets.all(14), child: child),
        ),
      ),
    );
    const label = TextStyle(color: Ks.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2);
    return Column(
      children: [
        tile(
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('NEUE AUSSCHREIBUNGEN', style: label, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 10),
                    CountUp(all.length, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, height: 1)),
                    const Text(
                      'diese Woche, 7 Branchen',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Ks.soft, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 120, child: Sparkline([2, 3, 2, 4, 3, 5, 6, 4, 7])),
            ],
          ),
          () => s.handle('Was gibt es Neues an Ausschreibungen?'),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: tile(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('NÄCHSTE FRIST', style: label, maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 10),
                      CountdownChip(daysLeft: next.first.daysLeft, until: next.first.due),
                      const SizedBox(height: 6),
                      Text(
                        next.first.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.2),
                      ),
                    ],
                  ),
                  () => s.handle('Welche Fristen laufen bald ab?'),
                  height: 132,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: tile(
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('MEETING MORGEN', style: label, maxLines: 1, overflow: TextOverflow.ellipsis),
                      SizedBox(height: 10),
                      AvatarStack(['JB', 'KA', 'TL']),
                      SizedBox(height: 6),
                      Text(
                        'Bieterrunde Nordheide',
                        maxLines: 2,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.2),
                      ),
                    ],
                  ),
                  () => s.handle('Was sind die Knackpunkte für mein Meeting morgen?'),
                  height: 132,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Verbundene Knopfgruppe (Material 3 Expressive Button Group):
  /// innen kleine Ecken, außen ganz rund.
  Widget _buttonGroup(List<(IconData, String, VoidCallback?, bool)> items) {
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            flex: items[i].$4 ? 2 : 1,
            child: Material(
              color: items[i].$4 ? Ks.lime : Ks.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.horizontal(
                  left: Radius.circular(i == 0 ? 28 : 8),
                  right: Radius.circular(i == items.length - 1 ? 28 : 8),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: items[i].$3,
                child: Opacity(
                  opacity: items[i].$3 == null ? 0.35 : 1,
                  child: Tooltip(
                    message: items[i].$2,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(items[i].$1, color: items[i].$4 ? Ks.navy : Colors.white),
                          if (items[i].$4) ...[
                            const SizedBox(width: 4),
                            Text(
                              items[i].$2,
                              style: const TextStyle(color: Ks.navy, fontWeight: FontWeight.w800),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
