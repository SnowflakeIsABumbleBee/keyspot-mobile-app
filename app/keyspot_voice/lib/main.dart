import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'logic/app_state.dart';
import 'screens/login_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/sent_screen.dart';
import 'screens/talk_screen.dart';
import 'screens/tenders_screen.dart';
import 'screens/voice_screen.dart';
import 'services/voice_service.dart';
import 'theme.dart';
import 'widgets/widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState(VoiceService());
  runApp(KeyspotVoiceApp(state: state));
  unawaited(state.init());
}

class KeyspotVoiceApp extends StatefulWidget {
  const KeyspotVoiceApp({super.key, required this.state});
  final AppState state;

  @override
  State<KeyspotVoiceApp> createState() => _KeyspotVoiceAppState();
}

class _KeyspotVoiceAppState extends State<KeyspotVoiceApp> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<String>? _toastSub;

  @override
  void initState() {
    super.initState();
    _toastSub = widget.state.toasts.listen((msg) {
      _messenger.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(msg)));
    });
  }

  @override
  void dispose() {
    _toastSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'keyspot Voice',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      scaffoldMessengerKey: _messenger,
      // Ohne Anmeldung kommt man nicht in die App.
      home: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) => widget.state.session == null
            ? LoginScreen(state: widget.state)
            : HomeShell(state: widget.state),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.state});
  final AppState state;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final s = widget.state;
        final screens = [
          TalkScreen(state: s),
          TendersScreen(state: s),
          SentScreen(state: s),
          VoiceScreen(state: s),
        ];
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 64,
            titleSpacing: 20,
            title: Row(children: [
              Image.asset('assets/app_icon.png', width: 32, height: 32, semanticLabel: 'keyspot Voice Symbol'),
              const SizedBox(width: 10),
              Image.asset('assets/keyspot_logo_white_wordmark.png', height: 20, semanticLabel: 'keyspot'),
              const SizedBox(width: 10),
              const Tag('Demo'),
            ]),
            actions: [
              IconButton(
                tooltip: 'Profil und Abmelden',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => ProfileScreen(state: s)),
                ),
                icon: CircleAvatar(
                  radius: 16,
                  backgroundColor: Ks.lime,
                  child: Text(s.session?.initials ?? '?',
                      style: const TextStyle(color: Ks.navy, fontSize: 12, fontWeight: FontWeight.w800)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: FilterChip(
                  label: const Text('Fahrmodus'),
                  selected: s.driveMode,
                  onSelected: (_) => s.toggleDrive(),
                  showCheckmark: false,
                  avatar: Icon(Icons.directions_car_rounded, size: 18, color: s.driveMode ? Ks.navy : Ks.soft),
                  selectedColor: Ks.lime,
                  backgroundColor: Ks.card,
                  side: const BorderSide(color: Ks.line),
                  labelStyle: TextStyle(color: s.driveMode ? Ks.navy : Colors.white, fontWeight: FontWeight.w600),
                  shape: const StadiumBorder(),
                ),
              ),
            ],
          ),
          body: SafeArea(top: false, child: screens[s.driveMode ? 0 : s.tab]),
          bottomNavigationBar: s.driveMode
              ? null
              : NavigationBar(
                  selectedIndex: s.tab,
                  onDestinationSelected: s.setTab,
                  destinations: const [
                    NavigationDestination(icon: Icon(Icons.mic_none_rounded), selectedIcon: Icon(Icons.mic_rounded), label: 'Sprechen'),
                    NavigationDestination(icon: Icon(Icons.description_outlined), selectedIcon: Icon(Icons.description), label: 'Ausschreibungen'),
                    NavigationDestination(icon: Icon(Icons.share_outlined), selectedIcon: Icon(Icons.share), label: 'Verteilt'),
                    NavigationDestination(icon: Icon(Icons.graphic_eq_rounded), label: 'Stimme'),
                  ],
                ),
        );
      },
    );
  }
}
