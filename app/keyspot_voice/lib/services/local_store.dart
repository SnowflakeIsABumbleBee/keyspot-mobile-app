import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

/// Verschlüsselte Ablage auf dem Handy.
///
/// Die Daten liegen als eine Datei im privaten App Ordner, verschlüsselt mit
/// AES 256 GCM. Der Schlüssel liegt im Android Keystore (über
/// flutter_secure_storage) und verlässt das Gerät nie. Ohne Schlüssel ist die
/// Datei wertlos, auch wenn jemand sie kopiert.
class LocalStore {
  LocalStore({FlutterSecureStorage? keys}) : _keys = keys ?? const FlutterSecureStorage();

  static const _keyName = 'keyspot_daten_schluessel';
  final FlutterSecureStorage _keys;
  final _aes = AesGcm.with256bits();

  /// In Tests gibt es keinen Keystore, dort bleibt die Ablage aus.
  bool enabled = !Platform.environment.containsKey('FLUTTER_TEST');
  String? _last;
  Future<void> _queue = Future.value();

  Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/keyspot_daten.enc');
  }

  Future<SecretKey> _key() async {
    var b64 = await _keys.read(key: _keyName);
    if (b64 == null) {
      final fresh = await _aes.newSecretKey();
      b64 = base64Encode(await fresh.extractBytes());
      await _keys.write(key: _keyName, value: b64);
    }
    return SecretKey(base64Decode(b64));
  }

  Future<Map<String, dynamic>?> load() async {
    if (!enabled) return null;
    try {
      final f = await _file();
      if (!f.existsSync()) return null;
      final box = SecretBox.fromConcatenation(f.readAsBytesSync(), nonceLength: 12, macLength: 16);
      final clear = await _aes.decrypt(box, secretKey: await _key());
      final data = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
      _last = jsonEncode(data);
      return data;
    } catch (_) {
      return null;
    }
  }

  /// Speichert nur, wenn sich etwas geändert hat. Schreibvorgänge laufen
  /// nacheinander, damit sich nichts überholt.
  void save(Map<String, Object?> data) {
    if (!enabled) return;
    final s = jsonEncode(data);
    if (s == _last) return;
    _last = s;
    _queue = _queue.then((_) => _write(s));
  }

  Future<void> _write(String s) async {
    try {
      final box = await _aes.encrypt(utf8.encode(s), secretKey: await _key());
      final f = await _file();
      final tmp = File('${f.path}.tmp');
      tmp.writeAsBytesSync(box.concatenation(), flush: true);
      tmp.renameSync(f.path);
    } catch (_) {
      enabled = false;
    }
  }

  /// Löscht Datei und Schlüssel, zum Beispiel beim Abmelden.
  Future<void> wipe() async {
    _last = null;
    if (!enabled) return;
    try {
      await _queue;
      final f = await _file();
      if (f.existsSync()) f.deleteSync();
      await _keys.delete(key: _keyName);
    } catch (_) {}
  }
}
