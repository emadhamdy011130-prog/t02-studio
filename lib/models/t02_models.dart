import 'dart:convert';

enum AppThemePreset { obsidian, amoled, light }

enum AppLang { ar, en }

class PermissionsStatus {
  const PermissionsStatus({
    this.bluetoothConnect = false,
    this.bluetoothScan = false,
    this.location = false,
    this.notifications = false,
    this.overlay = false,
    this.sdkInt = 34,
    this.bluetoothEnabled = false,
    this.bluetoothSupported = true,
  });

  final bool bluetoothConnect;
  final bool bluetoothScan;
  final bool location;
  final bool notifications;
  final bool overlay;
  final int sdkInt;
  final bool bluetoothEnabled;
  final bool bluetoothSupported;

  bool get allCoreGranted => bluetoothConnect && bluetoothScan && location;

  factory PermissionsStatus.fromMap(Map<Object?, Object?>? map) {
    if (map == null) return const PermissionsStatus();
    return PermissionsStatus(
      bluetoothConnect: map['bluetoothConnect'] == true,
      bluetoothScan: map['bluetoothScan'] == true,
      location: map['location'] == true,
      notifications: map['notifications'] == true,
      overlay: map['overlay'] == true,
      sdkInt: (map['sdkInt'] as num?)?.toInt() ?? 34,
      bluetoothEnabled: map['bluetoothEnabled'] == true,
      bluetoothSupported: map['bluetoothSupported'] != false,
    );
  }
}

class BatterySnapshot {
  const BatterySnapshot({
    this.primary = -1,
    this.left = -1,
    this.right = -1,
    this.caseLevel = -1,
    this.chargingLeft = false,
    this.chargingRight = false,
    this.chargingCase = false,
    this.source = 'none',
  });

  final int primary;
  final int left;
  final int right;
  final int caseLevel;
  final bool chargingLeft;
  final bool chargingRight;
  final bool chargingCase;
  final String source;

  bool get hasSplit => left >= 0 || right >= 0 || caseLevel >= 0;
  bool get hasAny => primary >= 0 || hasSplit;

  factory BatterySnapshot.fromMap(Map<Object?, Object?>? map) {
    if (map == null) return const BatterySnapshot();
    return BatterySnapshot(
      primary: (map['primary'] as num?)?.toInt() ?? -1,
      left: (map['left'] as num?)?.toInt() ?? -1,
      right: (map['right'] as num?)?.toInt() ?? -1,
      caseLevel: (map['case'] as num?)?.toInt() ?? -1,
      chargingLeft: map['chargingLeft'] == true,
      chargingRight: map['chargingRight'] == true,
      chargingCase: map['chargingCase'] == true,
      source: (map['source'] as String?) ?? 'none',
    );
  }
}

class UuidEntry {
  const UuidEntry({required this.uuid, required this.label});
  final String uuid;
  final String label;

  factory UuidEntry.fromMap(Map<Object?, Object?> map) => UuidEntry(
        uuid: (map['uuid'] as String?) ?? '',
        label: (map['label'] as String?) ?? 'Unknown',
      );
}

class PairedDeviceInfo {
  const PairedDeviceInfo({
    required this.name,
    required this.address,
    required this.type,
    required this.majorClass,
    required this.isT02Candidate,
    required this.isConnected,
    required this.isA2dpConnected,
    required this.isHfpConnected,
    required this.batteryLevel,
    required this.uuids,
    required this.hasJieLiRcsp,
    required this.hasAppleAap,
    required this.hasSpp,
  });

  final String name;
  final String address;
  final String type;
  final String majorClass;
  final bool isT02Candidate;
  final bool isConnected;
  final bool isA2dpConnected;
  final bool isHfpConnected;
  final int batteryLevel;
  final List<UuidEntry> uuids;
  final bool hasJieLiRcsp;
  final bool hasAppleAap;
  final bool hasSpp;

