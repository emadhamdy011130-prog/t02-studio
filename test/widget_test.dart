import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:t02_studio/main.dart';
import 'package:t02_studio/models/t02_models.dart';
import 'package:t02_studio/state/t02_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = MethodChannel('com.inkax.t02studio/methods');
  const eventChannel = MethodChannel('com.inkax.t02studio/events');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, (MethodCall call) async {
      switch (call.method) {
        case 'getSnapshot':
          return <String, Object?>{
            'permissions': <String, Object?>{
              'bluetoothConnect': true,
              'bluetoothScan': true,
              'location': true,
              'notifications': true,
              'overlay': false,
              'sdkInt': 34,
              'bluetoothEnabled': true,
              'bluetoothSupported': true,
            },
            'pairedDevices': <Object?>[],
            'connectedDevice': null,
            'battery': <String, Object?>{'primary': -1, 'source': 'none'},
            'volume': <String, Object?>{
              'current': 8,
              'max': 15,
              'percent': 53,
              'isPlaying': false,
            },
            'isScanning': false,
          };
        case 'getAudioStatus':
          return <String, Object?>{
            'engine': 'DynamicsProcessing (8-Band + L/R)',
            'sessionId': 0,
            'enabled': true,
            'bands': <double>[0, 0, 0, 0, 0, 0, 0, 0],
            'bassBoost': 0,
            'virtualizer': 0,
            'loudnessMb': 0,
            'balance': 0.0,
            'limiter': true,
            'supportsBalance': true,
            'supportsBassBoost': true,
            'supportsVirtualizer': true,
            'supportsLoudness': true,
          };
        case 'updateAudio':
        case 'reattachAudio':
          return <String, Object?>{
            'engine': 'DynamicsProcessing (8-Band + L/R)',
            'sessionId': 0,
            'enabled': true,
            'bands': (call.arguments as Map?)?['bands'] ?? <double>[0, 0, 0, 0, 0, 0, 0, 0],
            'bassBoost': (call.arguments as Map?)?['bassBoost'] ?? 0,
            'virtualizer': (call.arguments as Map?)?['virtualizer'] ?? 0,
            'loudnessMb': (call.arguments as Map?)?['loudnessMb'] ?? 0,
            'balance': (call.arguments as Map?)?['balance'] ?? 0.0,
            'limiter': (call.arguments as Map?)?['limiter'] ?? true,
            'supportsBalance': true,
            'supportsBassBoost': true,
            'supportsVirtualizer': true,
            'supportsLoudness': true,
          };
        case 'getAppState':
          return null;
        case 'getUsageSessions':
          return '[]';
        case 'isIgnoringBatteryOptimizations':
          return false;
        case 'getDeviceInfo':
          return <String, Object?>{'manufacturer': 'Test', 'model': 'Pixel'};
        default:
          return true;
      }
    });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(eventChannel, (MethodCall call) async {
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(eventChannel, null);
  });

  test('BatterySnapshot handles split and single modes cleanly', () {
    const empty = BatterySnapshot();
    expect(empty.hasAny, isFalse);
    expect(empty.hasSplit, isFalse);

    final hfp = BatterySnapshot.fromMap({'primary': 75, 'source': 'HFP'});
    expect(hfp.hasAny, isTrue);
    expect(hfp.hasSplit, isFalse);
    expect(hfp.primary, 75);

    final ble = BatterySnapshot.fromMap({
      'primary': 80,
      'left': 80,
      'right': 90,
      'case': 60,
      'chargingCase': true,
      'source': 'BLE 0x004C',
    });
    expect(ble.hasSplit, isTrue);
    expect(ble.chargingCase, isTrue);
  });

  test('Controller presets, custom save/delete, and diagnostic JSON', () async {
    final ctrl = T02Controller();
    await ctrl.applyPreset(
      EqPreset.builtIn.firstWhere((p) => p.id == 'deep_bass'),
    );
    expect(ctrl.activePresetId, 'deep_bass');
    expect(ctrl.audio.bassBoost, 680);

    await ctrl.saveCustomPreset('Cairo Night');
    expect(ctrl.customPresets.length, 1);
    final savedId = ctrl.customPresets.first.id;
    expect(ctrl.activePresetId, savedId);

    final decoded =
        jsonDecode(ctrl.buildDiagnosticReport()) as Map<String, dynamic>;
    expect(decoded['app'], contains('T02 Studio'));
    expect(decoded['audioEngine'], isA<Map<String, dynamic>>());

    await ctrl.deleteCustomPreset(savedId);
    expect(ctrl.customPresets, isEmpty);
    ctrl.dispose();
  });

  testWidgets('App navigates all 5 tabs, toggles demo mode, popup, and language',
      (WidgetTester tester) async {
    final ctrl = T02Controller();
    await tester.pumpWidget(T02StudioApp(controller: ctrl));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('T02 Studio'), findsOneWidget);
    expect(find.text('Inkax T02'), findsOneWidget);

    // Toggle demo mode on and confirm preview battery values render
    ctrl.toggleDemoMode(true);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('88%'), findsOneWidget);
    expect(find.text('84%'), findsOneWidget);
    expect(find.text('72%'), findsOneWidget);

    // Open in-app popup preview overlay
    ctrl.openInAppPopup();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('INKAX T02 • DEMO'), findsOneWidget);
    ctrl.closeInAppPopup();
    await tester.pump(const Duration(milliseconds: 50));

    // Navigate across Sound, Find, Chip Lab, and Settings tabs
    for (final tab in [1, 2, 3, 4]) {
      ctrl.setTab(tab);
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('الإعدادات والتخصيص'), findsOneWidget);

    // Switch to English (LTR)
    await ctrl.setLang(AppLang.en);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Settings & Controls'), findsOneWidget);
    expect(
      tester.widget<Directionality>(find.byType(Directionality).first).textDirection,
      TextDirection.ltr,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    ctrl.dispose();
  });
}
