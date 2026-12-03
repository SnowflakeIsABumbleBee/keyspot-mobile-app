import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../logic/app_state.dart';
import '../theme.dart';
import '../widgets/widgets.dart';

class TendersScreen extends StatelessWidget {
  const TendersScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        const Text('Neu seit gestern', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const Text('Sortiert nach Passung. Tippe auf Vorlesen, wenn du nicht hinschauen willst.', style: mutedStyle),
        for (final t in tenders) ...[
          const SizedBox(height: 12),
          _TenderCard(tender: t, state: state),
        ],
      ],
    );
  }
}

class _TenderCard extends StatelessWidget {
  const _TenderCard({required this.tender, required this.state});
  final Tender tender;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final t = tender;
    final saved = state.saved.contains(t.id);
    return Panel(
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
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _fact('FRIST', t.deadline)),
            const SizedBox(width: 8),
            Expanded(child: _fact('WERT', t.value)),
          ]),
          const SizedBox(height: 10),
          Text(t.why, style: const TextStyle(color: Ks.soft, fontSize: 13)),
          const SizedBox(height: 6),
          SourceChip(label: t.source, state: state),
          const SizedBox(height: 12),
          Row(children: [
            _btn('Vorlesen', () => state.sayNow('${t.title}. ${t.score} von 100. Frist ${t.deadline}. ${t.why}')),
            const SizedBox(width: 8),
            _btn(saved ? 'Gemerkt' : 'Merken', () => state.toggleSaved(t.id), on: saved),
            const SizedBox(width: 8),
            _btn('Verteilen', () => state.distributeTender(t.id)),
          ]),
        ],
      ),
    );
  }

  Widget _fact(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: Ks.muted, fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 1)),
          Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ]),
      );

  Widget _btn(String label, VoidCallback onTap, {bool on = false}) => Expanded(
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            backgroundColor: on ? Ks.lime : Colors.transparent,
            foregroundColor: on ? Ks.navy : Colors.white,
            side: BorderSide(color: on ? Ks.lime : Ks.line),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 10),
          ),
          child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ),
      );
}
