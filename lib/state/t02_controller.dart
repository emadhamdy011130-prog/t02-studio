import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:t02_studio/models/t02_models.dart';
import 'package:t02_studio/services/t02_bridge.dart';

/// Central application controller uniting native Bluetooth/BLE/Audio telemetry,
/// persistent settings, custom EQ presets, RSSI radar history, and demo preview mode.
class T02Controller extends ChangeNotifier {
  T02Controller({T02Bridge? bridge}) : _bridge = bridge ?? T02Bridge();

  final T02Bridge _bridge;
  StreamSubscription<Map<Object?, Object?>>? _sub;

  // Navigation
  int currentTab = 0;

  // User preferences (persisted in SharedPreferences via bridge)
  String alias = 'Inkax T02';
  String targetMac = '';
  bool autoPopup = true;
  bool popupDark = true;
  bool monitorEnabled = true;
  bool disconnectAlert = true;
  int lowBatteryThreshold = 20;
  AppThemePreset themePreset = AppThemePreset.obsidian;
  AppLang lang = AppLang.ar;
  bool demoMode = false;
  bool safeRamp = true;
  bool boostPing = false;
  bool ignoringBatteryOpt = false;
  String activePresetId = 't02_signature';
  List<EqPreset> customPresets = [];

  // Live hardware telemetry
  PermissionsStatus permissions = const PermissionsStatus();
  List<PairedDeviceInfo> pairedDevices = [];
  PairedDeviceInfo? connectedDevice;
  BatterySnapshot battery = const BatterySnapshot();
  VolumeInfo volume = const VolumeInfo();
  LastLocationInfo? lastLocation;
  AudioState audio = const AudioState();
  Map<String, Object?> deviceInfo = const {};

  // BLE scanner & GATT explorer
  bool isScanning = false;
  final Map<String, BleDeviceInfo> bleDevices = {};
  AppleProximityInfo? latestApplePacket;
  String gattStatus = 'idle';
  String? gattTargetAddress;
  List<GattServiceInfo> gattServices = [];
  bool gattHasBatteryService = false;
  bool gattHasJieLiRcsp = false;
  bool gattHasAppleAap = false;
  final List<int> rssiHistory = [];

  // Active tone/ping
  String? activeToneMode;
  Timer? _toneTimer;

  // Usage sessions
  List<UsageSession> usageSessions = [];

  // Pending transient popup trigger inside Flutter UI
  bool showInAppPopup = false;

  Future<void> init() async {
    await _loadPersistedSettings();
    _sub = _bridge.events.listen(_handleNativeEvent);
    await refreshAll();
  }

