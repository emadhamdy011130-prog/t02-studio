import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:t02_studio/l10n/strings.dart';
import 'package:t02_studio/models/t02_models.dart';
import 'package:t02_studio/state/t02_controller.dart';
import 'package:t02_studio/theme/t02_theme.dart';
import 'package:t02_studio/widgets/t02_components.dart';

/// Real Bluetooth Classic UUID + BLE 0x004C + GATT Diagnostic Inspector tailored for Inkax T02.
class ScannerScreen extends StatelessWidget {
  const ScannerScreen({super.key, required this.ctrl, required this.s});
  final T02Controller ctrl;
  final T02Strings s;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    final apple = ctrl.latestApplePacket;
    final paired = ctrl.pairedDevices;
    final targetDev = ctrl.connectedDevice ??
        paired.where((d) => d.isT02Candidate).firstOrNull;

    final capabilities = [
      (
        label: s.isAr ? 'الصوت الستيريو (A2DP)' : 'Stereo Audio (A2DP)',
        ok: targetDev?.hasA2dpUuid == true,
        info: 'Classic',
      ),
      (
        label: s.isAr ? 'بطارية أساسية (HFP)' : 'Headset Battery (HFP)',
        ok: (targetDev?.batteryLevel ?? -1) >= 0 || targetDev?.hasHfpUuid == true,
        info: (targetDev?.batteryLevel ?? -1) >= 0
            ? '${targetDev!.batteryLevel}%'
            : 'HFP',
      ),
      (
        label: s.isAr ? 'التحكم في الميديا (AVRCP)' : 'Media Keys (AVRCP)',
        ok: targetDev?.hasAvrcpUuid == true,
        info: 'Classic',
      ),
      (
        label: s.isAr ? 'بطارية L/R/Case (0x004C)' : 'Split Battery (0x004C)',
        ok: apple != null,
        info: apple != null ? apple.modelId : 'BLE',
      ),
      (
        label: s.isAr ? 'بروتوكول JieLi RCSP' : 'JieLi RCSP Control',
        ok: (targetDev?.hasJieLiRcsp == true) || ctrl.gattHasJieLiRcsp,
        info: 'AE00/FD00',
      ),
      (
        label: s.isAr ? 'بروتوكول Apple AAP' : 'Apple AAP Control',
        ok: (targetDev?.hasAppleAap == true) || ctrl.gattHasAppleAap,
        info: '74EC2172',
      ),
      (
        label: s.isAr ? 'خدمة بطارية GATT' : 'GATT Battery (0x180F)',
        ok: ctrl.gattHasBatteryService,
        info: '0x180F',
      ),
      (
        label: s.isAr ? 'معالج الصوت + L/R Balance' : 'System AudioEQ + L/R',
        ok: ctrl.audio.supportsBalance || ctrl.audio.supportsBassBoost,
        info: ctrl.audio.engine.split(' ').first,
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('scanner_title'),
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    s.t('scanner_sub'),
                    style: TextStyle(fontSize: 11.5, color: p.textMuted),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: s.t('copy_report'),
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: ctrl.buildDiagnosticReport()),
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(s.t('report_copied'))),
                );
              },
              icon: const Icon(Icons.copy_rounded),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Capability Matrix
        SectionTitle(s.t('cap_matrix')),
        const SizedBox(height: 10),
        T02Card(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: capabilities
                .map(
                  (c) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: c.ok ? p.mintSoft : p.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: c.ok
                            ? p.mint.withValues(alpha: 0.45)
                            : p.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          c.ok
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 14,
                          color: c.ok ? p.mint : p.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${c.label} (${c.info})',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: c.ok ? p.textPrimary : p.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 18),

        // Classic Paired Devices
        SectionTitle(
          s.t('paired_classic'),
          trailing: TextButton.icon(
            onPressed: ctrl.refreshAll,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: Text(s.isAr ? 'تحديث' : 'Refresh', style: const TextStyle(fontSize: 12)),
          ),
        ),
        const SizedBox(height: 8),
        if (paired.isEmpty)
          T02Card(
            child: Text(
              s.t('no_paired'),
              style: TextStyle(fontSize: 12.5, color: p.textMuted),
            ),
          )
        else
          ...paired.map((d) => _PairedDeviceCard(device: d, ctrl: ctrl, s: s)),

        const SizedBox(height: 18),

        // Live BLE & Apple 0x004C Scanner
        SectionTitle(
          s.t('ble_inspector'),
          trailing: FilledButton.tonalIcon(
            onPressed: ctrl.toggleBleScan,
            icon: Icon(
              ctrl.isScanning ? Icons.stop_rounded : Icons.radar_rounded,
              size: 16,
            ),
            label: Text(
              ctrl.isScanning
                  ? (s.isAr ? 'إيقاف' : 'Stop')
                  : (s.isAr ? 'مسح BLE' : 'Scan'),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Decoded 0x004C card
        T02Card(
          borderColor:
              apple != null ? p.amber.withValues(alpha: 0.45) : p.border,
          child: apple == null
              ? Row(
                  children: [
                    Icon(Icons.sensors_rounded, color: p.textMuted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.t('no_apple_yet'),
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        T02Chip(
                          label: s.t('apple_detected'),
                          icon: Icons.verified_rounded,
                          color: p.amber,
                          filled: true,
                        ),
                        const Spacer(),
                        Text(
                          '${apple.rssi} dBm',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: p.amber,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${apple.modelLabel}  •  ID: ${apple.modelId}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'L: ${apple.leftBattery}%  |  R: ${apple.rightBattery}%  |  Case: ${apple.caseBattery}%  |  Lid #${apple.lidOpenCount}',
                      style: TextStyle(
                        fontSize: 12,
                        color: p.mint,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: p.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        apple.rawHex,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10.5,
                          color: p.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 10),

        // Discovered BLE list
        ...ctrl.sortedBleDevices.take(12).map(
              (b) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: T02Card(
                  padding: const EdgeInsets.all(12),
                  borderColor: b.hasAppleProximity || b.hasJieLiRcsp
                      ? p.mint.withValues(alpha: 0.4)
                      : p.border,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  b.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${b.address} • ${b.rssi} dBm',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: p.textMuted,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (b.connectable)
                            OutlinedButton(
                              onPressed: () => ctrl.inspectGatt(b.address),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                              ),
                              child: Text(
                                s.t('inspect_gatt'),
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                        ],
                      ),
                      if (b.manufacturerIds.isNotEmpty || b.hasJieLiRcsp) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            ...b.manufacturerIds.map(
                              (id) => T02Chip(
                                label: 'MFG $id',
                                color: id == '0x004C' ? p.amber : p.blue,
                                filled: id == '0x004C',
                              ),
                            ),
                            if (b.hasJieLiRcsp)
                              T02Chip(
                                label: 'JieLi RCSP',
                                color: p.mint,
                                filled: true,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

        // GATT Explorer Results
        if (ctrl.gattTargetAddress != null) ...[
          const SizedBox(height: 16),
          SectionTitle(
            s.t('gatt_explorer'),
            trailing: T02Chip(
              label: ctrl.gattStatus.toUpperCase(),
              color: ctrl.gattStatus == 'ready' ? p.mint : p.amber,
            ),
          ),
          const SizedBox(height: 8),
          if (ctrl.gattServices.isEmpty)
            T02Card(
              child: Text(
                '${ctrl.gattTargetAddress} — ${ctrl.gattStatus}',
                style: TextStyle(fontSize: 12, color: p.textMuted),
              ),
            )
          else
            ...ctrl.gattServices.map(
              (svc) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: T02Card(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        svc.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: svc.uuid.contains('AE00') ||
                                  svc.uuid.startsWith('0000180F')
                              ? p.mint
                              : p.textPrimary,
                        ),
                      ),
                      Text(
                        svc.uuid,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10.5,
                          color: p.textMuted,
                        ),
                      ),
                      if (svc.characteristics.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        ...svc.characteristics.map(
                          (ch) => Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              '• ${ch.uuid.substring(0, ch.uuid.length >= 8 ? 8 : ch.uuid.length)}…  [${ch.properties.join(', ')}]',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 10.5,
                                color: p.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _PairedDeviceCard extends StatelessWidget {
  const _PairedDeviceCard({
    required this.device,
    required this.ctrl,
    required this.s,
  });

  final PairedDeviceInfo device;
  final T02Controller ctrl;
  final T02Strings s;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    final selected = ctrl.targetMac.isNotEmpty &&
        ctrl.targetMac.toUpperCase() == device.address.toUpperCase();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: T02Card(
        padding: const EdgeInsets.all(12),
        borderColor: selected || device.isT02Candidate
            ? p.mint.withValues(alpha: 0.45)
            : p.border,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(top: 8),
            leading: Icon(
              device.isConnected
                  ? Icons.bluetooth_connected_rounded
                  : Icons.bluetooth_rounded,
              color: device.isConnected ? p.mint : p.textMuted,
            ),
            title: Text(
              device.name,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
                fontSize: 14,
              ),
            ),
            subtitle: Text(
              '${device.address} • ${device.type}${device.batteryLevel >= 0 ? ' • ${device.batteryLevel}%' : ''}',
              style: TextStyle(fontSize: 11, color: p.textMuted),
            ),
            trailing: selected
                ? T02Chip(label: s.t('target_selected'), filled: true)
                : TextButton(
                    onPressed: () =>
                        ctrl.selectTargetDevice(device.address, device.name),
                    child: Text(
                      s.t('set_as_target'),
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: device.uuids
                      .map(
                        (u) => T02Chip(
                          label: u.label,
                          color: u.uuid.contains('AE00') ||
                                  u.uuid.contains('74EC2172')
                              ? p.amber
                              : p.blue,
                          filled: u.uuid.contains('AE00') ||
                              u.uuid.contains('74EC2172'),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
