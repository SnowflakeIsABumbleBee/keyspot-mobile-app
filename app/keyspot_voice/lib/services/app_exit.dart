import 'dart:ui' show AppExitType;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Schließt die App nach dem Abmelden, wo das Betriebssystem es erlaubt.
///
/// Android: zurück zum Startbildschirm des Handys.
/// Windows, macOS, Linux: Fenster schließen.
/// iPhone und Browser: Apps dürfen sich dort nicht selbst beenden (Apple lehnt
/// das im Store ab), deshalb bleibt dort der Login stehen.
/// Gibt true zurück, wenn die App geschlossen wird.
Future<bool> closeAppAfterSignOut() async {
  if (kIsWeb) return false;
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
      await SystemNavigator.pop();
      return true;
    case TargetPlatform.windows:
    case TargetPlatform.macOS:
    case TargetPlatform.linux:
      await ServicesBinding.instance.exitApplication(AppExitType.required);
      return true;
    case TargetPlatform.iOS:
    case TargetPlatform.fuchsia:
      return false;
  }
}

/// Ob die App sich auf diesem Gerät beim Abmelden selbst schließt.
bool get closesOnSignOut =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux);
