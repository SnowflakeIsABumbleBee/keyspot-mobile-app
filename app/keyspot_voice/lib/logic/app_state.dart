import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/demo_data.dart';
import '../services/local_store.dart';
import '../services/recorder.dart';
import '../services/usb_sync.dart';
import '../services/voice_server.dart';
import '../services/voice_service.dart';
import 'auth.dart';
import 'conversation.dart';
import 'intent.dart';
import 'offer.dart';
import 'package_qa.dart';
import 'question_log.dart';

/// Wie viel die App zeigt. Einfach ist der Standard: nur das Nötigste,
/// alles Weitere liegt in aufklappbaren Abschnitten.
enum Detail {
  easy('Einfach', 'Nur das Wichtigste. Grafiken und Extras sind eingeklappt.'),
  normal('Ausgewogen', 'Alle Abschnitte sichtbar, Details zum Aufklappen.'),
  profi('Alles', 'Alle Grafiken und Werkzeuge sind gleich offen.');

  const Detail(this.label, this.explain);
  final String label;
  final String explain;
}

/// Stufen vom Fund bis zum Angebot.
enum TenderStage {
  gefunden('Gefunden'),
  passend('Passend'),
  gemerkt('Gemerkt'),
  verteilt('Verteilt'),
  angebot('Im Angebot');

  const TenderStage(this.label);
  final String label;

  /// Ab dieser Passung gilt eine Ausschreibung als passend.
  static const passendAb = 70;
}

class SentItem {
  const SentItem(this.item, this.tender, this.time);
  final RouteItem item;
  final String tender;
  final DateTime time;
}

/// Der ganze Zustand der App. Die Ansichten hören mit ListenableBuilder zu.
class AppState extends ChangeNotifier {
  AppState(this.voice,
      {this.auth = const AuthService(), VoiceServer? server, Recorder? recorder, LocalStore? store, UsbSync? sync})
      : server = server ?? VoiceServer(),
        recorder = recorder ?? Recorder(),
        store = store ?? LocalStore(),
        sync = sync ?? UsbSync() {
    rahmendatenForBot = () => rahmendatenSaetze(package);
  }

  /// Verschlüsselte Ablage auf dem Handy, nichts geht in eine Cloud.
  final LocalStore store;

  /// Austausch mit dem keyspot PC, nur per USB Kabel.
  final UsbSync sync;
  Timer? _syncTimer;

  final VoiceService voice;
  final AuthService auth;

  /// Whisper und Gemma auf dem PC. Ohne Server nutzt die App die Android
  /// Spracherkennung und einfache Regeln.
  final VoiceServer server;
  final Recorder recorder;

  /// true, solange Whisper und Gemma arbeiten.
  bool thinking = false;
  bool _recording = false;

  /// Weckwort „keyspot“: das Mikrofon lauscht dauerhaft auf kurze Sätze.
  bool wakeWord = false;
  bool _wakeRunning = false;

  /// Das Angebot, an dem das Bid Team gerade arbeitet (erfunden).
  final Offer offer = Offer.nordheide();

  /// Rahmendaten der Ausschreibung Nordheide für Fragen zum Paket.
  Package package = Package.nordheide();

  /// Was die keyspot Software auf dem PC zuletzt geschickt hat.
  Map<String, dynamic>? _pcPaket;
  bool pcSoftwareActive = false;
  String _appliedPcSig = '';
  String pcScreening = '';
  List<Map<String, dynamic>> pcChecked = const [];
  final QaMemory qaMemory = QaMemory();

  /// Vorgeschlagene Folgefragen unter der letzten Antwort.
  List<String> followUps = const [];

  /// Gesprächsmodus: Mikrofon bleibt an, Aufträge laufen Stück für Stück.
  bool conversation = false;
  String _convBuffer = '';
  Future<void> _convChain = Future.value();
  int _convToken = 0;

  /// Was gerade mit der Aufnahme passiert, sichtbar unter dem Knopf.
  String recordStatus = '';
  Timer? _recTimer;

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

