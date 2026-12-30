import 'dart:async';
import 'package:flutter/services.dart';

/// Typed platform channel bridge communicating with Android Kotlin native modules.
/// Safely no-ops on non-Android/test environments without throwing.
class T02Bridge {
  static const MethodChannel _methods =
      MethodChannel('com.inkax.t02studio/methods');
  static const EventChannel _events =
      EventChannel('com.inkax.t02studio/events');

  Stream<Map<Object?, Object?>> get events {
    try {
      return _events
          .receiveBroadcastStream()
          .where((e) => e is Map<Object?, Object?>)
          .cast<Map<Object?, Object?>>();
    } catch (_) {
      return const Stream.empty();
    }
  }

  Future<T?> _invoke<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _methods.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<Map<Object?, Object?>?> getSnapshot() => _invoke('getSnapshot');
  Future<Map<Object?, Object?>?> getAudioStatus() => _invoke('getAudioStatus');
  Future<String?> getAppState() => _invoke<String>('getAppState');
  Future<void> saveAppState(String json) =>
      _invoke('saveAppState', {'json': json});
  Future<String?> getUsageSessions() => _invoke<String>('getUsageSessions');
  Future<void> clearUsageSessions() => _invoke('clearUsageSessions');
  Future<void> setAlias(String alias) => _invoke('setAlias', {'alias': alias});
  Future<void> setTargetMac(String mac) =>
      _invoke('setTargetMac', {'mac': mac});
  Future<Map<Object?, Object?>?> requestPermissions() =>
      _invoke('requestPermissions');
  Future<void> openOverlaySettings() => _invoke('openOverlaySettings');
  Future<bool> isIgnoringBatteryOptimizations() async =>
      (await _invoke<bool>('isIgnoringBatteryOptimizations')) ?? false;
  Future<void> requestIgnoreBatteryOptimizations() =>
      _invoke('requestIgnoreBatteryOptimizations');
  Future<void> openBluetoothSettings() => _invoke('openBluetoothSettings');
  Future<void> setMonitorEnabled(bool enabled) =>
      _invoke('setMonitorEnabled', {'enabled': enabled});
  Future<void> showPopup({required bool demo, String? alias}) =>
      _invoke('showPopup', {'demo': demo, 'alias': alias});
  Future<bool> pinWidget() async => (await _invoke<bool>('pinWidget')) ?? false;
  Future<Map<Object?, Object?>?> updateAudio(Map<String, Object?> args) =>
      _invoke('updateAudio', args);
  Future<Map<Object?, Object?>?> reattachAudio() => _invoke('reattachAudio');
  Future<void> playTone({
    required String mode,
    bool safeRamp = true,
    bool maxVolume = false,
  }) =>
      _invoke('playTone', {
        'mode': mode,
        'safeRamp': safeRamp,
        'maxVolume': maxVolume,
      });
  Future<void> stopTone() => _invoke('stopTone');
  Future<Map<Object?, Object?>?> setVolumePercent(int percent) =>
      _invoke('setVolumePercent', {'percent': percent});
  Future<Map<Object?, Object?>?> sendMediaCommand(String command) =>
      _invoke('sendMediaCommand', {'command': command});
  Future<bool> startBleScan({int durationMs = 20000}) async =>
      (await _invoke<bool>('startBleScan', {'durationMs': durationMs})) ?? false;
  Future<void> stopBleScan() => _invoke('stopBleScan');
  Future<void> inspectGatt(String address) =>
      _invoke('inspectGatt', {'address': address});
  Future<void> closeGatt() => _invoke('closeGatt');
  Future<Map<Object?, Object?>?> captureLastLocation() =>
      _invoke('captureLastLocation');
  Future<bool> openInMaps(double lat, double lon, String label) async =>
      (await _invoke<bool>(
        'openInMaps',
        {'lat': lat, 'lon': lon, 'label': label},
      )) ??
      false;
  Future<Map<Object?, Object?>?> getDeviceInfo() => _invoke('getDeviceInfo');
}
