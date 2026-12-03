import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../logic/app_state.dart';
import '../theme.dart';

/// Anmeldung im Look der keyspot Plattform (app.keyspot.ai/login):
/// helle Karte auf dunklem Grund, oben das Logo auf Navy, darunter
/// „Mit Microsoft anmelden“, „oder“, Reiter Login und Registrieren,
/// Felder mit Beschriftung darüber, dunkler Knopf. Im Prototyp simuliert:
/// jede Eingabe klappt, nichts wird verschickt.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.state});
  final AppState state;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

const _card = Color(0xFFF3F6F8);
const _ink = Color(0xFF0B3550);
const _hint = Color(0xFF8A9AA6);
const _field = Color(0xFFB9C4CC);
const _olive = Color(0xFF4F7A12);
const _line = Color(0xFFD5DDE2);
const _darkGradient = LinearGradient(colors: [Color(0xFF011B29), Ks.navy, Ks.petrol]);

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  int _tab = 0;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    widget.state.signIn(_email.text, _password.text);
  }

  InputDecoration _deco(String hint, {Widget? suffix}) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: _hint),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.6),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        suffixIcon: suffix,
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _field, width: 1.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _ink, width: 1.5)),
      );

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 14),
        child: Text(t, style: const TextStyle(color: _ink, fontSize: 13)),
      );

  Widget _glow(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [Ks.lime.withValues(alpha: alpha), Ks.lime.withValues(alpha: 0)]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return Scaffold(
      backgroundColor: Ks.navy,
      body: Stack(children: [
        // Lichtschein oben rechts und unten links wie auf der Plattform.
        Positioned(top: -120, right: -120, child: _glow(320, 0.55)),
        Positioned(bottom: -140, left: -140, child: _glow(340, 0.35)),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 30, offset: Offset(0, 12))],
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Container(
                      height: 78,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), gradient: _darkGradient),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Image.asset('assets/keyspot_logo_white_wordmark.png', height: 36, semanticLabel: 'keyspot'),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: Ks.lime)),
                          child: const Text('VOICE', style: TextStyle(color: Ks.lime, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 2)),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: s.signingIn ? null : s.signInWithMicrosoft,
                      icon: const _MicrosoftMark(),
                      label: const Text('Mit Microsoft anmelden'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _ink,
                        side: const BorderSide(color: _ink, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                      ),
                    ),
                    if (!AppConfig.microsoftReady)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text('Microsoft ist vorbereitet, noch simuliert.',
                            textAlign: TextAlign.center, style: TextStyle(color: _hint, fontSize: 11)),
                      ),
                    const SizedBox(height: 14),
                    const Row(children: [
                      Expanded(child: Divider(color: _line)),
                      Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('oder', style: TextStyle(color: _hint, fontSize: 12))),
                      Expanded(child: Divider(color: _line)),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      for (final (i, t) in ['Login', 'Registrieren'].indexed)
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _tab = i),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                border: Border(bottom: BorderSide(color: _tab == i ? _olive : _line, width: _tab == i ? 2.5 : 1)),
                              ),
                              child: Text(t,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: _ink, fontSize: 14, fontWeight: _tab == i ? FontWeight.w700 : FontWeight.w400)),
                            ),
                          ),
                        ),
                    ]),
                    if (_tab == 1)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text('Im Prototyp legt niemand ein Konto an. Melde dich einfach mit irgendeiner E-Mail an.',
                            textAlign: TextAlign.center, style: TextStyle(color: _ink)),
                      )
                    else ...[
                      const SizedBox(height: 4),
                      _label('E-Mail'),
                      TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        style: const TextStyle(color: _ink),
                        cursorColor: _ink,
                        decoration: _deco('E-Mail'),
                      ),
                      _label('Passwort'),
                      TextField(
                        controller: _password,
                        obscureText: !_showPassword,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                        style: const TextStyle(color: _ink),
                        cursorColor: _ink,
                        decoration: _deco(
                          'Passwort',
                          suffix: TextButton(
                            onPressed: () => setState(() => _showPassword = !_showPassword),
                            child: Text(_showPassword ? 'Verbergen' : 'Zeigen', style: const TextStyle(color: _hint, fontSize: 12)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: TextButton(
                          onPressed: () => s.toast('Im echten Produkt kommt hier die Mail zum Zurücksetzen. Im Prototyp gibt es kein Passwort.'),
                          child: const Text('Passwort vergessen?',
                              style: TextStyle(color: _ink, fontSize: 13, decoration: TextDecoration.underline, decorationColor: _ink)),
                        ),
                      ),
                      if (s.signInError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(s.signInError!,
                              textAlign: TextAlign.center, style: const TextStyle(color: Ks.red, fontWeight: FontWeight.w600)),
                        ),
                      const SizedBox(height: 6),
                      DecoratedBox(
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), gradient: _darkGradient),
                        child: TextButton(
                          onPressed: s.signingIn ? null : _submit,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                          ),
                          child: s.signingIn
                              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Ks.lime))
                              : const Text('Anmelden'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    const Text(
                      'Prototyp: Jede Eingabe klappt, nichts wird an keyspot geschickt. Bitte kein echtes Passwort eingeben.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _hint, fontSize: 11),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Die vier Farbquadrate, gezeichnet statt als Bilddatei.
class _MicrosoftMark extends StatelessWidget {
  const _MicrosoftMark();

  @override
  Widget build(BuildContext context) {
    Widget sq(Color c) => Container(width: 7, height: 7, color: c);
    return SizedBox(
      width: 16,
      height: 16,
      child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [sq(const Color(0xFFF25022)), sq(const Color(0xFF7FBA00))]),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [sq(const Color(0xFF00A4EF)), sq(const Color(0xFFFFB900))]),
      ]),
    );
  }
}
