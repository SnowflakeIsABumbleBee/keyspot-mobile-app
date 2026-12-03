import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config.dart';

/// Datenaustausch nur per USB Kabel mit dem PC, auf dem keyspot läuft.
///
/// Die App spricht 127.0.0.1 an, also das Handy selbst. Erst wenn das Kabel
/// steckt, leitet der PC per `adb reverse` diese Adresse auf seinen eigenen
/// keyspot Dienst um. Ohne Kabel gibt es keine Gegenstelle: kein WLAN, kein
/// Internet, keine Cloud.
class UsbSync {
  UsbSync({String? baseUrl}) : baseUrl = baseUrl ?? AppConfig.serverUrl;

  final String baseUrl;

  /// true, solange das Kabel steckt und der keyspot PC antwortet.
  bool connected = false;
  bool syncing = false;
  DateTime? lastSync;
  String pcName = '';

  /// Kennung des gescreenten Pakets in der keyspot Software. Ändert sie sich,
  /// holt die App sofort den neuen Stand.
  String pcPackageSig = '';

  Future<bool> hello() async {
    try {
      final r = await http.get(Uri.parse('$baseUrl/sync/hello')).timeout(const Duration(milliseconds: 1500));
      if (r.statusCode != 200) return false;
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      pcName = (j['pc'] ?? 'keyspot PC') as String;
      pcPackageSig = '${j['paket_sig'] ?? ''}';
      return j['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Schickt den Stand des Handys und bekommt den Stand des PCs zurück.
  Future<Map<String, dynamic>> exchange(Map<String, Object?> phone) async {
    final r = await http
        .post(
          Uri.parse('$baseUrl/sync'),
          headers: {'Content-Type': 'application/json; charset=utf-8'},
          body: jsonEncode(phone),
        )
        .timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) throw HttpException('Sync ${r.statusCode}');
    return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
  }
}