  bool get hasA2dpUuid => uuids.any((e) => e.uuid.startsWith('0000110B'));
  bool get hasHfpUuid => uuids.any((e) => e.uuid.startsWith('0000111E'));
  bool get hasAvrcpUuid => uuids.any(
        (e) =>
            e.uuid.startsWith('0000110C') ||
            e.uuid.startsWith('0000110E') ||
            e.uuid.startsWith('0000110F'),
      );

  factory PairedDeviceInfo.fromMap(Map<Object?, Object?> map) {
    final rawUuids = (map['uuids'] as List<Object?>?) ?? const [];
    return PairedDeviceInfo(
      name: (map['name'] as String?) ?? 'Unknown',
      address: (map['address'] as String?) ?? '',
      type: (map['type'] as String?) ?? 'Classic',
      majorClass: (map['majorClass'] as String?) ?? 'Unknown',
      isT02Candidate: map['isT02Candidate'] == true,
      isConnected: map['isConnected'] == true,
      isA2dpConnected: map['isA2dpConnected'] == true,
      isHfpConnected: map['isHfpConnected'] == true,
      batteryLevel: (map['batteryLevel'] as num?)?.toInt() ?? -1,
      uuids: rawUuids
          .whereType<Map<Object?, Object?>>()
          .map(UuidEntry.fromMap)
          .toList(),
      hasJieLiRcsp: map['hasJieLiRcsp'] == true,
      hasAppleAap: map['hasAppleAap'] == true,
      hasSpp: map['hasSpp'] == true,
    );
  }
}

class AppleProximityInfo {
  const AppleProximityInfo({
    required this.address,
    required this.rssi,
    required this.modelId,
    required this.modelLabel,
    required this.leftBattery,
    required this.rightBattery,
    required this.caseBattery,
    required this.chargingLeft,
    required this.chargingRight,
    required this.chargingCase,
    required this.inEarLeft,
    required this.inEarRight,
    required this.lidOpenCount,
    required this.rawHex,
    required this.timestampMs,
  });

  final String address;
  final int rssi;
  final String modelId;
  final String modelLabel;
  final int leftBattery;
  final int rightBattery;
  final int caseBattery;
  final bool chargingLeft;
  final bool chargingRight;
  final bool chargingCase;
  final bool inEarLeft;
  final bool inEarRight;
  final int lidOpenCount;
  final String rawHex;
  final int timestampMs;

  factory AppleProximityInfo.fromMap(Map<Object?, Object?> map) =>
      AppleProximityInfo(
        address: (map['address'] as String?) ?? '',
        rssi: (map['rssi'] as num?)?.toInt() ?? -100,
        modelId: (map['modelId'] as String?) ?? '',
        modelLabel: (map['modelLabel'] as String?) ?? 'Unknown',
        leftBattery: (map['leftBattery'] as num?)?.toInt() ?? -1,
        rightBattery: (map['rightBattery'] as num?)?.toInt() ?? -1,
        caseBattery: (map['caseBattery'] as num?)?.toInt() ?? -1,
        chargingLeft: map['chargingLeft'] == true,
        chargingRight: map['chargingRight'] == true,
        chargingCase: map['chargingCase'] == true,
        inEarLeft: map['inEarLeft'] == true,
        inEarRight: map['inEarRight'] == true,
        lidOpenCount: (map['lidOpenCount'] as num?)?.toInt() ?? 0,
        rawHex: (map['rawHex'] as String?) ?? '',
        timestampMs: (map['timestampMs'] as num?)?.toInt() ?? 0,
      );
}

class BleDeviceInfo {
  const BleDeviceInfo({
    required this.address,
    required this.name,
    required this.rssi,
    required this.smoothedRssi,
    required this.connectable,
    required this.serviceUuids,
    required this.manufacturerIds,
    required this.hasAppleProximity,
    required this.hasJieLiRcsp,
    this.applePacket,
    required this.lastSeenMs,
  });

