import 'package:material_ui/material_ui.dart';

import '../logic/app_state.dart';
import '../logic/auth.dart';
import '../theme.dart';
import '../widgets/widgets.dart';

/// Anmeldung im Stil der keyspot Plattform: Logo, E-Mail, Passwort,
/// "Passwort vergessen" und "Mit Microsoft anmelden". Im Prototyp simuliert.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.state});
  final AppState state;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    widget.state.signIn(_email.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: [Ks.navy, Ks.petrol],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: Image.asset('assets/app_icon.png', width: 96, height: 96, semanticLabel: 'keyspot Voice Symbol')),
                      const SizedBox(height: 20),
                      Image.asset('assets/keyspot_logo_white_wordmark.png', height: 34, semanticLabel: 'keyspot'),
                      const SizedBox(height: 10),
                      const Text('VOICE', textAlign: TextAlign.center, style: kicker),
                      const SizedBox(height: 32),
                      const Text('Anmelden', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      const Text('Mit deinem keyspot Konto, wie auf der Plattform.', style: TextStyle(color: Ks.soft, fontSize: 14)),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: 'E-Mail', prefixIcon: Icon(Icons.mail_outline_rounded)),
                        validator: (v) => validateEmail(v ?? ''),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        obscureText: !_showPassword,
                        autofillHints: const [AutofillHints.password],
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'Passwort',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            tooltip: _showPassword ? 'Passwort verbergen' : 'Passwort zeigen',
                            icon: Icon(_showPassword ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                            onPressed: () => setState(() => _showPassword = !_showPassword),
                          ),
                        ),
                        validator: (v) => validatePassword(v ?? ''),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => s.toast('Im echten Produkt kommt hier die Mail zum Zurücksetzen. Im Prototyp gibt es kein Passwort.'),
                          child: const Text('Passwort vergessen?', style: TextStyle(color: Ks.soft)),
                        ),
                      ),
                      if (s.signInError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(s.signInError!, style: const TextStyle(color: Ks.red, fontWeight: FontWeight.w600)),
                        ),
                      FilledButton(
                        onPressed: s.signingIn ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: Ks.lime,
                          foregroundColor: Ks.navy,
                          disabledBackgroundColor: Ks.lime.withValues(alpha: 0.5),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        child: s.signingIn
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Ks.navy))
                            : const Text('Anmelden'),
                      ),
                      const SizedBox(height: 18),
                      const Row(children: [
                        Expanded(child: Divider(color: Ks.line)),
                        Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('oder', style: TextStyle(color: Ks.muted))),
                        Expanded(child: Divider(color: Ks.line)),
                      ]),
                      const SizedBox(height: 18),
                      OutlinedButton.icon(
                        onPressed: s.signingIn ? null : s.signInWithMicrosoft,
                        icon: const _MicrosoftMark(),
                        label: const Text('Mit Microsoft anmelden'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Ks.soft),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Ks.warn.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Ks.warn.withValues(alpha: 0.35)),
                        ),
                        child: const Text(
                          'Prototyp: Die Anmeldung ist simuliert. Jede gültige E-Mail mit beliebigem Passwort klappt. '
                          'Es wird nichts an keyspot geschickt und nichts gespeichert. Bitte kein echtes Passwort eingeben.',
                          style: TextStyle(color: Ks.warn, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Die vier Farbquadrate, gezeichnet statt als Bilddatei.
class _MicrosoftMark extends StatelessWidget {
  const _MicrosoftMark();

  @override
  Widget build(BuildContext context) {
    Widget sq(Color c) => Container(width: 8, height: 8, color: c);
    return SizedBox(
      width: 18,
      height: 18,
      child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [sq(const Color(0xFFF25022)), sq(const Color(0xFF7FBA00))]),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [sq(const Color(0xFF00A4EF)), sq(const Color(0xFFFFB900))]),
      ]),
    );
  }
}
