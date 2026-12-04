/// Aufklappbare Abschnitte je nach gewählter Ansicht (Einfach, Ausgewogen, Alles).
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/app_state.dart';
import '../theme.dart';

/// Ein Abschnitt mit Symbol, Titel und einem Satz, worum es geht.
///
/// * Einfach: eingeklappt. Abschnitte mit [onlyFrom] Alles fehlen ganz.
/// * Ausgewogen: eingeklappt, Titel sichtbar.
/// * Alles: gleich offen.
///
/// [open] erzwingt offen, zum Beispiel für das Wichtigste eines Reiters.
class DetailSection extends StatelessWidget {
  const DetailSection({
    super.key,
    required this.state,
    required this.icon,
    required this.title,
    required this.hint,
    required this.child,
    this.onlyFrom = Detail.easy,
    this.open = false,
  });

  final AppState state;
  final IconData icon;
  final String title;
  final String hint;
  final Widget child;
  final Detail onlyFrom;
  final bool open;

  @override
  Widget build(BuildContext context) {
    if (state.detail.index < onlyFrom.index) return const SizedBox.shrink();
    final expanded = open || state.detail == Detail.profi;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        type: MaterialType.transparency,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: PageStorageKey('$title.${state.detail.name}'),
            initiallyExpanded: expanded,
            onExpansionChanged: (_) => HapticFeedback.selectionClick(),
            tilePadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
            childrenPadding: const EdgeInsets.fromLTRB(0, 4, 0, 0),
            backgroundColor: Colors.transparent,
            collapsedBackgroundColor: Ks.card,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Ks.line)),
            collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Ks.line)),
            clipBehavior: Clip.antiAlias,
            iconColor: Ks.lime,
            collapsedIconColor: Ks.soft,
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: Ks.lime.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: Ks.lime, size: 20),
            ),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            subtitle: Text(hint, style: const TextStyle(color: Ks.muted, fontSize: 12)),
            children: [child],
          ),
        ),
      ),
    );
  }
}

/// Kopf eines Reiters: großer Titel und ein Satz, was man hier tut.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, required this.what, this.trailing});
  final String title;
  final String what;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
              const SizedBox(height: 2),
              Text(what, style: const TextStyle(color: Ks.soft, fontSize: 14, height: 1.35)),
            ]),
          ),
          ?trailing,
        ]),
      );
}