  Future<void> _loadPersistedSettings() async {
    final raw = await _bridge.getAppState();
    if (raw != null && raw.isNotEmpty) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        alias = (m['alias'] as String?) ?? 'Inkax T02';
        targetMac = (m['targetMac'] as String?) ?? '';
        autoPopup = m['autoPopup'] != false;
        popupDark = m['popupDark'] != false;
        monitorEnabled = m['monitorEnabled'] != false;
        disconnectAlert = m['disconnectAlert'] != false;
        lowBatteryThreshold = (m['lowBatteryThreshold'] as num?)?.toInt() ?? 20;
        safeRamp = m['safeRamp'] != false;
        boostPing = m['boostPing'] == true;
        activePresetId = (m['activePresetId'] as String?) ?? 't02_signature';
        final themeIdx = (m['themePreset'] as num?)?.toInt() ?? 0;
        themePreset = AppThemePreset
            .values[themeIdx.clamp(0, AppThemePreset.values.length - 1)];
        lang = (m['lang'] as String?) == 'en' ? AppLang.en : AppLang.ar;
        final rawPresets = (m['customPresets'] as List<dynamic>?) ?? const [];
        customPresets = rawPresets
            .whereType<Map<String, dynamic>>()
            .map(EqPreset.fromJson)
            .toList();
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _persistSettings() async {
    final json = jsonEncode({
      'alias': alias,
      'targetMac': targetMac,
      'autoPopup': autoPopup,
      'popupDark': popupDark,
      'monitorEnabled': monitorEnabled,
      'disconnectAlert': disconnectAlert,
      'lowBatteryThreshold': lowBatteryThreshold,
      'safeRamp': safeRamp,
      'boostPing': boostPing,
      'activePresetId': activePresetId,
      'themePreset': themePreset.index,
      'lang': lang == AppLang.en ? 'en' : 'ar',
      'customPresets': customPresets.map((e) => e.toJson()).toList(),
    });
    await _bridge.saveAppState(json);
  }

  Future<void> refreshAll() async {
    final snap = await _bridge.getSnapshot();
    if (snap != null) _applySnapshot(snap);
    final a = await _bridge.getAudioStatus();
    if (a != null) audio = AudioState.fromMap(a);
    final info = await _bridge.getDeviceInfo();
    if (info != null) {
      deviceInfo = info.map((k, v) => MapEntry(k.toString(), v));
    }
    ignoringBatteryOpt = await _bridge.isIgnoringBatteryOptimizations();
    usageSessions = UsageSession.parseList(await _bridge.getUsageSessions());
    notifyListeners();
  }

  void _handleNativeEvent(Map<Object?, Object?> event) {
    final type = event['event'] as String?;
    switch (type) {
      case 'snapshot':
        _applySnapshot(event);
      case 'audio_status':
        final a = event['audio'] as Map<Object?, Object?>?;
        if (a != null) audio = AudioState.fromMap(a);
      case 'ble_scan_state':
        isScanning = event['scanning'] == true;
      case 'ble_scan_result':
        final rawDev = event['device'] as Map<Object?, Object?>?;
        if (rawDev != null) {
          final dev = BleDeviceInfo.fromMap(rawDev);
          bleDevices[dev.address] = dev;
          if (_isRadarTarget(dev)) {
            _pushRssi(dev.rssi);
          }
        }
      case 'apple_proximity':
        final pkt = event['packet'] as Map<Object?, Object?>?;
        if (pkt != null) {
          latestApplePacket = AppleProximityInfo.fromMap(pkt);
          _pushRssi(latestApplePacket!.rssi);
        }
        final bat = event['battery'] as Map<Object?, Object?>?;
        if (bat != null) battery = BatterySnapshot.fromMap(bat);
      case 'gatt_state':
        gattTargetAddress = event['address'] as String?;
        gattStatus = (event['state'] as String?) ?? 'idle';
      case 'gatt_services':
        gattTargetAddress = event['address'] as String?;
        gattStatus = 'ready';
        gattHasBatteryService = event['hasBatteryService'] == true;
        gattHasJieLiRcsp = event['hasJieLiRcsp'] == true;
        gattHasAppleAap = event['hasAppleAap'] == true;
        final rawSvcs = (event['services'] as List<Object?>?) ?? const [];
        gattServices = rawSvcs
            .whereType<Map<Object?, Object?>>()
            .map(GattServiceInfo.fromMap)
            .toList();
      case 'gatt_battery':
        final level = (event['level'] as num?)?.toInt() ?? -1;
        if (level >= 0) {
          battery = BatterySnapshot(
            primary: level,
            left: battery.left,
            right: battery.right,
            caseLevel: battery.caseLevel,
            chargingLeft: battery.chargingLeft,
            chargingRight: battery.chargingRight,
            chargingCase: battery.chargingCase,
            source: 'GATT 0x180F',
          );
        }
      case 'open_tab':
        final tab = event['tab'] as String?;
        currentTab = switch (tab) {
          'sound' => 1,
          'find' => 2,
          'scanner' => 3,
          'settings' => 4,
          _ => 0,
        };
    }
    notifyListeners();
  }

  void _applySnapshot(Map<Object?, Object?> snap) {
    permissions =
        PermissionsStatus.fromMap(snap['permissions'] as Map<Object?, Object?>?);
    final rawPaired = (snap['pairedDevices'] as List<Object?>?) ?? const [];
    pairedDevices = rawPaired
        .whereType<Map<Object?, Object?>>()
        .map(PairedDeviceInfo.fromMap)
        .toList();
    final rawConn = snap['connectedDevice'] as Map<Object?, Object?>?;
    connectedDevice =
        rawConn != null ? PairedDeviceInfo.fromMap(rawConn) : null;
    battery = BatterySnapshot.fromMap(snap['battery'] as Map<Object?, Object?>?);
    volume = VolumeInfo.fromMap(snap['volume'] as Map<Object?, Object?>?);
    final rawLoc = snap['lastLocation'] as Map<Object?, Object?>?;
    lastLocation = rawLoc != null ? LastLocationInfo.fromMap(rawLoc) : null;
    isScanning = snap['isScanning'] == true;
  }

  bool _isRadarTarget(BleDeviceInfo dev) {
    if (targetMac.isNotEmpty &&
        dev.address.toUpperCase() == targetMac.toUpperCase()) {
      return true;
    }
    final n = dev.name.toLowerCase();
    return dev.hasAppleProximity || n.contains('inkax') || n.contains('t02');
  }

  void _pushRssi(int value) {
    rssiHistory.add(value);
    if (rssiHistory.length > 24) {
      rssiHistory.removeAt(0);
    }
  }

  // Computed getters factoring in explicit Demo Mode preview
  bool get effectiveConnected => demoMode || connectedDevice != null;

  BatterySnapshot get effectiveBattery => demoMode
      ? const BatterySnapshot(
          primary: 84,
          left: 88,
          right: 84,
          caseLevel: 72,
          chargingCase: true,
          source: 'DEMO',
        )
      : battery;

  int? get activeRadarRssi {
    if (demoMode) return -54;
    if (rssiHistory.isNotEmpty) return rssiHistory.last;
    return null;
  }

  List<int> get effectiveRssiHistory =>
      demoMode ? const [-68, -64, -61, -59, -57, -55, -56, -54, -52, -54] : rssiHistory;

  List<EqPreset> get allPresets => [...EqPreset.builtIn, ...customPresets];

  List<BleDeviceInfo> get sortedBleDevices {
    final list = bleDevices.values.toList();
    list.sort((a, b) {
      if (a.hasAppleProximity != b.hasAppleProximity) {
        return a.hasAppleProximity ? -1 : 1;
      }
      final aT02 = a.name.toLowerCase().contains('inkax') ||
          a.name.toLowerCase().contains('t02');
      final bT02 = b.name.toLowerCase().contains('inkax') ||
          b.name.toLowerCase().contains('t02');
      if (aT02 != bT02) return aT02 ? -1 : 1;
      return b.rssi.compareTo(a.rssi);
    });
    return list;
  }

  // Usage stats
  int get totalUsageSeconds =>
      usageSessions.fold(0, (sum, s) => sum + s.durationSec);

  int get todayUsageSeconds {
    final now = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    return usageSessions
        .where((s) => s.startMs >= dayStart)
        .fold(0, (sum, s) => sum + s.durationSec);
  }

  List<double> get last7DaysMinutes {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final bins = List<double>.filled(7, 0);
    if (demoMode && usageSessions.isEmpty) {
      return const [42, 68, 35, 90, 55, 110, 74];
    }
    for (final s in usageSessions) {
      final dt = DateTime.fromMillisecondsSinceEpoch(s.startMs);
      final d = DateTime(dt.year, dt.month, dt.day);
      final diff = today.difference(d).inDays;
      if (diff >= 0 && diff < 7) {
        bins[6 - diff] += s.durationSec / 60.0;
      }
    }
    return bins;
  }

  double? get estimatedDrainPerHour {
    final valid = usageSessions.where(
      (s) => s.batteryStart > s.batteryEnd && s.batteryEnd >= 0 && s.durationSec >= 300,
    );
    if (valid.isEmpty) return demoMode ? 24.5 : null;
    double totalPct = 0;
    double totalHrs = 0;
    for (final s in valid) {
      totalPct += (s.batteryStart - s.batteryEnd);
      totalHrs += s.durationSec / 3600.0;
    }
    return totalHrs > 0 ? totalPct / totalHrs : null;
  }

  // Actions
  void setTab(int idx) {
    currentTab = idx.clamp(0, 4);
    notifyListeners();
  }

  void toggleDemoMode(bool value) {
    demoMode = value;
    notifyListeners();
  }

  void openInAppPopup() {
    showInAppPopup = true;
    notifyListeners();
  }

  void closeInAppPopup() {
    showInAppPopup = false;
    notifyListeners();
  }

  Future<void> showNativePopup() async {
    await _bridge.showPopup(demo: demoMode, alias: alias);
  }

  Future<void> setAlias(String name) async {
    alias = name.trim().isEmpty ? 'Inkax T02' : name.trim();
    await _bridge.setAlias(alias);
    await _persistSettings();
    notifyListeners();
  }

  Future<void> selectTargetDevice(String mac, String name) async {
    targetMac = mac;
    if (alias == 'Inkax T02') alias = name;
    await _bridge.setTargetMac(mac);
    await _persistSettings();
    notifyListeners();
  }

  Future<void> setAutoPopup(bool v) async {
    autoPopup = v;
    await _persistSettings();
    notifyListeners();
  }

  Future<void> setPopupDark(bool v) async {
    popupDark = v;
    await _persistSettings();
    notifyListeners();
  }

  Future<void> setMonitorEnabled(bool v) async {
    monitorEnabled = v;
    await _bridge.setMonitorEnabled(v);
    await _persistSettings();
    notifyListeners();
  }

  Future<void> setDisconnectAlert(bool v) async {
    disconnectAlert = v;
    await _persistSettings();
    notifyListeners();
  }

  Future<void> setLowBatteryThreshold(int v) async {
    lowBatteryThreshold = v.clamp(5, 45);
    await _persistSettings();
    notifyListeners();
  }

  Future<void> setSafeRamp(bool v) async {
    safeRamp = v;
    await _persistSettings();
    notifyListeners();
  }

  Future<void> setBoostPing(bool v) async {
    boostPing = v;
    await _persistSettings();
    notifyListeners();
  }

  Future<void> setThemePreset(AppThemePreset preset) async {
    themePreset = preset;
    await _persistSettings();
    notifyListeners();
  }

  Future<void> setLang(AppLang value) async {
    lang = value;
    await _persistSettings();
    notifyListeners();
  }

  Future<void> requestPermissions() async {
    await _bridge.requestPermissions();
    await refreshAll();
  }

  Future<void> openOverlaySettings() => _bridge.openOverlaySettings();
  Future<void> requestIgnoreBatteryOptimizations() async {
    await _bridge.requestIgnoreBatteryOptimizations();
    ignoringBatteryOpt = await _bridge.isIgnoringBatteryOptimizations();
    notifyListeners();
  }

  Future<void> openBluetoothSettings() => _bridge.openBluetoothSettings();
  Future<bool> pinWidget() => _bridge.pinWidget();

  Future<void> clearUsage() async {
    await _bridge.clearUsageSessions();
    usageSessions = [];
    notifyListeners();
  }

  // Audio controls
  Future<void> updateAudio(AudioState next, {String? presetId}) async {
    audio = next;
    if (presetId != null) activePresetId = presetId;
    notifyListeners();
    final res = await _bridge.updateAudio(next.toNativeMap());
    if (res != null) {
      audio = AudioState.fromMap(res);
      notifyListeners();
    }
    if (presetId != null) await _persistSettings();
  }

  Future<void> applyPreset(EqPreset preset) async {
    final bands = List<double>.generate(
      8,
      (i) => i < preset.bands.length ? preset.bands[i] : 0.0,
    );
    await updateAudio(
      audio.copyWith(
        enabled: true,
        bands: bands,
        bassBoost: preset.bassBoost,
        virtualizer: preset.virtualizer,
        loudnessMb: preset.loudnessMb,
      ),
      presetId: preset.id,
    );
  }

  Future<void> setBandGain(int index, double gainDb) async {
    final nextBands = List<double>.from(audio.bands);
    nextBands[index] = gainDb.clamp(-12.0, 12.0);
    await updateAudio(audio.copyWith(bands: nextBands), presetId: 'custom');
  }

  Future<void> saveCustomPreset(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
    final preset = EqPreset(
      id: id,
      nameAr: trimmed,
      nameEn: trimmed,
      bands: List<double>.from(audio.bands),
      bassBoost: audio.bassBoost,
      virtualizer: audio.virtualizer,
      loudnessMb: audio.loudnessMb,
      isCustom: true,
    );
    customPresets = [...customPresets, preset];
    activePresetId = id;
    await _persistSettings();
    notifyListeners();
  }

  Future<void> deleteCustomPreset(String id) async {
    customPresets = customPresets.where((p) => p.id != id).toList();
    if (activePresetId == id) activePresetId = 'balanced';
    await _persistSettings();
    notifyListeners();
  }

  Future<void> reattachAudio() async {
    final res = await _bridge.reattachAudio();
    if (res != null) {
      audio = AudioState.fromMap(res);
      notifyListeners();
    }
  }

  Future<void> playTone(String mode) async {
    _toneTimer?.cancel();
    activeToneMode = mode;
    notifyListeners();
    await _bridge.playTone(
      mode: mode,
      safeRamp: safeRamp,
      maxVolume: boostPing && mode.startsWith('find_'),
    );
    final autoClearSec = mode.startsWith('find_') ? 20 : 4;
    _toneTimer = Timer(Duration(seconds: autoClearSec), () {
      if (activeToneMode == mode) {
        activeToneMode = null;
        notifyListeners();
      }
    });
  }

  Future<void> stopTone() async {
    _toneTimer?.cancel();
    activeToneMode = null;
    notifyListeners();
    await _bridge.stopTone();
  }

  // Media / Volume
  Future<void> setVolumePercent(int pct) async {
    volume = VolumeInfo(
      current: ((pct / 100) * volume.max).round(),
      max: volume.max,
      percent: pct.clamp(0, 100),
      isPlaying: volume.isPlaying,
    );
    notifyListeners();
    final res = await _bridge.setVolumePercent(pct);
    if (res != null) {
      volume = VolumeInfo.fromMap(res);
      notifyListeners();
    }
  }

  Future<void> sendMedia(String cmd) async {
    final res = await _bridge.sendMediaCommand(cmd);
    if (res != null) {
      volume = VolumeInfo.fromMap(res);
      notifyListeners();
    }
  }

  // BLE / GATT / Location
  Future<void> toggleBleScan() async {
    if (isScanning) {
      await _bridge.stopBleScan();
      isScanning = false;
    } else {
      isScanning = await _bridge.startBleScan(durationMs: 25000);
    }
    notifyListeners();
  }

  Future<void> inspectGatt(String address) async {
    gattServices = [];
    gattStatus = 'connecting';
    gattTargetAddress = address;
    notifyListeners();
    await _bridge.inspectGatt(address);
  }

  Future<void> captureLocation() async {
    final res = await _bridge.captureLastLocation();
    if (res != null) {
      lastLocation = LastLocationInfo.fromMap(res);
      notifyListeners();
    }
  }

  Future<bool> openLastLocationInMaps() async {
    final loc = lastLocation;
    if (loc == null) return false;
    return _bridge.openInMaps(loc.lat, loc.lon, alias);
  }

  String buildDiagnosticReport() {
    final payload = {
      'app': 'T02 Studio v1.0.0',
      'phone': deviceInfo,
      'alias': alias,
      'targetMac': targetMac,
      'audioEngine': {
        'engine': audio.engine,
        'sessionId': audio.sessionId,
        'supportsBalance': audio.supportsBalance,
        'supportsBassBoost': audio.supportsBassBoost,
        'supportsVirtualizer': audio.supportsVirtualizer,
        'supportsLoudness': audio.supportsLoudness,
      },
      'battery': {
        'primary': battery.primary,
        'left': battery.left,
        'right': battery.right,
        'case': battery.caseLevel,
        'source': battery.source,
      },
      'pairedClassic': pairedDevices
          .map(
            (d) => {
              'name': d.name,
              'address': d.address,
              'connected': d.isConnected,
              'batteryHfp': d.batteryLevel,
              'hasJieLiRcsp': d.hasJieLiRcsp,
              'hasAppleAap': d.hasAppleAap,
              'uuids': d.uuids.map((u) => '${u.uuid} (${u.label})').toList(),
            },
          )
          .toList(),
      'latestAppleProximity0x004C': latestApplePacket == null
          ? null
          : {
              'address': latestApplePacket!.address,
              'modelId': latestApplePacket!.modelId,
              'left': latestApplePacket!.leftBattery,
              'right': latestApplePacket!.rightBattery,
              'case': latestApplePacket!.caseBattery,
              'rawHex': latestApplePacket!.rawHex,
            },
      'gatt': gattTargetAddress == null
          ? null
          : {
              'address': gattTargetAddress,
              'hasBatteryService': gattHasBatteryService,
              'hasJieLiRcsp': gattHasJieLiRcsp,
              'hasAppleAap': gattHasAppleAap,
              'services': gattServices
                  .map(
                    (s) => {
                      'uuid': s.uuid,
                      'label': s.label,
                      'chars': s.characteristics
                          .map((c) => '${c.uuid} ${c.properties}')
                          .toList(),
                    },
                  )
                  .toList(),
            },
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  @override
  void dispose() {
    _toneTimer?.cancel();
    _sub?.cancel();
    _bridge.stopTone();
    super.dispose();
  }
}
