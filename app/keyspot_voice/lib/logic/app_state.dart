import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/demo_data.dart';
import '../services/recorder.dart';
import '../services/voice_server.dart';
import '../services/voice_service.dart';
import 'auth.dart';
import 'intent.dart';

class SentItem {
  const SentItem(this.item, this.tender, this.time);
  final RouteItem item;
  final String tender;
  final DateTime time;
}

/// Der ganze Zustand der App. Die Ansichten hören mit ListenableBuilder zu.
class AppState extends ChangeNotifier {
  AppState(this.voice, {this.auth = const AuthService(), VoiceServer? server, Recorder? recorder})
      : server = server ?? VoiceServer(),
        recorder = recorder ?? Recorder();

  final VoiceService voice;
  final AuthService auth;

  /// Whisper und Gemma auf dem PC. Ohne Server nutzt die App die Android
  /// Spracherkennung und einfache Regeln.
  final VoiceServer server;
  final Recorder recorder;

  /// true, solange Whisper und Gemma arbeiten.
  bool thinking = false;
  bool _recording = false;

  /// null heißt: nicht angemeldet, die App zeigt den Login.
  Session? session;
  bool signingIn = false;
  String? signInError;

  int tab = 0;
  bool driveMode = false;
  bool readAloud = true;
  double speechRate = 0.5;

  bool listening = false;
  bool simulated = false;
  String heard = '';
  double level = 0;

  List<InfoCard>? cards;
  int cardIndex = 0;
  DistributionPlan? pending;

  final Set<String> saved = {};
  final List<SentItem> sent = [];
  final List<String> history = [];

  /// Meldungen für die SnackBar.
  final StreamController<String> _toasts = StreamController.broadcast();
  Stream<String> get toasts => _toasts.stream;

  int _sample = 0;
  int _speakToken = 0;
  bool _handled = false;
  Timer? _simTimer;

  // Stimmtest
  bool trainingMode = false;
  int trainingIndex = 0;
  String trainingHeard = '';
  TrainingResult? trainingResult;

  Future<void> init() async {
    voice.onStatus = (s) {
      if ((s == 'done' || s == 'notListening') && listening && !simulated) {
        listening = false;
        _finishListening();
      }
    };
    voice.onError = (e) {
      if (!listening) return;
      listening = false;
      notifyListeners();
      _toasts.add(_errorText(e));
    };
    recorder.onLevel = (l) {
      level = l;
      notifyListeners();
    };
    recorder.onSilence = () {
      if (_recording) _stopRecording();
    };
    await voice.init();
    await server.check();
    notifyListeners();
  }

  /// Spracherkennung echt: über den Server (Whisper) oder Android.
  bool get micReal => server.available || voice.sttAvailable;

  Future<void> _startRecording() async {
    if (!await recorder.hasPermission()) {
      _toasts.add('Mikrofon ist nicht erlaubt. Bitte in den Einstellungen freigeben.');
      return;
    }
    simulated = false;
    _recording = true;
    listening = true;
    heard = '';
    notifyListeners();
    try {
      await recorder.start();
    } catch (e) {
      _recording = false;
      listening = false;
      notifyListeners();
      _toasts.add('Aufnahme ging nicht: $e');
    }
  }

  Future<void> _stopRecording() async {
    if (!_recording) return;
    _recording = false;
    listening = false;
    level = 0;
    final file = await recorder.stop();
    if (file == null) {
      notifyListeners();
      _toasts.add('Nichts aufgenommen. Nochmal tippen und sprechen.');
      return;
    }
    thinking = true;
    heard = 'Ich höre mir das an ...';
    notifyListeners();
    try {
      final r = await server.sendVoice(file, hasPending: pending != null, hasCards: cards != null);
      thinking = false;
      if (r.text.isEmpty) {
        heard = '';
        notifyListeners();
        _toasts.add('Nichts verstanden. Nochmal tippen und sprechen.');
        return;
      }
      _applyServer(r);
    } catch (e) {
      thinking = false;
      heard = '';
      server.available = false;
      notifyListeners();
      _toasts.add('Sprachserver auf dem PC nicht erreichbar. Läuft er?');
    }
  }

  void _applyServer(ServerReply r) {
    _remember(r.text);
    final reply = fromServer(
      intent: r.intent,
      text: r.text,
      industry: r.industry,
      region: r.region,
      answer: r.answer,
      hasPending: pending != null,
      hasCards: cards != null,
    );
    _apply(reply);
  }

  void _remember(String text) {
    heard = text;
    history.insert(0, text);
    if (history.length > 8) history.removeLast();
  }

