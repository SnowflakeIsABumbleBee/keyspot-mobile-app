import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/app_state.dart';
import '../logic/offer.dart';
import '../logic/package_qa.dart';
import '../theme.dart';
import '../widgets/fx.dart';
import '../widgets/detail.dart';
import '../widgets/fx2.dart';
import '../widgets/viz.dart';
import '../widgets/widgets.dart';

/// Angebots Cockpit: vom Fund bis zur Abgabe, unterwegs steuerbar.
class OfferScreen extends StatelessWidget {
  const OfferScreen({super.key, required this.state});
  final AppState state;

  static const _commands = [
    'Wie weit ist das Angebot?',
    'Sollen wir mitbieten?',
    'Wie hoch ist die Vertragsstrafe?',
    'Und die Obergrenze?',
    'Fehlt etwas im Paket?',
    'Rechne mit 4 Prozent Marge',
    'Bieterfrage: Gilt der Deckel der Vertragsstrafe auch für Los 2?',
    'Frag die Nachunternehmer an',
    'Hol die Freigabe von Elena',
    'Erinnere Jonas',
    'Bauzeitenplan ist fertig',
  ];

  @override
  Widget build(BuildContext context) {
    final o = state.offer;
    final t = o.tender;
    return Stack(children: [
      FadeEdges(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          ScreenHeader(title: 'Angebot', what: t == null ? 'Hier steuerst du dein Angebot bis zur Abgabe.' : 'Dein Angebot für ${AppState.shortTitle(t)}. Was fehlt noch, und bis wann?'),
          GlassPanel(
            child: Row(children: [
              SizedBox(
                width: 72,
                height: 72,
                child: Stack(alignment: Alignment.center, children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: o.progress),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: v,
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        backgroundColor: Colors.white12,
                        color: Ks.lime,
                      ),
                    ),
                  ),
                  Text('${o.done}/${o.items.length}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                ]),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${o.done} von ${o.items.length} Posten fertig',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  // Wrap statt Row: mit Großer Schrift rutscht „kritisch“ in die nächste Zeile.
                  Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    if (t != null) CountdownChip(daysLeft: t.daysLeft, until: t.due),
                    if (o.critical.isNotEmpty) Tag('${o.critical.length} kritisch'),
                  ]),
                  const SizedBox(height: 8),
                  AvatarStack([for (final m in team.skip(1)) m.initials], size: 26),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          // Das Wichtigste zuerst: was ist zu tun.
          const Text('DAS IST NOCH ZU TUN', style: kicker),
          const SizedBox(height: 2),
          const Text('Tippe einen Posten an, um ihn abzuhaken oder weiterzugeben.', style: TextStyle(color: Ks.muted, fontSize: 13)),
          for (final g in o.groups) ...[
            const SizedBox(height: 12),
            Text(g.toUpperCase(), style: kicker),
            const SizedBox(height: 6),
            for (final (i, item) in o.items.where((x) => x.group == g).indexed)
              Stagger(index: i, child: _item(item)),
          ],
          if (o.questions.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text('BIETERFRAGEN IM ENTWURF', style: kicker),
            for (final q in o.questions)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: GlassPanel(radius: 14, padding: const EdgeInsets.all(12), child: Text(q, style: const TextStyle(color: Ks.soft))),
              ),
          ],
          const SizedBox(height: 18),
          const Text('MEHR WISSEN', style: kicker),
          const SizedBox(height: 2),
          const Text('Aufklappen, wenn du es brauchst.', style: TextStyle(color: Ks.muted, fontSize: 13)),
          const SizedBox(height: 8),
          DetailSection(
            state: state,
            icon: Icons.event_rounded,
            title: 'Fristen',
            hint: 'Alle Termine, die der PC im Paket gefunden hat',
            open: true,
            child: _termine(state.package),
          ),
          DetailSection(
            state: state,
            icon: Icons.gavel_rounded,
            title: 'Vertrag auf einen Blick',
            hint: 'Strafe, Bürgschaft, Zahlungsziel gegen eure Grenzen',
            child: _vertrag(state.package),
          ),
          DetailSection(
            state: state,
            icon: Icons.record_voice_over_rounded,
            title: 'Sprachbefehle zum Antippen',
            hint: 'Beispiele, was du der App sagen kannst',
            onlyFrom: Detail.normal,
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in _commands)
                ActionChip(
                  avatar: const Icon(Icons.mic_none_rounded, size: 16, color: Ks.lime),
                  label: Text(c),
                  labelStyle: const TextStyle(color: Ks.soft, fontSize: 13),
                  backgroundColor: Ks.navy,
                  side: const BorderSide(color: Ks.line),
                  shape: const StadiumBorder(),
                  onPressed: () => state.handle(c),
                ),
            ]),
          ),
          DetailSection(
            state: state,
            icon: Icons.timeline_rounded,
            title: 'Phasen und Countdown',
            hint: 'Wo das Angebot steht und wie viel Zeit bleibt',
            onlyFrom: Detail.normal,
            child: _phases(o),
          ),
          DetailSection(
            state: state,
            icon: Icons.radar_rounded,
            title: 'Mitbieten oder nicht',
            hint: 'Go oder No Go aus sechs Kriterien',
            onlyFrom: Detail.normal,
            child: _goNoGo(o),
          ),
          DetailSection(
            state: state,
            icon: Icons.calculate_rounded,
            title: 'Kalkulation',
            hint: 'Angebotssumme, Kosten und Marge',
            onlyFrom: Detail.normal,
            child: Builder(builder: (context) => _calculation(context, o)),
          ),
          DetailSection(
            state: state,
            icon: Icons.view_kanban_rounded,
            title: 'Aufgaben Brett',
            hint: 'Posten nach Status verschieben',
            onlyFrom: Detail.profi,
            child: _board(o),
          ),
          DetailSection(
            state: state,
            icon: Icons.view_timeline_rounded,
            title: 'Zeitplan',
            hint: 'Wer macht was bis wann',
            onlyFrom: Detail.profi,
            child: _gantt(o),
          ),
          const SizedBox(height: 6),
          _finish(context, o),
          const SizedBox(height: 70),
        ],
      ),
      ),
      Positioned(
        right: 16,
        bottom: 16,
        child: FabMenu(actions: [
          (Icons.mic_rounded, 'Status per Sprache', () => state.handle('Was ist noch offen?')),
          (Icons.help_outline_rounded, 'Bieterfrage', () => state.handle('Stell eine Bieterfrage zur Vertragsstrafe')),
          (Icons.notifications_active_outlined, 'Erinnere Jonas', () => state.handle('Erinnere Jonas')),
        ]),
      ),
    ]);
  }

  static DateTime? _date(String d) {
    final m = RegExp(r'(\d{1,2})\.(\d{1,2})\.(\d{4})').firstMatch(d);
    if (m == null) return null;
    return DateTime(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!));
  }

  /// Phasen, Countdown im Klappzahlen Stil und Aktivitätsringe je Bereich.
  Widget _phases(Offer o) {
    final t = o.tender;
    final due = t?.due;
    final current = state.submitted ? 5 : state.released ? 4 : o.progress >= 0.75 ? 3 : o.progress >= 0.4 ? 2 : 1;
    double share(Set<String> groups) {
      final l = o.items.where((i) => groups.contains(i.group)).toList();
      return l.isEmpty ? 0 : l.where((i) => i.status == ItemStatus.fertig).length / l.length;
    }

    return GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('PHASEN BIS ZUR ABGABE', style: kicker),
        const SizedBox(height: 10),
        PhaseStepper(phases: const ['Go', 'Eignung', 'Kalkulation', 'Freigabe', 'Abgabe'], current: current),
        if (due != null) ...[
          const SizedBox(height: 14),
          Text('NOCH BIS ZUR ABGABE, ${t!.deadline}', style: kicker),
          const SizedBox(height: 8),
          FlipCountdown(until: due),
        ],
        const SizedBox(height: 14),
        ActivityRings(rings: [
          ('Eignung und Go', share({'Eignung', 'Entscheidung'}), Ks.lime),
          ('Kalkulation und Technik', share({'Kalkulation', 'Technik'}), Ks.blue),
          ('Recht und Abgabe', share({'Recht', 'Formblätter', 'Abgabe'}), const Color(0xFFB98CFF)),
        ], size: 104),
      ]),
    );
  }

  /// Kanban: Posten lange drücken und in eine andere Spalte ziehen.
  Widget _board(Offer o) {
    const cols = {'offen': ItemStatus.offen, 'in Arbeit': ItemStatus.inArbeit, 'kritisch': ItemStatus.kritisch, 'fertig': ItemStatus.fertig};
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('BRETT NACH STATUS', style: kicker),
      const Text('Lange drücken und in eine andere Spalte ziehen.', style: mutedStyle),
      const SizedBox(height: 8),
      KanbanBoard<OfferItem>(
        columns: cols.keys.toList(),
        // Überfällige Posten stehen bei „kritisch“.
        itemsOf: (c) => o.items
            .where((i) => cols[c] == ItemStatus.kritisch ? i.isCritical : i.status == cols[c] && !i.overdue)
            .toList(),
        titleOf: (i) => i.title,
        colorOf: (c) => switch (cols[c]!) {
          ItemStatus.fertig => Ks.lime,
          ItemStatus.kritisch => Ks.red,
          ItemStatus.inArbeit => Ks.blue,
          ItemStatus.offen => Ks.muted,
        },
        onMove: (i, c) => state.setItemStatus(i, cols[c]!),
      ),
    ]);
  }

  /// Gantt: jeder offene Posten als Balken von heute bis zu seinem Termin.
  Widget _gantt(Offer o) {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final rows = <(String, DateTime, DateTime, Color)>[];
    for (final i in o.items.where((i) => i.status != ItemStatus.fertig)) {
      final d = _date(i.due);
      if (d == null) continue;
      rows.add((i.title.split(',').first, start, d.isBefore(start) ? start.add(const Duration(days: 1)) : d,
          i.isCritical ? Ks.red : i.status == ItemStatus.inArbeit ? Ks.blue : Ks.soft));
    }
    rows.sort((a, b) => a.$3.compareTo(b.$3));
    final end = rows.isEmpty ? start.add(const Duration(days: 30)) : rows.last.$3.add(const Duration(days: 2));
    return GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('ZEITPLAN DER OFFENEN POSTEN', style: kicker),
        const SizedBox(height: 10),
        if (rows.isEmpty) const Text('Alles fertig.', style: TextStyle(color: Ks.lime)) else GanttChart(rows: rows.take(9).toList(), start: start, end: end),
      ]),
    );
  }

  /// Freigabe durch Halten, Abgabe durch Schieben. Beides nur simuliert.
  Widget _finish(BuildContext context, Offer o) => TiltCard(
        child: GlassPanel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('FREIGABE UND ABGABE', style: kicker),
            const SizedBox(height: 4),
            const Text('Simuliert. Es geht nichts an den Auftraggeber.', style: mutedStyle),
            const SizedBox(height: 12),
            if (!state.released)
              HoldToConfirm(label: 'Zum Freigeben gedrückt halten', onConfirmed: state.release)
            else
              const Tag('Freigegeben', ok: true),
            const SizedBox(height: 12),
            if (state.released && !state.submitted)
              SlideToConfirm(label: 'Zum Abgeben schieben', onConfirmed: state.submit)
            else if (state.submitted)
              const Tag('Abgegeben, simuliert', ok: true)
            else
              const Text('Abgeben geht erst nach der Freigabe.', style: TextStyle(color: Ks.muted, fontSize: 12)),
          ]),
        ),
      );

  static const _months = ['Jan', 'Feb', 'Mär', 'Apr', 'Mai', 'Jun', 'Jul', 'Aug', 'Sep', 'Okt', 'Nov', 'Dez'];

  static String _relative(DateTime d) {
    final now = DateTime.now();
    final days = DateTime(d.year, d.month, d.day).difference(DateTime(now.year, now.month, now.day)).inDays;
    if (days == 0) return 'heute';
    if (days == 1) return 'morgen';
    if (days < 0) return 'vor ${-days} Tagen';
    return 'in $days Tagen';
  }

  /// Termine mit gilt und bisher als Zeitstrahl: Datumskachel, Abstand zu
  /// heute, Quelle. Darüber steht klar, aus welchem Paket sie kommen.
  Widget _termine(Package p) {
    final warn = p.zeitfolge();
    // Termine ohne Datum (zum Beispiel „nach Vereinbarung“) stehen am Ende.
    final list = p.termine.toList()
      ..sort((a, b) => a.date == null
          ? (b.date == null ? 0 : 1)
          : b.date == null
              ? -1
              : a.date!.compareTo(b.date!));
    final today = DateTime.now();
    final nextIdx = list.indexWhere((f) => f.date != null && !f.date!.isBefore(DateTime(today.year, today.month, today.day)));
    return GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(p.fromPc ? Icons.usb_rounded : Icons.folder_open_rounded, color: Ks.lime, size: 18),
          const SizedBox(width: 6),
          Expanded(child: Text(p.fromPc ? 'FRISTEN, VOM PC GEHOLT' : 'FRISTEN AUS DEM PAKET', style: kicker)),
          Tag(warn.isEmpty ? 'Reihenfolge stimmt' : '${warn.length} prüfen', ok: warn.isEmpty),
        ]),
        const SizedBox(height: 4),
        Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        if (p.fromPc)
          const Text('Das Paket, das gerade in der keyspot Software am PC offen ist. Fragen dazu beantwortet die App auch offline.',
              style: TextStyle(color: Ks.muted, fontSize: 12)),
        if (p.fromPc && state.offer.tender != null && !p.name.toLowerCase().contains(AppState.shortTitle(state.offer.tender!).split(' ').last.toLowerCase()))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.info_outline_rounded, color: Ks.warn, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Achtung: Das ist ein anderes Paket als dein Angebot ${AppState.shortTitle(state.offer.tender!)}. '
                  'Dessen Abgabe ist am ${state.offer.tender!.deadline}.',
                  style: const TextStyle(color: Ks.warn, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          ),
        const SizedBox(height: 12),
        for (final (i, f) in list.indexed)
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // Datumskachel
              Container(
                width: 58,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: f.key == 'angebotsfrist' ? Ks.lime : (i == nextIdx ? Ks.blue : Colors.white.withValues(alpha: 0.06)),
                  border: Border.all(color: f.date == null ? Ks.line : Colors.transparent),
                ),
                child: f.date == null
                    ? const Center(child: Icon(Icons.event_busy_rounded, color: Ks.muted, size: 20))
                    : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('${f.date!.day}',
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                height: 1,
                                color: f.key == 'angebotsfrist' ? Ks.navy : Colors.white)),
                        Text('${_months[f.date!.month - 1]} ${f.date!.year % 100}',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: f.key == 'angebotsfrist' ? Ks.navy : Ks.soft)),
                      ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                    Row(children: [
                      Flexible(child: Text(f.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
                      if (f.bisher != null) ...[const SizedBox(width: 6), const Tag('gilt', ok: true)],
                    ]),
                    const SizedBox(height: 2),
                    Text(
                      f.date == null ? f.value : '${f.value}  ·  ${_relative(f.date!)}',
                      style: TextStyle(color: i == nextIdx ? Ks.blue : Ks.soft, fontSize: 12, fontWeight: i == nextIdx ? FontWeight.w700 : FontWeight.w400),
                    ),
                    if (f.bisher != null)
                      Text('bisher ${f.bisher} · ${f.bisherSource}',
                          style: const TextStyle(color: Ks.muted, fontSize: 11, decoration: TextDecoration.lineThrough)),
                  ]),
                ),
              ),
              Padding(padding: const EdgeInsets.only(bottom: 10), child: Center(child: _source(f.source))),
            ]),
          ),
        for (final w in warn) Text(w, style: const TextStyle(color: Ks.warn, fontSize: 12)),
      ]),
    );
  }

  /// Vertrag auf einen Blick: Werte gegen eure Grenzen.
  Widget _vertrag(Package p) {
    final rows = p.vertrag.toList();
    final over = rows.where((f) => f.ampel == Ampel.ueber).length;
    return GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('VERTRAG AUF EINEN BLICK', style: kicker)),
          if (over > 0) Tag('$over über eurer Grenze'),
        ]),
        const SizedBox(height: 10),
        for (final f in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 5, right: 10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: switch (f.ampel) {
                    Ampel.ueber => Ks.red,
                    Ampel.klaeren => Ks.warn,
                    Ampel.ok => Ks.lime,
                    null => Ks.muted,
                  },
                ),
              ),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(f.label, style: const TextStyle(color: Ks.soft, fontSize: 12)),
                  Text(f.value, style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (f.bisher != null)
                    Text('gilt laut Nachtrag, bisher ${f.bisher}', style: const TextStyle(color: Ks.muted, fontSize: 12)),
                  if (f.ampel == Ampel.ueber && f.note != null)
                    Text(f.note!, style: const TextStyle(color: Ks.red, fontSize: 12)),
                ]),
              ),
              _source(f.source),
            ]),
          ),
        ..._bullets(rows),
        if (p.missing.isNotEmpty) ...[
          const Divider(color: Ks.line),
          Text('Im Paket erwähnt, aber nicht hochgeladen: ${p.missing.map((m) => m.$1).join(', ')}',
              style: const TextStyle(color: Ks.warn, fontSize: 12)),
        ],
      ]),
    );
  }

  /// Soll und Ist als Bullet Balken: der Strich ist eure Grenze.
  List<Widget> _bullets(List<Fact> rows) {
    const limits = {
      'strafe_deckel': ('Deckel Vertragsstrafe', 5.0, 15.0, '%'),
      'buergschaft': ('Bürgschaft', 5.0, 15.0, '%'),
      'zahlungsziel': ('Zahlungsziel', 30.0, 90.0, 'Tage'),
      'gewaehrleistung': ('Gewährleistung', 5.0, 10.0, 'Jahre'),
    };
    final out = <Widget>[];
    for (final f in rows) {
      final l = limits[f.key];
      final m = RegExp(r'(\d+(?:,\d+)?)').firstMatch(f.value);
      if (l == null || m == null) continue;
      final v = double.parse(m[1]!.replaceAll(',', '.'));
      out.add(Padding(
        padding: const EdgeInsets.only(top: 8),
        child: BulletBar(label: l.$1, value: v, limit: l.$2, max: l.$3, unit: l.$4),
      ));
    }
    if (out.isEmpty) return out;
    return [const Divider(color: Ks.line), const Text('SOLL UND IST, DER STRICH IST EURE GRENZE', style: kicker), ...out, const SizedBox(height: 6)];
  }

  /// Fundstelle, lesbar statt Kürzel. Antippen sagt, wo es steht.
  Widget _source(String s) {
    final m = RegExp(r'^(.+?) S\. ?(\d+)').firstMatch(s);
    final label = m == null ? s : '${m[1]}, Seite ${m[2]}';
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => state.toast('Fundstelle: $label. Am PC öffnet keyspot genau diese Stelle im Dokument.'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: Ks.line)),
            child: Text(label, style: const TextStyle(color: Ks.blue, fontSize: 11, fontWeight: FontWeight.w600, decoration: TextDecoration.underline, decorationColor: Ks.blue)),
          ),
        ),
      ),
    );
  }

  Widget _goNoGo(Offer o) {
    final s = o.goScores;
    return GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Expanded(child: Text('GO ODER NO GO', style: kicker)),
          Tag('Go', ok: true),
        ]),
        const SizedBox(height: 6),
        Center(child: RadarChart(values: s, size: 230)),
        const SizedBox(height: 6),
        for (final e in s.entries) ...[
          Row(children: [
            Expanded(child: Text(e.key, style: const TextStyle(color: Ks.soft, fontSize: 13))),
            Text('${e.value}', style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: e.value / 100),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
              backgroundColor: Colors.white10,
              color: e.value >= 70 ? Ks.lime : e.value >= 50 ? Ks.warn : Ks.red,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ]),
    );
  }

  Widget _calculation(BuildContext context, Offer o) {
    final c = o.calc;
    final parts = <(String, double, Color)>[
      ('Material', c.material, Ks.blue),
      ('Lohn', c.labour, const Color(0xFF7FE3FF)),
      ('Nachunternehmer', c.subcontractors, const Color(0xFFB98CFF)),
      ('Baustelle', c.siteOverhead, Ks.soft),
      ('Zuschläge', c.overhead + c.risk, Ks.warn),
      ('Gewinn', c.margin, Ks.lime),
    ];
    final diff = c.vsEstimatePct;
    return GlassPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('KALKULATION', style: kicker),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Odometer(value: (c.total / 1000).round(), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          const Padding(padding: EdgeInsets.only(bottom: 4, left: 4), child: Text('Tsd. €', style: TextStyle(color: Ks.soft))),
        ]),
        Text(
          diff > 0 ? '${pct(diff)} über Schätzwert ${euro(c.estimate)}' : '${pct(-diff)} unter Schätzwert ${euro(c.estimate)}',
          style: TextStyle(color: diff > 3 ? Ks.warn : Ks.lime, fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        // Gestapelter Balken
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            child: Row(children: [
              for (final p in parts) Expanded(flex: (p.$2 / 1000).round(), child: Container(color: p.$3)),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 12, runSpacing: 4, children: [
          for (final p in parts)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: p.$3, shape: BoxShape.circle)),
              const SizedBox(width: 4),
              Text('${p.$1} ${euro(p.$2)}', style: const TextStyle(color: Ks.soft, fontSize: 11)),
            ]),
        ]),
        const SizedBox(height: 14),
        Center(child: DonutChart(parts: parts, center: pct(c.marginPct), caption: 'Marge', size: 150)),
        const SizedBox(height: 14),
        const Text('VOM MATERIAL ZUM ANGEBOTSPREIS', style: kicker),
        const SizedBox(height: 8),
        WaterfallChart(
          steps: [for (final p in parts) (p.$1 == 'Nachunternehmer' ? 'NU' : p.$1, p.$2)],
          totalLabel: 'Angebot',
          height: 150,
        ),
        const SizedBox(height: 10),
        Row(children: [
          const Text('Marge', style: TextStyle(color: Ks.soft)),
          Expanded(
            child: Slider(
              value: c.marginPct,
              min: 0,
              max: 15,
              divisions: 30,
              label: pct(c.marginPct),
              onChanged: (v) {
                HapticFeedback.selectionClick();
                state.setMargin(v);
              },
            ),
          ),
          Text(pct(c.marginPct), style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      ]),
    );
  }

  Widget _item(OfferItem i) {
    // Überfällige Posten rot, egal welcher Status gesetzt ist.
    final color = i.overdue ? Ks.red : switch (i.status) {
      ItemStatus.fertig => Ks.lime,
      ItemStatus.kritisch => Ks.red,
      ItemStatus.inArbeit => Ks.blue,
      ItemStatus.offen => Ks.muted,
    };
    final m = teamMember(i.owner);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            HapticFeedback.lightImpact();
            state.cycleItem(i);
          },
          child: GlassPanel(
            radius: 16,
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i.status == ItemStatus.fertig ? Ks.lime : Colors.transparent,
                  border: Border.all(color: color, width: 2),
                ),
                child: i.status == ItemStatus.fertig ? const Icon(Icons.check_rounded, size: 18, color: Ks.navy) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(i.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        decoration: i.status == ItemStatus.fertig ? TextDecoration.lineThrough : null,
                        color: i.status == ItemStatus.fertig ? Ks.muted : Colors.white,
                      )),
                  const SizedBox(height: 2),
                  Text('${m.name} · bis ${i.due}${i.note.isEmpty ? '' : ' · ${i.note}'}',
                      style: TextStyle(color: i.isCritical ? Ks.red : Ks.muted, fontSize: 12)),
                ]),
              ),
              const SizedBox(width: 8),
              Text(i.overdue ? 'überfällig' : i.status.label,
                  style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      ),
    );
  }
}
