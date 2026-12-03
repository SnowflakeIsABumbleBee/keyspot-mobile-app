import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../logic/app_state.dart';
import '../theme.dart';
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

  List<Tender> get _list {
    final q = _query.toLowerCase().trim();
    final l = [
      for (final t in allTenders)
        if (q.isEmpty || '${t.title} ${t.buyer} ${t.portal} ${t.region}'.toLowerCase().contains(q)) t,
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
            const Text('Ausschreibungen', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
            const Text('Wischen: rechts merken, links verteilen. Ziehen zum Aktualisieren.', style: mutedStyle),
            const SizedBox(height: 14),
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
              const SizedBox(height: 18),
              _overview(context, s),
              const SizedBox(height: 18),
              const Text('TOP PASSUNG', style: kicker),
              const SizedBox(height: 8),
              // Karussell (Material 3 CarouselView)
              SizedBox(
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
            ],
            const SizedBox(height: 16),
            Row(children: [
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
            CountdownChip(daysLeft: t.daysLeft),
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

  static double _mio(String v) {
    final m = RegExp(r'(\d+(?:[.,]\d+)*)').firstMatch(v);
    if (m == null) return 0.5;
    final raw = m[1]!;
    if (v.contains('Mio')) return double.parse(raw.replaceAll('.', '').replaceAll(',', '.'));
    return double.parse(raw.replaceAll('.', '').replaceAll(',', '.')) / 1000000;
  }

  /// Überblick: Blasen nach Frist und Passung, dazu der Trichter vom Fund zum Angebot.
  Widget _overview(BuildContext context, AppState s) {
    final ts = allTenders.toList();
    return GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('ÜBERBLICK', style: kicker),
        const Text('Links knappe Frist, oben gute Passung, groß heißt viel Auftragswert. Antippen öffnet.', style: mutedStyle),
        const SizedBox(height: 10),
        BubbleChart(
          points: [for (final t in ts) (t.title.split(',').first, t.daysLeft.toDouble(), t.score.toDouble(), _mio(t.value))],
          onTap: (i) => _details(context, ts[i]),
        ),
        const SizedBox(height: 16),
        const Text('VOM FUND ZUM ANGEBOT', style: kicker),
        const SizedBox(height: 8),
        FunnelChart(stages: [
          ('Gefunden', 1248),
          ('Passend', ts.length * 6),
          ('Gemerkt', s.saved.length + 3),
          ('Verteilt', s.sent.length + 2),
          ('Im Angebot', 1),
        ]),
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
            Row(children: [ScoreRing(score: t.score), const Spacer(), CountdownChip(daysLeft: t.daysLeft)]),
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
              CountdownChip(daysLeft: t.daysLeft),
              const SizedBox(width: 8),
              Text(t.deadline, style: const TextStyle(color: Ks.soft, fontSize: 12)),
              const Spacer(),
              Flexible(
                child: Text(t.value,
                    overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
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
