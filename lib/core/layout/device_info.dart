import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../config/app_config.dart';

/// Informazioni sul dispositivo raccolte all'avvio.
class DeviceInfo {
  const DeviceInfo({required this.isTv});

  final bool isTv;

  static const _channel = MethodChannel('sportiva/device');

  /// Su Android chiede al sistema (UiModeManager) se è una TV / Google TV.
  static Future<DeviceInfo> detect() async {
    if (AppConfig.forceTv) return const DeviceInfo(isTv: true);
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const DeviceInfo(isTv: false);
    }
    try {
      final isTv = await _channel.invokeMethod<bool>('isTv') ?? false;
      return DeviceInfo(isTv: isTv);
    } catch (_) {
      return const DeviceInfo(isTv: false);
    }
  }
}
