import 'package:material_ui/material_ui.dart';

import '../logic/app_state.dart';
import '../services/app_exit.dart';
import '../theme.dart';
import '../widgets/fx2.dart';
import '../widgets/widgets.dart';

/// Profil mit Konto, Firma, Rollen und Abmelden.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = state.session;
        if (p == null) return const SizedBox.shrink();
        return Scaffold(
          appBar: AppBar(title: const Text('Profil')),
          body: AuroraBackground(
            child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Row(children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Ks.lime,
                  child: Text(p.initials, style: const TextStyle(color: Ks.navy, fontSize: 22, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                    Text(p.email, style: const TextStyle(color: Ks.soft, fontSize: 13)),
                  ]),
                ),
              ]),
              const SizedBox(height: 20),
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('ANSICHT', style: TextStyle(color: Ks.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.4)),
                  const SizedBox(height: 4),
                  const Text('Wie viel die App auf einmal zeigt.', style: TextStyle(color: Ks.soft, fontSize: 13)),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<Detail>(
                      showSelectedIcon: false,
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: Ks.lime,
                        selectedForegroundColor: Ks.navy,
                        foregroundColor: Ks.soft,
                        side: const BorderSide(color: Ks.line),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                      segments: [for (final d in Detail.values) ButtonSegment(value: d, label: FittedBox(fit: BoxFit.scaleDown, child: Text(d.label, maxLines: 1, softWrap: false)))],
                      selected: {state.detail},
                      onSelectionChanged: (v) => state.setDetail(v.first),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(state.detail.explain, style: const TextStyle(color: Ks.muted, fontSize: 12, height: 1.35)),
                  const Divider(color: Ks.line, height: 20),
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: state.bigText,
                      onChanged: state.setBigText,
                      activeThumbColor: Ks.navy,
                      activeTrackColor: Ks.lime,
                      title: const Text('Große Schrift', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                      subtitle: const Text('Alle Texte etwas größer, gut im Auto und für müde Augen.', style: TextStyle(color: Ks.muted, fontSize: 12)),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        state.restartOnboarding();
                      },
                      icon: const Icon(Icons.quiz_outlined, size: 18),
                      label: const Text('Einstiegsfragen nochmal beantworten'),
                      style: TextButton.styleFrom(foregroundColor: Ks.lime, padding: EdgeInsets.zero),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _row('Firma', p.company),
                  _row('Angemeldet über', p.viaMicrosoft ? 'Microsoft' : 'E-Mail und Passwort'),
                  _row('Verbindung', 'keyspot, simuliert'),
                  const SizedBox(height: 8),
                  const Text('ROLLEN', style: TextStyle(color: Ks.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.4)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 6, children: [for (final r in p.roles) Tag(_roleName(r), ok: true)]),
                  const SizedBox(height: 12),
                  const Text('FREIGESCHALTET', style: TextStyle(color: Ks.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.4)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 6, children: [for (final f in p.features) Tag(f, ok: true)]),
                ]),
              ),
              const SizedBox(height: 12),
              const Panel(
                child: Text(
                  'Im echten Produkt kommen Name, Firma, Rollen und Funktionen aus deinem keyspot Konto. '
                  'Hier sind sie erfunden.',
                  style: TextStyle(color: Ks.soft, fontSize: 13),
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () async {
                  Navigator.of(context).pop();
                  await state.signOut();
                  await closeAppAfterSignOut();
                },
                icon: const Icon(Icons.logout_rounded),
                label: Text(closesOnSignOut ? 'Abmelden und App schließen' : 'Abmelden'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Ks.red,
                  side: const BorderSide(color: Ks.red),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                  closesOnSignOut
                      ? 'Verlauf und Verteilliste dieser Sitzung werden gelöscht, danach schließt sich die App.'
                      : 'Verlauf und Verteilliste dieser Sitzung werden gelöscht.',
                  textAlign: TextAlign.center, style: TextStyle(color: Ks.muted, fontSize: 12)),
            ],
          ),
          ),
        );
      },
    );
  }

  /// Rollennamen aus keyspot in Alltagssprache.
  static String _roleName(String r) => switch (r.toLowerCase()) {
        'raguser' => 'Fragen an Dokumente',
        'user' => 'Nutzer',
        'admin' => 'Verwaltung',
        _ => r,
      };

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(color: Ks.muted, fontSize: 13))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
        ]),
      );
}
