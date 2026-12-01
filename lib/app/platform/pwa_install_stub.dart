import 'package:flutter/foundation.dart';

/// Non-web stub for PWA install availability (controllable in tests).
class PwaInstallBridge {
  PwaInstallBridge({bool canInstall = false}) : _canInstall = ValueNotifier<bool>(canInstall);

  final ValueNotifier<bool> _canInstall;
  int promptCount = 0;

  ValueListenable<bool> get canInstall => _canInstall;

  Future<bool> promptInstall() async {
    promptCount++;
    if (!_canInstall.value) return false;
    _canInstall.value = false;
    return true;
  }

  void dispose() => _canInstall.dispose();
}

PwaInstallBridge createPwaInstallBridge() => PwaInstallBridge();