  String _errorText(String code) {
    if (code.contains('no_match')) return 'Nichts verstanden. Nochmal tippen und sprechen.';
    if (code.contains('permission')) return 'Mikrofon ist nicht erlaubt. Bitte in den Einstellungen freigeben.';
    if (code.contains('network')) return 'Keine Verbindung zur Spracherkennung.';
    return 'Die Spracherkennung hat gehakt. Nochmal versuchen.';
  }

  // ---------------- Anmelden und Abmelden ----------------

  Future<void> signIn(String email, String password) => _signIn(() => auth.signIn(email, password));

  Future<void> signInWithMicrosoft() => _signIn(auth.signInWithMicrosoft);

  Future<void> _signIn(Future<Session> Function() call) async {
    signingIn = true;
    signInError = null;
    notifyListeners();
    try {
      session = await call();
    } on AuthError catch (e) {
      signInError = e.message;
    } finally {
      signingIn = false;
      notifyListeners();
    }
  }

  /// Meldet ab und vergisst alles aus dieser Sitzung.
  Future<void> signOut() async {
    _simTimer?.cancel();
    if (listening && !simulated) await voice.stopListening();
    await stopSpeaking();
    session = null;
    signInError = null;
    tab = 0;
    driveMode = false;
    listening = false;
    heard = '';
    cards = null;
    pending = null;
    saved.clear();
    sent.clear();
    history.clear();
    trainingHeard = '';
    trainingResult = null;
    notifyListeners();
  }

  void setTab(int i) {
    tab = i;
    notifyListeners();
  }

  void toggleDrive() {
    driveMode = !driveMode;
    if (driveMode) {
      readAloud = true;
      tab = 0;
      _say('Fahrmodus an. Tipp auf den großen Knopf und sag, was du brauchst.');
    }
    notifyListeners();
  }

  // ---------------- Sprechknopf ----------------

  Future<void> pressTalk() async {
    trainingMode = false;
    if (thinking) return;
    if (_recording) {
      await _stopRecording();
      return;
    }
    if (listening) {
      if (simulated) {
        _simTimer?.cancel();
        listening = false;
        _finishListening();
      } else {
        await voice.stopListening();
      }
      return;
    }
    await stopSpeaking();
    heard = '';
    _handled = false;
    if (!server.available) await server.check();
    if (server.available) {
      await _startRecording();
      return;
    }
    if (voice.sttAvailable) {
      simulated = false;
      listening = true;
      notifyListeners();
      try {
        await voice.listen(
          onResult: (words, isFinal) {
            heard = words;
            notifyListeners();
            if (isFinal) {
              listening = false;
              _finishListening();
            }
          },
          onLevel: (l) {
            level = l;
            notifyListeners();
          },
        );
      } catch (_) {
        // Mikrofon nicht nutzbar: Beispielsatz statt Hängenbleiben.
        _toasts.add('Mikrofon nicht nutzbar. Ich spiele einen Beispielsatz ab.');
        _simulate();
      }
    } else {
      _simulate();
    }
  }

  void _simulate() {
    simulated = true;
    listening = true;
    final words = sampleCommands[_sample++ % sampleCommands.length].split(' ');
    var i = 0;
    _simTimer?.cancel();
    _simTimer = Timer.periodic(const Duration(milliseconds: 230), (t) {
      i++;
      heard = words.take(i).join(' ');
      level = (i % 3) * 3.0 + 2;
      notifyListeners();
      if (i >= words.length) {
        t.cancel();
        Timer(const Duration(milliseconds: 400), () {
          listening = false;
          _finishListening();
        });
      }
    });
    notifyListeners();
  }

  void _finishListening() {
    level = 0;
    if (trainingMode) {
      _finishTraining();
      return;
    }
    if (_handled) {
      notifyListeners();
      return;
    }
    _handled = true;
    if (heard.trim().isEmpty) {
      notifyListeners();
      return;
    }
    handle(heard.trim());
  }

  // ---------------- Verstehen und antworten ----------------

  /// Versteht einen Satz: mit Gemma, wenn der Server läuft, sonst mit Regeln.
  Future<void> handle(String text) async {
    if (server.available) {
      thinking = true;
      heard = text;
      notifyListeners();
      try {
        final r = await server.understand(text, hasPending: pending != null, hasCards: cards != null);
        thinking = false;
        _applyServer(r);
        return;
      } catch (_) {
        thinking = false;
        server.available = false;
      }
    }
    _remember(text);
    _apply(understand(text, hasPending: pending != null, hasCards: cards != null));
  }

