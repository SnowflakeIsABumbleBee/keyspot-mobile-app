import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../data/demo_data.dart';

/// Antwort des lokalen Sprachservers (Whisper und Gemma auf dem PC).
class ServerReply {
  const ServerReply({
    required this.text,
    required this.intent,
    this.industry,
    this.region,
    this.answer = '',
    this.file,
    this.wake = false,
    this.zeroShare = 0,
    this.peakDb = 0,
    this.tenderIds = const [],
  });

  factory ServerReply.fromJson(Map<String, dynamic> j) => ServerReply(
        text: (j['text'] ?? '') as String,
        intent: (j['intent'] ?? 'unknown') as String,
        industry: j['industry'] as String?,
        region: j['region'] as String?,
        answer: (j['answer'] ?? '') as String,
        file: j['file'] as String?,
        wake: j['wake'] == true,
        zeroShare: ((j['audio'] as Map?)?['zero_share'] as num?)?.toDouble() ?? 0,
        peakDb: ((j['audio'] as Map?)?['peak_db'] as num?)?.toDouble() ?? 0,
        tenderIds: [for (final x in (j['tender_ids'] as List? ?? const [])) '$x'],
      );

  /// Ausschreibungen, die der Assistent zur Frage passend fand.
  final List<String> tenderIds;

  /// Anteil digitaler Stille in der Aufnahme (Mikrofon Aussetzer), 0 bis 1.
  final double zeroShare;

  /// Lautester Wert der Aufnahme in dBFS.
  final double peakDb;

  /// Nur beim Weckwort: true, wenn der Satz mit „keyspot“ begann.
  final bool wake;

  /// Was erkannt wurde.
  final String text;

  /// tenders, deadlines, briefing, penalty, distribute, confirm, cancel,
  /// next, previous, save, help, smalltalk oder unknown.
  final String intent;
  final String? industry;
  final String? region;

  /// Kurzer Satz von Gemma zum Vorlesen.
  final String answer;

  /// Name der Aufnahme im Aufnahmeordner auf dem PC.
  final String? file;
}

/// Spricht mit dem Sprachserver auf dem PC (siehe server/ im Repo).
class VoiceServer {
  VoiceServer({String? baseUrl}) : baseUrl = baseUrl ?? AppConfig.serverUrl;

  final String baseUrl;
  bool available = false;

  Future<bool> check() async {
    try {
      final r = await http.get(Uri.parse('$baseUrl/health')).timeout(const Duration(seconds: 3));
      available = r.statusCode == 200;
    } catch (_) {
      available = false;
    }
    return available;
  }

  Future<ServerReply> sendVoice(File wav, {bool hasPending = false, bool hasCards = false}) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/voice'))
      ..fields['hasPending'] = '$hasPending'
      ..fields['hasCards'] = '$hasCards'
      ..fields['context'] = jsonEncode(botContext())
      ..files.add(await http.MultipartFile.fromPath('audio', wav.path, filename: 'aufnahme.wav'));
    final res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 90)));
    if (res.statusCode != 200) throw HttpException('Server ${res.statusCode}');
    return ServerReply.fromJson(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
  }

  /// Weckwort Prüfung für einen kurzen Abschnitt. Der Server verwirft
  /// Abschnitte ohne „keyspot“ sofort.
  Future<ServerReply> wake(File wav, {bool hasPending = false, bool hasCards = false}) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/wake'))
      ..fields['hasPending'] = '$hasPending'
      ..fields['hasCards'] = '$hasCards'
      ..fields['context'] = jsonEncode(botContext())
      ..files.add(await http.MultipartFile.fromPath('audio', wav.path, filename: 'abschnitt.wav'));
    final res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 60)));
    if (res.statusCode != 200) throw HttpException('Server ${res.statusCode}');
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return j['wake'] == true ? ServerReply.fromJson(j) : const ServerReply(text: '', intent: 'none');
  }

  /// Gesprächsmodus: nur der erkannte Text eines Abschnitts.
  Future<String> transcribe(File wav) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/transcribe'))
      ..files.add(await http.MultipartFile.fromPath('audio', wav.path, filename: 'gespraech.wav'));
    final res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 60)));
    if (res.statusCode != 200) throw HttpException('Server ${res.statusCode}');
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    return (j['text'] ?? '') as String;
  }

  Future<ServerReply> understand(String text, {bool hasPending = false, bool hasCards = false}) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/intent'),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode({'text': text, 'hasPending': hasPending, 'hasCards': hasCards, 'context': botContext()}),
        )
        .timeout(const Duration(seconds: 60));
    if (res.statusCode != 200) throw HttpException('Server ${res.statusCode}');
    return ServerReply.fromJson(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
  }
}