  final String address;
  final String name;
  final int rssi;
  final double smoothedRssi;
  final bool connectable;
  final List<UuidEntry> serviceUuids;
  final List<String> manufacturerIds;
  final bool hasAppleProximity;
  final bool hasJieLiRcsp;
  final AppleProximityInfo? applePacket;
  final int lastSeenMs;

  factory BleDeviceInfo.fromMap(Map<Object?, Object?> map) {
    final rawSvcs = (map['serviceUuids'] as List<Object?>?) ?? const [];
    final rawMfgs = (map['manufacturerIds'] as List<Object?>?) ?? const [];
    final rawApple = map['applePacket'] as Map<Object?, Object?>?;
    return BleDeviceInfo(
      address: (map['address'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'BLE Device',
      rssi: (map['rssi'] as num?)?.toInt() ?? -100,
      smoothedRssi: (map['smoothedRssi'] as num?)?.toDouble() ?? -100.0,
      connectable: map['connectable'] != false,
      serviceUuids: rawSvcs
          .whereType<Map<Object?, Object?>>()
          .map(UuidEntry.fromMap)
          .toList(),
      manufacturerIds: rawMfgs.map((e) => e.toString()).toList(),
      hasAppleProximity: map['hasAppleProximity'] == true,
      hasJieLiRcsp: map['hasJieLiRcsp'] == true,
      applePacket:
          rawApple != null ? AppleProximityInfo.fromMap(rawApple) : null,
      lastSeenMs: (map['lastSeenMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class GattCharInfo {
  const GattCharInfo({required this.uuid, required this.properties});
  final String uuid;
  final List<String> properties;

  factory GattCharInfo.fromMap(Map<Object?, Object?> map) => GattCharInfo(
        uuid: (map['uuid'] as String?) ?? '',
        properties: ((map['properties'] as List<Object?>?) ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

class GattServiceInfo {
  const GattServiceInfo({
    required this.uuid,
    required this.label,
    required this.characteristics,
  });

  final String uuid;
  final String label;
  final List<GattCharInfo> characteristics;

  factory GattServiceInfo.fromMap(Map<Object?, Object?> map) => GattServiceInfo(
        uuid: (map['uuid'] as String?) ?? '',
        label: (map['label'] as String?) ?? 'Vendor',
        characteristics: ((map['characteristics'] as List<Object?>?) ?? const [])
            .whereType<Map<Object?, Object?>>()
            .map(GattCharInfo.fromMap)
            .toList(),
      );
}

class VolumeInfo {
  const VolumeInfo({
    this.current = 8,
    this.max = 15,
    this.percent = 53,
    this.isPlaying = false,
  });

  final int current;
  final int max;
  final int percent;
  final bool isPlaying;

  factory VolumeInfo.fromMap(Map<Object?, Object?>? map) {
    if (map == null) return const VolumeInfo();
    return VolumeInfo(
      current: (map['current'] as num?)?.toInt() ?? 0,
      max: (map['max'] as num?)?.toInt() ?? 15,
      percent: (map['percent'] as num?)?.toInt() ?? 0,
      isPlaying: map['isPlaying'] == true,
    );
  }
}

class LastLocationInfo {
  const LastLocationInfo({
    required this.lat,
    required this.lon,
    required this.accuracy,
    required this.timestampMs,
    required this.provider,
  });

  final double lat;
  final double lon;
  final double accuracy;
  final int timestampMs;
  final String provider;

  factory LastLocationInfo.fromMap(Map<Object?, Object?> map) =>
      LastLocationInfo(
        lat: (map['lat'] as num?)?.toDouble() ?? 0,
        lon: (map['lon'] as num?)?.toDouble() ?? 0,
        accuracy: (map['accuracy'] as num?)?.toDouble() ?? 0,
        timestampMs: (map['timestampMs'] as num?)?.toInt() ?? 0,
        provider: (map['provider'] as String?) ?? 'gps',
      );
}

class AudioState {
  const AudioState({
    this.engine = 'Initializing',
    this.sessionId = 0,
    this.enabled = true,
    this.bands = const [0, 0, 0, 0, 0, 0, 0, 0],
    this.bassBoost = 0,
    this.virtualizer = 0,
    this.loudnessMb = 0,
    this.balance = 0.0,
    this.limiter = true,
    this.supportsBalance = true,
    this.supportsBassBoost = true,
    this.supportsVirtualizer = true,
    this.supportsLoudness = true,
    this.lastError,
  });

  final String engine;
  final int sessionId;
  final bool enabled;
  final List<double> bands;
  final int bassBoost;
  final int virtualizer;
  final int loudnessMb;
  final double balance;
  final bool limiter;
  final bool supportsBalance;
  final bool supportsBassBoost;
  final bool supportsVirtualizer;
  final bool supportsLoudness;
  final String? lastError;

  AudioState copyWith({
    String? engine,
    int? sessionId,
    bool? enabled,
    List<double>? bands,
    int? bassBoost,
    int? virtualizer,
    int? loudnessMb,
    double? balance,
    bool? limiter,
    bool? supportsBalance,
    bool? supportsBassBoost,
    bool? supportsVirtualizer,
    bool? supportsLoudness,
    String? lastError,
  }) =>
      AudioState(
        engine: engine ?? this.engine,
        sessionId: sessionId ?? this.sessionId,
        enabled: enabled ?? this.enabled,
        bands: bands ?? this.bands,
        bassBoost: bassBoost ?? this.bassBoost,
        virtualizer: virtualizer ?? this.virtualizer,
        loudnessMb: loudnessMb ?? this.loudnessMb,
        balance: balance ?? this.balance,
        limiter: limiter ?? this.limiter,
        supportsBalance: supportsBalance ?? this.supportsBalance,
        supportsBassBoost: supportsBassBoost ?? this.supportsBassBoost,
        supportsVirtualizer: supportsVirtualizer ?? this.supportsVirtualizer,
        supportsLoudness: supportsLoudness ?? this.supportsLoudness,
        lastError: lastError ?? this.lastError,
      );

  Map<String, Object?> toNativeMap() => {
        'enabled': enabled,
        'bands': bands,
        'bassBoost': bassBoost,
        'virtualizer': virtualizer,
        'loudnessMb': loudnessMb,
        'balance': balance,
        'limiter': limiter,
      };

  factory AudioState.fromMap(Map<Object?, Object?>? map) {
    if (map == null) return const AudioState();
    final rawBands = (map['bands'] as List<Object?>?) ?? const [];
    final parsedBands = List<double>.generate(8, (i) {
      if (i < rawBands.length && rawBands[i] is num) {
        return (rawBands[i] as num).toDouble().clamp(-12.0, 12.0);
      }
      return 0.0;
    });
    return AudioState(
      engine: (map['engine'] as String?) ?? 'Unknown',
      sessionId: (map['sessionId'] as num?)?.toInt() ?? 0,
      enabled: map['enabled'] != false,
      bands: parsedBands,
      bassBoost: (map['bassBoost'] as num?)?.toInt() ?? 0,
      virtualizer: (map['virtualizer'] as num?)?.toInt() ?? 0,
      loudnessMb: (map['loudnessMb'] as num?)?.toInt() ?? 0,
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
      limiter: map['limiter'] != false,
      supportsBalance: map['supportsBalance'] != false,
      supportsBassBoost: map['supportsBassBoost'] != false,
      supportsVirtualizer: map['supportsVirtualizer'] != false,
      supportsLoudness: map['supportsLoudness'] != false,
      lastError: map['lastError'] as String?,
    );
  }
}

class EqPreset {
  const EqPreset({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.bands,
    this.bassBoost = 0,
    this.virtualizer = 0,
    this.loudnessMb = 0,
    this.isCustom = false,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final List<double> bands;
  final int bassBoost;
  final int virtualizer;
  final int loudnessMb;
  final bool isCustom;

  Map<String, Object?> toJson() => {
        'id': id,
        'nameAr': nameAr,
        'nameEn': nameEn,
        'bands': bands,
        'bassBoost': bassBoost,
        'virtualizer': virtualizer,
        'loudnessMb': loudnessMb,
        'isCustom': isCustom,
      };

  factory EqPreset.fromJson(Map<String, dynamic> map) => EqPreset(
        id: (map['id'] as String?) ?? 'custom',
        nameAr: (map['nameAr'] as String?) ?? 'مخصص',
        nameEn: (map['nameEn'] as String?) ?? 'Custom',
        bands: ((map['bands'] as List<dynamic>?) ?? const [])
            .map((e) => (e as num).toDouble())
            .toList(),
        bassBoost: (map['bassBoost'] as num?)?.toInt() ?? 0,
        virtualizer: (map['virtualizer'] as num?)?.toInt() ?? 0,
        loudnessMb: (map['loudnessMb'] as num?)?.toInt() ?? 0,
        isCustom: map['isCustom'] == true,
      );

  static const List<String> bandLabels = [
    '60',
    '150',
    '350',
    '900',
    '2k',
    '4.5k',
    '9k',
    '14k',
  ];

  static const List<EqPreset> builtIn = [
    EqPreset(
      id: 'balanced',
      nameAr: 'متوازن',
      nameEn: 'Balanced',
      bands: [0, 0, 0, 0, 0, 0, 0, 0],
    ),
    EqPreset(
      id: 't02_signature',
      nameAr: 'توقيع T02',
      nameEn: 'T02 Signature',
      bands: [4.5, 3.0, -0.5, 0.5, 2.0, 3.0, 2.5, 1.0],
      bassBoost: 360,
      virtualizer: 240,
      loudnessMb: 120,
    ),
    EqPreset(
      id: 'deep_bass',
      nameAr: 'بيس قوي',
      nameEn: 'Deep Bass',
      bands: [7.5, 5.5, 2.0, -1.0, -0.5, 1.0, 1.5, 0.5],
      bassBoost: 680,
      virtualizer: 160,
    ),
    EqPreset(
      id: 'vocal',
      nameAr: 'وضوح الصوت',
      nameEn: 'Vocal Clarity',
      bands: [-2.0, -1.5, 1.5, 3.5, 4.5, 3.0, 1.0, -0.5],
      loudnessMb: 180,
    ),
    EqPreset(
      id: 'gaming',
      nameAr: 'ألعاب وخطوات',
      nameEn: 'Gaming',
      bands: [2.0, 0.5, -1.5, 1.0, 3.5, 5.0, 4.0, 2.0],
      virtualizer: 480,
      loudnessMb: 220,
    ),
    EqPreset(
      id: 'cinema',
      nameAr: 'أفلام وسينما',
      nameEn: 'Cinema',
      bands: [5.0, 3.5, 0.0, 1.0, 2.5, 2.0, 3.0, 2.5],
      bassBoost: 420,
      virtualizer: 550,
    ),
    EqPreset(
      id: 'night',
      nameAr: 'ليلي هادي',
      nameEn: 'Night Soft',
      bands: [2.0, 1.0, 0.0, -0.5, -1.5, -2.5, -3.5, -4.0],
      bassBoost: 180,
    ),
  ];
}

class UsageSession {
  const UsageSession({
    required this.startMs,
    required this.endMs,
    required this.durationSec,
    required this.batteryStart,
    required this.batteryEnd,
  });

  final int startMs;
  final int endMs;
  final int durationSec;
  final int batteryStart;
  final int batteryEnd;

  factory UsageSession.fromJson(Map<String, dynamic> map) => UsageSession(
        startMs: (map['startMs'] as num?)?.toInt() ?? 0,
        endMs: (map['endMs'] as num?)?.toInt() ?? 0,
        durationSec: (map['durationSec'] as num?)?.toInt() ?? 0,
        batteryStart: (map['batteryStart'] as num?)?.toInt() ?? -1,
        batteryEnd: (map['batteryEnd'] as num?)?.toInt() ?? -1,
      );

  static List<UsageSession> parseList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(UsageSession.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