  void _apply(Reply reply) {
    switch (reply) {
      case ConfirmReply():
        confirmSend();
      case CancelReply():
        pending = null;
        _showCards(const [InfoCard(kicker: 'Abgebrochen', big: 'Nichts verschickt', small: 'Der Verteilplan ist verworfen.')]);
      case StepReply(:final delta):
        step(delta);
      case PlanReply(:final plan):
        pending = plan;
        cards = null;
        tab = 0;
        notifyListeners();
        _say(plan.spoken);
      case SaveReply(:final tenderId):
        saved.add(tenderId);
        _showCards(const [InfoCard(kicker: 'Gemerkt', big: 'Nordheide ist gemerkt', small: 'Liegt morgen früh oben in deiner Liste am Rechner.')]);
      case CardsReply(:final cards):
        pending = null;
        _showCards(cards);
    }
  }

  void _showCards(List<InfoCard> list) {
    cards = list;
    cardIndex = 0;
    tab = 0;
    notifyListeners();
    readFrom(0);
  }

  void step(int delta) {
    final c = cards;
    if (c == null) return;
    cardIndex = (cardIndex + delta).clamp(0, c.length - 1);
    notifyListeners();
    readFrom(cardIndex);
  }

  void confirmSend() {
    final p = pending;
    if (p == null) return;
    final now = DateTime.now();
    for (final i in p.items) {
      sent.insert(0, SentItem(i, p.tender, now));
    }
    pending = null;
    _showCards([
      InfoCard(
        kicker: 'Verteilt, simuliert',
        big: '${p.items.length} Aufgaben in keyspot angelegt',
        small: 'Jede Person bekommt eine Push Nachricht mit Link auf die Seiten. Es ging keine Mail raus.',
        source: 'Verteilt',
      ),
    ]);
  }

  void cancelPlan() {
    pending = null;
    notifyListeners();
  }

  void distributeTender(String id) {
    handle('Verteile die Ausschreibung');
  }

  void toggleSaved(String id) {
    saved.contains(id) ? saved.remove(id) : saved.add(id);
    notifyListeners();
  }

  void clearSent() {
    sent.clear();
    notifyListeners();
  }

  // ---------------- Vorlesen ----------------

  /// Liest Karten ab [from] nacheinander vor und blättert dabei mit.
  Future<void> readFrom(int from, {bool force = false}) async {
    if (!readAloud && !force) return;
    final list = cards;
    if (list == null) return;
    final token = ++_speakToken;
    await voice.stopSpeaking();
    for (var i = from; i < list.length; i++) {
      if (token != _speakToken || cards != list) return;
      if (cardIndex != i) {
        cardIndex = i;
        notifyListeners();
      }
      final spoken = await voice.speak(list[i].spoken);
      // Ohne Vorlesen nicht selbst weiterblättern, sonst landet man auf der letzten Karte.
      if (!spoken) return;
    }
  }

  Future<void> _say(String text) async {
    if (!readAloud) return;
    ++_speakToken;
    await voice.stopSpeaking();
    await voice.speak(text);
  }

  Future<void> sayNow(String text) async {
    ++_speakToken;
    await voice.stopSpeaking();
    await voice.speak(text);
  }

  Future<void> stopSpeaking() async {
    ++_speakToken;
    await voice.stopSpeaking();
  }

  void setReadAloud(bool v) {
    readAloud = v;
    if (!v) stopSpeaking();
    notifyListeners();
  }

  void setRate(double r) {
    speechRate = r;
    voice.setRate(r);
    notifyListeners();
  }

  // ---------------- Stimmtest ----------------

  Future<void> pressTraining() async {
    if (!voice.sttAvailable) {
      // Typische Fehler einer allgemeinen Erkennung, damit man das Prinzip sieht.
      const fake = [
        'Bitte verteile Los 2 der Ausschreibung Nord Heide an Jonas Brand.',
        'Wie hoch ist die Vertrags Strafe im Nachtrag 2?',
        'Zeig mir alle Ausschluss Gründe und die Vergabe Nummer.',
      ];
      trainingHeard = fake[trainingIndex];
      _finishTraining();
      return;
    }
    if (listening) {
      await voice.stopListening();
      return;
    }
    trainingMode = true;
    trainingHeard = '';
    trainingResult = null;
    simulated = false;
    listening = true;
    notifyListeners();
    await voice.listen(onResult: (words, isFinal) {
      trainingHeard = words;
      notifyListeners();
      if (isFinal) {
        listening = false;
        _finishTraining();
      }
    });
  }

  void _finishTraining() {
    trainingMode = false;
    trainingResult = compareTraining(trainingSentences[trainingIndex], trainingHeard);
    notifyListeners();
  }

  void nextTraining() {
    trainingIndex = (trainingIndex + 1) % trainingSentences.length;
    trainingHeard = '';
    trainingResult = null;
    notifyListeners();
  }

  void toast(String msg) => _toasts.add(msg);

  @override
  void dispose() {
    _simTimer?.cancel();
    recorder.dispose();
    _toasts.close();
    super.dispose();
  }
}
