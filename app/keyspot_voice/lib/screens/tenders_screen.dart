import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../logic/app_state.dart';
import '../theme.dart';
import '../widgets/detail.dart';
import '../widgets/fx.dart';
import '../widgets/viz.dart';
import '../widgets/widgets.dart';

enum _Sort { passung, frist }

class TendersScreen extends StatefulWidget {
  const TendersScreen({super.key, required this.state});
  final AppState state;

  @override
  State<TendersScreen> createState() => _TendersScreenState();
}

class _TendersScreenState extends State<TendersScreen> {
  String _query = '';
  _Sort _sort = _Sort.passung;

  /// Gesetzt, wenn eine Stufe im Trichter angetippt wurde.
  TenderStage? _stage;
  final _listKey = GlobalKey();

  static const stageColor = {
    TenderStage.gefunden: Ks.muted,
    TenderStage.passend: Ks.blue,
    TenderStage.gemerkt: Color(0xFFB98CFF),
    TenderStage.verteilt: Ks.warn,
    TenderStage.angebot: Ks.lime,
  };

  void _openStage(TenderStage st) {
    HapticFeedback.selectionClick();
    if (st == TenderStage.angebot) {
      widget.state.setTab(2);
      return;
    }
    setState(() => _stage = st);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _listKey.currentContext;
      if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
    });
  }

  List<Tender> get _list {
    final q = _query.toLowerCase().trim();
    final s = widget.state;
    final l = [
      for (final t in allTenders)
        if ((q.isEmpty || '${t.title} ${t.buyer} ${t.portal} ${t.region}'.toLowerCase().contains(q)) &&
            (_stage == null || s.stageOf(t) == _stage))
          t,
    ];
    l.sort((a, b) => _sort == _Sort.passung ? b.score.compareTo(a.score) : a.daysLeft.compareTo(b.daysLeft));
    return l;
  }

  Future<void> _refresh() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    widget.state.toast('Alles aktuell. keyspot sucht jede Nacht automatisch weiter.');
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final list = _list;
    final top = [...allTenders]..sort((a, b) => b.score.compareTo(a.score));
    return RefreshIndicator(
      color: Ks.navy,
      backgroundColor: Ks.lime,
      onRefresh: _refresh,
      child: FadeEdges(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            ScreenHeader(
              title: 'Treffer',
              what: s.detail == Detail.easy
                  ? 'Ausschreibungen, die keyspot für euch gefunden hat. Antippen für Details.'
                  : 'Ausschreibungen, die keyspot gefunden hat. Wischen: rechts merken, links verteilen.',
            ),
            // Suchleiste (Material 3 SearchBar)
            SearchBar(
              hintText: 'Suchen nach Titel, Auftraggeber, Plattform',
              leading: const Icon(Icons.search_rounded, color: Ks.muted),
              trailing: [
                IconButton(
                  tooltip: 'Per Sprache suchen',
                  onPressed: () {
                    s.setTab(0);
                    s.pressTalk();
                  },
                  icon: const Icon(Icons.mic_rounded, color: Ks.lime),
                ),
              ],
              backgroundColor: const WidgetStatePropertyAll(Ks.card),
              elevation: const WidgetStatePropertyAll(0),
              side: const WidgetStatePropertyAll(BorderSide(color: Ks.line)),
              hintStyle: const WidgetStatePropertyAll(TextStyle(color: Ks.muted, fontSize: 14)),
              onChanged: (v) => setState(() => _query = v),
            ),
            if (_query.isEmpty && s.pcChecked.isNotEmpty) ...[
              const SizedBox(height: 18),
              Row(children: [
                const Expanded(child: Text('VOM PC GESCREENT', style: kicker)),
                Tag(s.pcSoftwareActive ? 'Software aktiv' : 'zuletzt geholt', ok: s.pcSoftwareActive),
              ]),
              const SizedBox(height: 8),
              for (final p in s.pcChecked.take(5))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        s.setTab(2);
                      },
                      child: GlassPanel(
                        radius: 16,
                        padding: const EdgeInsets.all(14),
                        child: Row(children: [
                          const Icon(Icons.fact_check_rounded, color: Ks.lime),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${p['titel']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text('${p['dokumente']} Dokumente, ${p['seiten']} Seiten · geprüft ${p['zeit']}',
                                  style: const TextStyle(color: Ks.muted, fontSize: 12)),
                              if (p['aktiv'] == true && s.package.fromPc && s.package.fact('angebotsfrist') != null) ...[
                                const SizedBox(height: 6),
                                _deadlineChip(s.package.fact('angebotsfrist')!.value, s.package.fact('angebotsfrist')!.date),
                              ],
                            ]),
                          ),
                          if (p['aktiv'] == true) const Tag('offen', ok: true),
                        ]),
                      ),
                    ),
                  ),
                ),
            ],
            if (_query.isEmpty) ...[
              const SizedBox(height: 14),
              _stageChips(s),
              const SizedBox(height: 12),
              DetailSection(
                state: s,
                icon: Icons.bubble_chart_rounded,
                title: 'Überblick als Grafik',
                hint: 'Wie weit sind die Ausschreibungen, antippbar',
                onlyFrom: Detail.normal,
                child: _overview(context, s),
              ),
              DetailSection(
                state: s,
                icon: Icons.star_rounded,
                title: 'Top Passung',
                hint: 'Die vier Ausschreibungen, die am besten passen',
                onlyFrom: Detail.profi,
                child: SizedBox(
                  height: 168,
                  child: CarouselView(
                    itemExtent: 270,
                    shrinkExtent: 180,
                    backgroundColor: Ks.petrol,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    onTap: (i) => _details(context, top[i]),
                    children: [for (final t in top.take(4)) _hero(t)],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (_stage != null) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: InputChip(
                    avatar: CircleAvatar(backgroundColor: stageColor[_stage]!, radius: 6),
                    label: Text('Nur ${_stage!.label}'),
                    labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    backgroundColor: stageColor[_stage]!.withValues(alpha: 0.18),
                    side: BorderSide(color: stageColor[_stage]!),
                    onDeleted: () => setState(() => _stage = null),
                    deleteIconColor: Colors.white,
                  ),
                ),
              ),
            ],
            Row(key: _listKey, children: [
              Text('${list.length} Treffer', style: const TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              // Segmentierter Schalter (Material 3 SegmentedButton)
              SegmentedButton<_Sort>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: Ks.lime,
                  selectedForegroundColor: Ks.navy,
                  foregroundColor: Ks.soft,
                  side: const BorderSide(color: Ks.line),
                  visualDensity: VisualDensity.compact,
                ),
                segments: const [
                  ButtonSegment(value: _Sort.passung, label: Text('Passung'), icon: Icon(Icons.auto_graph_rounded, size: 16)),
                  ButtonSegment(value: _Sort.frist, label: Text('Frist'), icon: Icon(Icons.timer_outlined, size: 16)),
                ],
                selected: {_sort},
                onSelectionChanged: (v) {
                  HapticFeedback.selectionClick();
                  setState(() => _sort = v.first);
                },
              ),
            ]),
            for (final (i, t) in list.indexed) ...[
              const SizedBox(height: 12),
              Stagger(index: i, child: _swipe(context, t)),
            ],
          ],
        ),
      ),
    );
  }

  /// Einfache Filter nach Stufe, für alle Ansichten. Zahlen wie im Überblick.
  Widget _stageChips(AppState s) {
    final count = {for (final st in TenderStage.values) st: allTenders.where((t) => s.stageOf(t) == st).length};
    Widget chip(String label, int n, Color c, bool sel, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            selected: sel,
            showCheckmark: false,
            avatar: CircleAvatar(backgroundColor: c, radius: 5),
            label: Text('$label $n'),
            labelStyle: TextStyle(color: sel ? Ks.navy : Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
            selectedColor: Ks.lime,
            backgroundColor: Ks.card,
            side: BorderSide(color: sel ? Ks.lime : Ks.line),
            onSelected: (_) => onTap(),
          ),
        );
    return SizedBox(
      height: 40,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        chip('Alle', allTenders.length, Colors.white, _stage == null, () => setState(() => _stage = null)),
        for (final st in TenderStage.values)
          chip(st.label, count[st]!, stageColor[st]!, _stage == st, () => _stage == st ? setState(() => _stage = null) : _openStage(st)),
      ]),
    );
  }

  Widget _hero(Tender t) => Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A5C85), Ks.navy],
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            ScoreRing(score: t.score, size: 46),
            const Spacer(),
            CountdownChip(daysLeft: t.daysLeft, until: t.due),
          ]),
          const Spacer(),
          Text(t.title, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.2)),
          const SizedBox(height: 4),
          Text('${t.portal} · ${t.value}', maxLines: 1, style: const TextStyle(color: Ks.soft, fontSize: 12)),
        ]),
      );

  /// Wischgesten mit Aktionen statt Knöpfen.
  Widget _swipe(BuildContext context, Tender t) {
    final s = widget.state;
    return Dismissible(
      key: ValueKey('swipe_${t.id}'),
      background: _swipeBg(Icons.bookmark_add_rounded, 'Merken', Alignment.centerLeft, Ks.lime),
      secondaryBackground: _swipeBg(Icons.share_rounded, 'Verteilen', Alignment.centerRight, Ks.blue),
      confirmDismiss: (dir) async {
        HapticFeedback.mediumImpact();
        if (dir == DismissDirection.startToEnd) {
          s.toggleSaved(t.id);
        } else {
          s.distributeTender(t.id);
        }
        return false;
      },
      child: _TenderCard(tender: t, state: s, onOpen: () => _details(context, t)),
    );
  }

  Widget _swipeBg(IconData icon, String label, Alignment align, Color c) => Container(
        alignment: align,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(16)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: c),
          Text(label, style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12)),
        ]),
      );

  /// Abgabefrist als Kapsel mit Abstand zu heute, rot unter 14 Tagen.
  static Widget _deadlineChip(String value, DateTime? d) {
    final now = DateTime.now();
    final days = d == null ? null : DateTime(d.year, d.month, d.day).difference(DateTime(now.year, now.month, now.day)).inDays;
    final c = days == null ? Ks.soft : days < 14 ? Ks.red : Ks.lime;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: c.withValues(alpha: 0.6)), color: c.withValues(alpha: 0.1)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.flag_rounded, size: 14, color: c),
        const SizedBox(width: 6),
        Flexible(
          child: Text('Abgabe $value${days == null ? '' : '  ·  noch $days Tage'}',
              overflow: TextOverflow.ellipsis, style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }

  static double _mio(String v) {
    final m = RegExp(r'(\d+(?:[.,]\d+)*)').firstMatch(v);
    if (m == null) return 0.5;
    final raw = m[1]!;
    if (v.contains('Mio')) return double.parse(raw.replaceAll('.', '').replaceAll(',', '.'));
    return double.parse(raw.replaceAll('.', '').replaceAll(',', '.')) / 1000000;
  }

  /// Überblick: Blasen nach Frist und Passung, Farbe ist die Stufe. Darunter
  /// der Trichter mit denselben Farben und Zahlen, jede Stufe antippbar.
  Widget _overview(BuildContext context, AppState s) {
    // Blasen zeigen dieselbe gefilterte Liste wie unten, der Trichter bleibt
    // vollständig, damit man von dort weiter filtern kann.
    final ts = _list;
    final now = {for (final st in TenderStage.values) st: allTenders.where((t) => s.stageOf(t) == st).length};
    return GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('ÜBERBLICK', style: kicker),
        const Text('Links knappe Frist, oben gute Passung, groß heißt viel Auftragswert. Die Farbe zeigt, wie weit die Ausschreibung ist. Antippen öffnet sie.',
            style: mutedStyle),
        if (_stage != null) ...[
          const SizedBox(height: 6),
          Text('Gefiltert: nur ${_stage!.label}, ${ts.length} von ${allTenders.length}',
              style: TextStyle(color: stageColor[_stage]!, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
        const SizedBox(height: 10),
        BubbleChart(
          points: [for (final t in ts) (AppState.shortTitle(t), t.daysLeft.toDouble(), t.score.toDouble(), _mio(t.value))],
          colors: [for (final t in ts) stageColor[s.stageOf(t)]!],
          onTap: (i) => _details(context, ts[i]),
        ),
        const SizedBox(height: 18),
        const Text('WIE WEIT SIND DIE AUSSCHREIBUNGEN', style: kicker),
        const Text('Gleiche Farben und gleiche Zahlen wie die Blasen oben. Antippen zeigt genau diese.', style: mutedStyle),
        const SizedBox(height: 8),
        FunnelChart(
          stages: [for (final st in TenderStage.values) (st.label, now[st]!)],
          colors: [for (final st in TenderStage.values) stageColor[st]!],
          selected: _stage?.index,
          onTap: (i) => _openStage(TenderStage.values[i]),
        ),
      ]),
    );
  }

  /// Ziehbares Detailblatt (DraggableScrollableSheet).
  void _details(BuildContext context, Tender t) {
    final s = widget.state;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Ks.navy,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.92,
        builder: (ctx, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          children: [
            Row(children: [ScoreRing(score: t.score), const Spacer(), CountdownChip(daysLeft: t.daysLeft, until: t.due)]),
            const SizedBox(height: 12),
            Text(t.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.2)),
            const SizedBox(height: 4),
            Text('${t.buyer} · ${t.region} · ${t.portal}', style: mutedStyle),
            const SizedBox(height: 16),
            Center(child: GaugeMeter(value: t.score, label: 'Passung zu eurem Profil')),
            const SizedBox(height: 12),
            const Text('BEARBEITUNGSZEIT VERBRAUCHT', style: kicker),
            const SizedBox(height: 6),
            WavyProgress(value: 1 - t.daysLeft / 60, color: t.daysLeft <= 14 ? Ks.red : Ks.lime),
            const SizedBox(height: 16),
            GlassPanel(child: Text(t.why, style: const TextStyle(color: Ks.soft, fontSize: 15, height: 1.4))),
            const SizedBox(height: 10),
            SourceChip(label: t.source, state: s),
            const SizedBox(height: 18),
            Row(children: [
              const AvatarStack(['JB', 'KA', 'MÖ']),
              const SizedBox(width: 8),
              const Expanded(child: Text('Bid Team vorgeschlagen', style: mutedStyle)),
              SplitButton(
                label: 'Verteilen',
                onPressed: () {
                  Navigator.of(ctx).pop();
                  s.distributeTender(t.id);
                },
                options: {
                  'Angebot starten': () {
                    Navigator.of(ctx).pop();
                    s.handle('Starte das Angebot für ${t.title}');
                  },
                  'Vorlesen': () => s.sayNow('${t.title}. ${t.score} von 100. Frist ${t.deadline}. ${t.why}'),
                  s.saved.contains(t.id) ? 'Nicht mehr merken' : 'Merken': () => s.toggleSaved(t.id),
                },
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _TenderCard extends StatelessWidget {
  const _TenderCard({required this.tender, required this.state, required this.onOpen});
  final Tender tender;
  final AppState state;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = tender;
    final saved = state.saved.contains(t.id);
    return GestureDetector(
      onTap: onOpen,
      child: GlassPanel(
        radius: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ScoreRing(score: t.score),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.25)),
                  const SizedBox(height: 4),
                  Text('${t.buyer} · ${t.portal}', style: const TextStyle(color: Ks.muted, fontSize: 12)),
                ]),
              ),
              if (saved) const Icon(Icons.bookmark_rounded, color: Ks.lime, size: 20),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              CountdownChip(daysLeft: t.daysLeft, until: t.due),
              const SizedBox(width: 8),
              Flexible(child: Text(t.deadline, maxLines: 1, style: const TextStyle(color: Ks.soft, fontSize: 12))),
            ]),
            // Auftragswert in eigener Zeile, damit er auch mit Großer Schrift ganz zu lesen ist.
            const SizedBox(height: 6),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.euro_rounded, size: 15, color: Ks.soft),
              const SizedBox(width: 6),
              Expanded(
                child: Text(t.value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            ]),
            const SizedBox(height: 10),
            WavyProgress(value: 1 - t.daysLeft / 60, color: t.daysLeft <= 14 ? Ks.red : Ks.lime),
            const SizedBox(height: 10),
            Text(t.why, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Ks.soft, fontSize: 13)),
            const SizedBox(height: 10),
            Row(children: [
              IconButton.filledTonal(
                tooltip: 'Vorlesen',
                onPressed: () => state.sayNow('${t.title}. ${t.score} von 100. Frist ${t.deadline}. ${t.why}'),
                style: IconButton.styleFrom(backgroundColor: Ks.card, foregroundColor: Ks.soft),
                icon: const Icon(Icons.volume_up_rounded, size: 20),
              ),
              IconButton.filledTonal(
                tooltip: saved ? 'Gemerkt' : 'Merken',
                isSelected: saved,
                onPressed: () {
                  HapticFeedback.lightImpact();
                  state.toggleSaved(t.id);
                },
                style: IconButton.styleFrom(
                  backgroundColor: saved ? Ks.lime : Ks.card,
                  foregroundColor: saved ? Ks.navy : Ks.soft,
                ),
                icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_add_outlined, size: 20),
              ),
              const Spacer(),
              SplitButton(
                label: 'Verteilen',
                onPressed: () => state.distributeTender(t.id),
                options: {
                  'Angebot starten': () => state.handle('Starte das Angebot für ${t.title}'),
                  'Details': onOpen,
                },
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