  /// Ansicht, beim ersten Start über drei Fragen gewählt.
  Detail detail = Detail.easy;

  /// true, sobald die Einstiegsfragen beantwortet oder übersprungen sind.
  bool onboarded = false;

  void setDetail(Detail d) {
    detail = d;
    notifyListeners();
  }

  /// Größere Schrift für alle, die schlecht sehen oder das Handy im Halter haben.
  bool bigText = false;

  void setBigText(bool v) {
    bigText = v;
    notifyListeners();
  }

  /// Einstiegsfragen fertig. Mit [drive] startet die App gleich im Fahrmodus
  /// (Antwort „Unterwegs, im Auto“).
  void finishOnboarding(Detail d, {bool drive = false}) {
    detail = d;
    onboarded = true;
    if (drive && !driveMode) {
      toggleDrive();
      return;
    }
    notifyListeners();
  }

  void restartOnboarding() {
    onboarded = false;
    notifyListeners();
  }

  final Set<String> saved = {};
  final List<SentItem> sent = [];
  final List<String> history = [];

  /// Alle Fragen mit Antworten, durchsuchbar, liegt verschlüsselt auf dem Handy.
  final QuestionLog log = QuestionLog();
  String? _askedText;
  List<String> _askedTopics = const [];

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
    final saved = await store.load();
    if (saved != null) _restore(saved);
    await server.check();
    notifyListeners();
    // In Tests kein Dauertimer.
    if (!Platform.environment.containsKey('FLUTTER_TEST')) {
      _syncTimer ??= Timer.periodic(const Duration(seconds: 4), (_) => _syncTick());
      unawaited(_syncTick());
    }
  }

  // ---------------- Lokal speichern und per Kabel abgleichen ----------------

  @override
  void notifyListeners() {
    super.notifyListeners();
    if (session != null) store.save(snapshot());
  }

  /// Alles, was die App sich merkt und mit dem PC austauscht.
  Map<String, Object?> snapshot() => {
        'version': 1,
        'ansicht': detail.name,
        'eingerichtet': onboarded,
        'grosse_schrift': bigText,
        'gemerkt': saved.toList(),
        'verteilt': [
          for (final e in sent)
            {'teil': e.item.part.title, 'person': e.item.person.key, 'ausschreibung': e.tender, 'zeit': e.time.toIso8601String()},
        ],
        'verlauf': history,
        'fragen': log.toJson(),
        'angebot': {
          'ausschreibung': offer.tenderId,
          'posten': {for (final i in offer.items) i.id: {'status': i.status.name, 'notiz': i.note}},
          'bieterfragen': offer.questions,
          'marge': offer.calc.marginPct,
        },
        'zuletzt_synchronisiert': sync.lastSync?.toIso8601String(),
        'pc_paket': _pcPaket,
        'pc_geprueft': pcChecked,
      };

  static const _allParts = [Parts.liability, Parts.lot2, Parts.lot1, Parts.prices, Parts.safety, Parts.schedule];

  void _restore(Map<String, dynamic> d) {
    try {
      detail = Detail.values.firstWhere((x) => x.name == d['ansicht'], orElse: () => Detail.easy);
      onboarded = d['eingerichtet'] == true;
      bigText = d['grosse_schrift'] == true;
      saved
        ..clear()
        ..addAll([for (final x in (d['gemerkt'] as List? ?? const [])) '$x']);
      sent.clear();
      for (final e in (d['verteilt'] as List? ?? const [])) {
        final m = e as Map<String, dynamic>;
        final part = _allParts.where((p) => p.title == m['teil']).firstOrNull;
        if (part == null) continue;
        sent.add(SentItem(RouteItem(personByKey('${m['person']}'), part), '${m['ausschreibung']}',
            DateTime.tryParse('${m['zeit']}') ?? DateTime.now()));
      }
      history
        ..clear()
        ..addAll([for (final x in (d['verlauf'] as List? ?? const [])) '$x']);
      log.load(d['fragen']);
      pcChecked = [for (final x in (d['pc_geprueft'] as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
      _usePcPaket(d['pc_paket'] as Map<String, dynamic>?, announce: false);
      _applyOffer(d['angebot'] as Map<String, dynamic>?);
      sync.lastSync = DateTime.tryParse('${d['zuletzt_synchronisiert']}');
    } catch (_) {}
  }

  void _applyOffer(Map<String, dynamic>? a) {
    if (a == null) return;
    final posten = a['posten'] as Map<String, dynamic>? ?? const {};
    for (final i in offer.items) {
      final p = posten[i.id] as Map<String, dynamic>?;
      if (p == null) continue;
      i.status = ItemStatus.values.where((v) => v.name == p['status']).firstOrNull ?? i.status;
      if (p['notiz'] is String) i.note = p['notiz'] as String;
    }
    if (a['bieterfragen'] is List) {
      offer.questions
        ..clear()
        ..addAll([for (final q in a['bieterfragen'] as List) '$q']);
    }
    if (a['marge'] is num) offer.calc.marginPct = (a['marge'] as num).toDouble();
  }

  Future<void> _syncTick() async {
    if (sync.syncing) return;
    final ok = await sync.hello();
    final was = sync.connected;
    sync.connected = ok;
    if (server.available != ok) {
      server.available = ok;
      notifyListeners();
    }
    if (!ok) {
      if (was) notifyListeners();
      return;
    }
    final stale = sync.lastSync == null || DateTime.now().difference(sync.lastSync!) > const Duration(minutes: 1);
    final newPackage = sync.pcPackageSig.isNotEmpty && sync.pcPackageSig != _appliedPcSig;
    if (session != null && (!was || stale || newPackage)) {
      await syncNow(quiet: was && !newPackage);
      _appliedPcSig = sync.pcPackageSig;
    }
  }

  /// Gleicht sofort mit dem PC ab. Geht nur, wenn das Kabel steckt.
  Future<void> syncNow({bool quiet = false}) async {
    if (sync.syncing || session == null) return;
    sync.syncing = true;
    notifyListeners();
    try {
      final r = await sync.exchange({...snapshot(), 'geraet': 'Handy von ${session!.name}'});
      // Was am PC geändert wurde (zum Beispiel Status im Büro), kommt aufs Handy.
      _applyOffer(r['angebot'] as Map<String, dynamic>?);
      _applyPrototyp(r['prototyp'] as Map<String, dynamic>?);
      sync.lastSync = DateTime.now();
      if (!quiet) _toasts.add('Per USB mit ${sync.pcName} synchronisiert.');
    } catch (_) {
      if (!quiet) _toasts.add('Abgleich fehlgeschlagen. Steckt das Kabel?');
    } finally {
      sync.syncing = false;
      notifyListeners();
    }
  }

  /// Gescreente Ausschreibungen aus der keyspot Software auf dem PC.
  void _applyPrototyp(Map<String, dynamic>? p) {
    if (p == null) return;
    pcSoftwareActive = p['aktiv'] == true;
    pcScreening = '${p['screening'] ?? ''}';
    pcChecked = [for (final x in (p['gepruefte_pakete'] as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
    _usePcPaket(p['paket'] as Map<String, dynamic>?);
  }

  void _usePcPaket(Map<String, dynamic>? raw, {bool announce = true}) {
    if (raw == null) return;
    final pkg = PcPackage.fromPc(raw);
    if (pkg == null) return;
    final isNew = jsonEncodeSafe(raw) != jsonEncodeSafe(_pcPaket);
    _pcPaket = raw;
    package = pkg;
    qaMemory.clear();
    if (announce && isNew) _toasts.add('Vom PC geholt: ${pkg.name}. Frag mich einfach dazu.');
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
    recordStatus = 'Mikrofon wird bereit ...';
    notifyListeners();
    await voice.micReady();
    if (!_recording) return;
    recordStatus = 'Aufnahme läuft, 0 s';
    _recTimer?.cancel();
    _recTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final sec = recorder.elapsed.inSeconds;
      recordStatus = recorder.micSilent && sec >= 2
          ? 'Aufnahme läuft, $sec s. Vom Mikrofon kommt noch nichts an.'
          : 'Aufnahme läuft, $sec s. Tippe auf Fertig, wenn du fertig bist.';
      notifyListeners();
    });
    try {
      await recorder.start();
    } catch (e) {
      _recTimer?.cancel();
      recordStatus = '';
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
    _recTimer?.cancel();
    final secs = recorder.elapsed.inMilliseconds / 1000;
    final silent = recorder.micSilent;
    final file = await recorder.stop();
    if (file == null || silent) {
      recordStatus = silent
          ? 'Vom Mikrofon kam nichts an. Ist am PC das richtige Mikrofon eingestellt?'
          : 'Nichts aufgenommen. Nochmal tippen und sprechen.';
      notifyListeners();
      return;
    }
    thinking = true;
    recordStatus = 'Aufnahme gespeichert (${secs.toStringAsFixed(1).replaceAll('.', ',')} s). keyspot hört sie sich an ...';
    heard = '';
    notifyListeners();
    try {
      final r = await server.sendVoice(file, hasPending: pending != null, hasCards: cards != null);
      thinking = false;
      if (r.text.isEmpty) {
        heard = '';
        recordStatus = r.zeroShare > 0.5
            ? 'Das Mikrofon des Emulators hat ausgesetzt, es kam nur Stille an. Bitte einfach nochmal tippen.'
            : 'keyspot hat keine Worte erkannt. Bitte nochmal, etwas näher ans Mikrofon.';
        notifyListeners();
        return;
      }
      recordStatus = 'keyspot hat dich verstanden.';
      _applyServer(r);
    } catch (e) {
      thinking = false;
      heard = '';
      recordStatus = 'Sprachserver auf dem PC nicht erreichbar.';
      server.available = false;
      notifyListeners();
      _toasts.add('Sprachserver auf dem PC nicht erreichbar. Läuft er?');
    }
  }

  void _applyServer(ServerReply r) {
    if (_tryOffer(r.text)) return;
    _remember(r.text);
    final reply = fromServer(
      intent: r.intent,
      text: r.text,
      industry: r.industry,
      region: r.region,
      answer: r.answer,
      tenderIds: r.tenderIds,
      hasPending: pending != null,
      hasCards: cards != null,
    );
    _apply(reply);
  }

  void _remember(String text) {
    heard = text;
    _askedText = text;
    _askedTopics = const [];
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

  // ---------------- Weckwort ----------------

  Future<void> setWakeWord(bool on) async {
    if (on && !server.available) await server.check();
    if (on && !server.available) {
      _toasts.add('Das Weckwort braucht den Sprachserver auf dem PC.');
      return;
    }
    if (on && !await recorder.hasPermission()) {
      _toasts.add('Mikrofon ist nicht erlaubt. Bitte in den Einstellungen freigeben.');
      return;
    }
    wakeWord = on;
    recordStatus = on ? 'Weckwort an. Sag „keyspot“ und dann, was du brauchst.' : '';
    notifyListeners();
    if (on) {
      _wakeLoop();
    } else {
      await recorder.cancelSegment();
    }
  }

  Future<void> _wakeLoop() async {
    if (_wakeRunning) return;
    _wakeRunning = true;
    try {
      while (wakeWord && session != null) {
        // Nicht lauschen, solange die App selbst spricht oder schon zuhört.
        if (conversation || listening || thinking || _recording || voice.speaking) {
          await Future<void>.delayed(const Duration(milliseconds: 400));
          continue;
        }
        await voice.micReady();
        if (!wakeWord || conversation || listening || thinking || _recording || voice.speaking) continue;
        File? part;
        final spokeBefore = voice.speakCount;
        try {
          part = await recorder.segment();
        } catch (_) {
          await Future<void>.delayed(const Duration(seconds: 1));
          continue;
        }
        // Hat die App währenddessen selbst vorgelesen, ist das ihre eigene Stimme.
        if (!wakeWord || part == null || voice.speakCount != spokeBefore || voice.speaking) {
          _deleteQuietly(part);
          continue;
        }
        try {
          final r = await server.wake(part, hasPending: pending != null, hasCards: cards != null);
          if (!r.wake) continue;
          if (r.text.isEmpty) {
            // Nur „keyspot“ gesagt: kurz antworten und dann richtig zuhören.
            // Kein „Ja?“ vorlesen: direkt danach liefert das Mikrofon nur Stille.
            HapticFeedback.mediumImpact();
            await startConversation();
          } else {
            _applyServer(r);
            // Dem Vorlesen Zeit geben anzufangen, dann geht das Gespräch weiter.
            await Future<void>.delayed(const Duration(milliseconds: 800));
            await startConversation();
          }
        } catch (_) {
          await server.check();
          if (!server.available) {
            wakeWord = false;
            recordStatus = 'Weckwort aus: Sprachserver auf dem PC nicht erreichbar.';
            notifyListeners();
          }
        } finally {
          _deleteQuietly(part);
        }
      }
    } finally {
      _wakeRunning = false;
    }
  }

  /// Startet den Gesprächsmodus: zuhören, Stück für Stück bearbeiten,
  /// weiter zuhören, bis „tschüss“ oder „ich bin fertig“ kommt.
  Future<void> startConversation() async {
    if (conversation || session == null) return;
    if (!server.available) await server.check();
    if (!server.available) {
      _toasts.add('Der Gesprächsmodus braucht den Sprachserver auf dem PC.');
      return;
    }
    if (recorder.inSegment) await recorder.cancelSegment();
    if (_recording || listening) return;
    HapticFeedback.mediumImpact();
    conversation = true;
    _convBuffer = '';
    heard = '';
    recordStatus = 'Gespräch läuft. „Danke“ schließt einen Auftrag ab, „tschüss“ beendet.';
    notifyListeners();
    unawaited(_conversationLoop(++_convToken));
  }

  /// Beendet das Gespräch, auf Wunsch mit Verabschiedung.
  Future<void> endConversation({bool sayBye = false}) async {
    if (!conversation) return;
    conversation = false;
    _convToken++;
    _convBuffer = '';
    qaMemory.clear();
    await recorder.cancelSegment();
    recordStatus = sayBye ? 'Gespräch beendet. Bis später!' : 'Gespräch beendet.';
    notifyListeners();
    if (sayBye) {
      HapticFeedback.lightImpact();
      await voice.speak('Gern geschehen. Bis später!');
    }
  }

  Future<void> _conversationLoop(int token) async {
    bool alive() => conversation && token == _convToken && session != null;
    while (alive()) {
      // Während keyspot selbst vorliest, hört es nicht zu: sonst hört es sich selbst.
      if (voice.speaking || _recording || listening) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        continue;
      }
      await voice.micReady(gap: const Duration(milliseconds: 900));
      if (!alive() || voice.speaking) continue;
      final spokeBefore = voice.speakCount;
      File? part;
      try {
        part = await recorder.segment();
      } catch (_) {
        await Future<void>.delayed(const Duration(seconds: 1));
        continue;
      }
      if (!alive() || voice.speakCount != spokeBefore || voice.speaking) {
        _deleteQuietly(part);
        continue;
      }
      if (part == null) {
        // Länger still: einen angefangenen Auftrag trotzdem bearbeiten.
        if (_convBuffer.isNotEmpty) _convChain = _convChain.then((_) => _convFlush(token));
        continue;
      }
      final file = part;
      // Nicht warten: während dieser Abschnitt erkannt und bearbeitet wird,
      // nimmt die Schleife schon den nächsten auf.
      _convChain = _convChain.then((_) => _convPiece(file, token));
    }
  }

  Future<void> _convPiece(File f, int token) async {
    try {
      if (token != _convToken) return;
      recordStatus = 'Ich höre weiter zu und arbeite schon daran …';
      notifyListeners();
      final text = await server.transcribe(f);
      if (token != _convToken || isNoise(text)) return;
      _convBuffer = '$_convBuffer $text'.trim();
      heard = _convBuffer;
      notifyListeners();
      final turn = readPiece(_convBuffer);
      if (turn.goodbye) {
        _convBuffer = '';
        if (turn.command.isNotEmpty) await _convRun(turn.command);
        await endConversation(sayBye: true);
        return;
      }
      // Fertig ist ein Auftrag mit Schlusswort oder wenn gerade niemand spricht.
      if (turn.complete || !recorder.heardSpeech) {
        _convBuffer = '';
        if (turn.command.isEmpty) {
          recordStatus = 'Gern. Ich höre weiter zu.';
          notifyListeners();
          return;
        }
        await _convRun(turn.command);
      }
    } catch (_) {
      await server.check();
      if (!server.available) {
        await endConversation();
        recordStatus = 'Gespräch beendet: Sprachserver auf dem PC nicht erreichbar.';
        notifyListeners();
      }
    } finally {
      _deleteQuietly(f);
    }
  }

  Future<void> _convFlush(int token) async {
    if (token != _convToken || _convBuffer.isEmpty) return;
    final turn = readPiece(_convBuffer);
    _convBuffer = '';
    if (turn.command.isNotEmpty) await _convRun(turn.command);
  }

  Future<void> _convRun(String command) async {
    await handle(command);
    if (conversation) {
      recordStatus = 'Gespräch läuft. Sag den nächsten Auftrag oder „tschüss“.';
      notifyListeners();
    }
  }

  void _deleteQuietly(File? f) {
    try {
      if (f != null && f.existsSync()) f.deleteSync();
    } catch (_) {}
  }

  /// Meldet ab und vergisst alles aus dieser Sitzung.
  Future<void> signOut() async {
    wakeWord = false;
    conversation = false;
    _convToken++;
    await recorder.cancelSegment();
    _simTimer?.cancel();
    if (listening && !simulated) await voice.stopListening();
    await stopSpeaking();
    session = null;
    signInError = null;
    onboarded = false;
    detail = Detail.easy;
    tab = 0;
    driveMode = false;
    recorder.threshold = Recorder.speechDb;
    listening = false;
    heard = '';
    cards = null;
    pending = null;
    saved.clear();
    sent.clear();
    history.clear();
    log.entries.clear();
    _pcPaket = null;
    package = Package.nordheide();
    pcChecked = const [];
    trainingHeard = '';
    trainingResult = null;
    notifyListeners();
    // Abmelden löscht die verschlüsselte Datei und ihren Schlüssel.
    await store.wipe();
  }

  void setTab(int i) {
    tab = i;
    notifyListeners();
  }

  void toggleDrive() {
    driveMode = !driveMode;
    recorder.threshold = driveMode ? Recorder.driveSpeechDb : Recorder.speechDb;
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
    if (conversation) {
      await endConversation();
      return;
    }
    if (thinking) return;
    if (recorder.inSegment) await recorder.cancelSegment();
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
  /// Angebotsthemen versteht die App selbst, schnell und ohne Server.
  bool _tryOffer(String text) {
    if (_tryPackage(text)) return true;
    final r = offerCommand(text, offer);
    if (r == null) return false;
    _remember(text);
    pending = null;
    _showCards(r.cards);
    return true;
  }

  /// Fragen zum Paket beantwortet die App selbst aus den Rahmendaten, mit Fundstelle.
  bool _tryPackage(String text) {
    if (offerCommand(text, Offer.nordheide()) != null) return false;
    final r = packageQuestion(text, package, qaMemory);
    if (r == null) return false;
    _remember(text);
    _askedTopics = r.topics;
    pending = null;
    _showCards(r.cards, followUps: r.followUps);
    return true;
  }

  /// Posten im Angebot per Tipp weiterschalten: offen, in Arbeit, fertig.
  void cycleItem(OfferItem item) {
    item.status = switch (item.status) {
      ItemStatus.offen => ItemStatus.inArbeit,
      ItemStatus.inArbeit || ItemStatus.kritisch => ItemStatus.fertig,
      ItemStatus.fertig => ItemStatus.offen,
    };
    notifyListeners();
  }

  void setItemStatus(OfferItem item, ItemStatus st) {
    if (item.status == st) return;
    item.status = st;
    toast('${item.title}: jetzt ${st.label}');
    notifyListeners();
  }

  /// Freigabe und Abgabe sind im Prototyp nur simuliert.
  bool released = false;
  bool submitted = false;

  void release() {
    released = true;
    final a = offer.items.where((i) => i.id == 'approval');
    if (a.isNotEmpty) a.first.status = ItemStatus.fertig;
    toast('Freigabe erteilt. Im Prototyp nur simuliert.');
    notifyListeners();
  }

  void submit() {
    submitted = true;
    final a = offer.items.where((i) => i.id == 'submit');
    if (a.isNotEmpty) a.first.status = ItemStatus.fertig;
    toast('Abgabe simuliert. Es wurde nichts hochgeladen.');
    notifyListeners();
  }

  void setMargin(double v) {
    offer.calc.marginPct = v;
    notifyListeners();
  }

  Future<void> handle(String text) async {
    if (_tryOffer(text)) return;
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
        _logAnswer(plan.spoken, 'Verteilplan');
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

  void _showCards(List<InfoCard> list, {List<String> followUps = const []}) {
    this.followUps = followUps;
    if (list.isNotEmpty) {
      final c = list.first;
      _logAnswer([c.big, ?c.small].join('. '), c.source ?? '');
    }
    cards = list;
    cardIndex = 0;
    tab = 0;
    notifyListeners();
    readFrom(0);
  }

  static String jsonEncodeSafe(Object? o) {
    try {
      return jsonEncode(o);
    } catch (_) {
      return '';
    }
  }

  void _logAnswer(String answer, String source) {
    final q = _askedText;
    if (q == null || q.trim().isEmpty) return;
    _askedText = null;
    log.add(Asked(
      question: q.trim(),
      answer: answer,
      source: source,
      time: DateTime.now(),
      meaning: QuestionLog.meaningOf(q, topics: _askedTopics),
    ));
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

  /// Verteilplan für genau diese Ausschreibung, die Rollen Weiche schlägt
  /// Recht, Technik und Kalkulation vor. Bestätigt wird wie beim Sprechen.
  void distributeTender(String id) {
    final t = tenderById(id);
    if (t == null) return;
    final plan = DistributionPlan(
      tender: shortTitle(t),
      suggested: true,
      items: [for (final k in ['recht', 'technik', 'kalk']) RouteItem(personByKey(k), personByKey(k).defaultPart)],
    );
    _logAnswer(plan.spoken, 'Verteilplan');
    pending = plan;
    cards = null;
    tab = 0;
    notifyListeners();
    _say(plan.spoken);
  }

  static String shortTitle(Tender t) => t.title.split(',').first;

  bool isDistributed(Tender t) => sent.any((e) => e.tender == shortTitle(t));

  /// Wie weit eine Ausschreibung ist. Jede zählt in ihrer höchsten Stufe.
  TenderStage stageOf(Tender t) {
    if (t.id == offer.tenderId) return TenderStage.angebot;
    if (isDistributed(t)) return TenderStage.verteilt;
    if (saved.contains(t.id)) return TenderStage.gemerkt;
    if (t.score >= TenderStage.passendAb) return TenderStage.passend;
    return TenderStage.gefunden;
  }

  /// Ausschreibungen, die mindestens bis zu dieser Stufe gekommen sind.
  List<Tender> reached(TenderStage st) => [for (final t in allTenders) if (stageOf(t).index >= st.index) t];

  void toggleSaved(String id) {
    saved.contains(id) ? saved.remove(id) : saved.add(id);
    notifyListeners();
  }

  void clearSent() {
    sent.clear();
    notifyListeners();
  }

  /// Rückgängig nach „Liste leeren“.
  void restoreSent(List<SentItem> items) {
    sent
      ..clear()
      ..addAll(items);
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
    _syncTimer?.cancel();
    _simTimer?.cancel();
    _recTimer?.cancel();
    recorder.dispose();
    _toasts.close();
    super.dispose();
  }
}
