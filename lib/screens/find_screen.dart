import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:t02_studio/l10n/strings.dart';
import 'package:t02_studio/state/t02_controller.dart';
import 'package:t02_studio/theme/t02_theme.dart';
import 'package:t02_studio/widgets/radar_painter.dart';
import 'package:t02_studio/widgets/t02_components.dart';

class FindScreen extends StatelessWidget {
  const FindScreen({super.key, required this.ctrl, required this.s});
  final T02Controller ctrl;
  final T02Strings s;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    final rssi = ctrl.activeRadarRssi;
    final zoneLabel = rssi == null
        ? s.t('zone_lost')
        : rssi >= -58
            ? s.t('zone_close')
            : rssi >= -76
                ? s.t('zone_near')
                : s.t('zone_far');
    final zoneColor = rssi == null
        ? p.textMuted
        : rssi >= -58
            ? p.mint
            : rssi >= -76
                ? p.amber
                : p.coral;

    final loc = ctrl.lastLocation;
    final isPinging = ctrl.activeToneMode?.startsWith('find_') == true;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        Text(
          s.t('find_title'),
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: 14),

        // Animated Sonar Radar Card
        T02Card(
          borderColor: ctrl.isScanning
              ? p.mint.withValues(alpha: 0.35)
              : p.border,
          child: Column(
            children: [
              Row(
                children: [
                  T02Chip(
                    label: zoneLabel,
                    icon: Icons.track_changes_rounded,
                    color: zoneColor,
                    filled: rssi != null,
                  ),
                  const Spacer(),
                  Text(
                    rssi != null ? '$rssi dBm' : '-- dBm',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: zoneColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              BleRadarView(
                scanning: ctrl.isScanning || ctrl.demoMode,
                rssi: rssi,
                size: 220,
              ),
              const SizedBox(height: 10),
              RssiSparkline(values: ctrl.effectiveRssiHistory, height: 46),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    ctrl.toggleBleScan();
                  },
                  icon: Icon(
                    ctrl.isScanning
                        ? Icons.stop_rounded
                        : Icons.radar_rounded,
                  ),
                  label: Text(
                    ctrl.isScanning ? s.t('scan_stop') : s.t('scan_start'),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: ctrl.isScanning ? p.coral : p.mint,
                    foregroundColor: ctrl.isScanning
                        ? Colors.white
                        : const Color(0xFF061511),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Sound Ping Finder Card
        SectionTitle(s.t('ping_section')),
        const SizedBox(height: 10),
        T02Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: p.amber, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.t('ping_warn'),
                      style: TextStyle(fontSize: 11.5, color: p.amber),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _PingBtn(
                      label: s.t('ping_left'),
                      active: ctrl.activeToneMode == 'find_left',
                      onTap: () => ctrl.playTone('find_left'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PingBtn(
                      label: s.t('ping_right'),
                      active: ctrl.activeToneMode == 'find_right',
                      onTap: () => ctrl.playTone('find_right'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PingBtn(
                      label: s.t('ping_both'),
                      active: ctrl.activeToneMode == 'find_both',
                      onTap: () => ctrl.playTone('find_both'),
                    ),
                  ),
                ],
              ),
              if (isPinging) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: ctrl.stopTone,
                    icon: Icon(Icons.stop_circle_rounded, color: p.coral),
                    label: Text(
                      s.t('ping_stop'),
                      style: TextStyle(color: p.coral),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.coral.withValues(alpha: 0.5)),
                    ),
                  ),
                ),
              ],
              Divider(color: p.border, height: 22),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s.t('safe_ramp'),
                  style: TextStyle(fontSize: 13, color: p.textPrimary),
                ),
                value: ctrl.safeRamp,
                onChanged: ctrl.setSafeRamp,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s.t('boost_ping'),
                  style: TextStyle(fontSize: 13, color: p.textPrimary),
                ),
                value: ctrl.boostPing,
                onChanged: ctrl.setBoostPing,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s.t('disconnect_alert'),
                  style: TextStyle(fontSize: 13, color: p.textPrimary),
                ),
                value: ctrl.disconnectAlert,
                onChanged: ctrl.setDisconnectAlert,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Last Seen GPS Location Card
        SectionTitle(s.t('last_seen')),
        const SizedBox(height: 10),
        T02Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: p.blue.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.location_on_rounded, color: p.blue),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: loc != null
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${loc.lat.toStringAsFixed(5)}, ${loc.lon.toStringAsFixed(5)}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '±${loc.accuracy.round()}m • ${loc.provider.toUpperCase()}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: p.textMuted,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            s.t('no_loc'),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: p.textMuted,
                            ),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: ctrl.captureLocation,
                      icon: const Icon(Icons.my_location_rounded, size: 17),
                      label: Text(s.t('capture_loc')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: loc != null ? ctrl.openLastLocationInMaps : null,
                      icon: const Icon(Icons.map_rounded, size: 17),
                      label: Text(s.t('open_maps')),
                      style: FilledButton.styleFrom(
                        backgroundColor: p.blue,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PingBtn extends StatelessWidget {
  const _PingBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    return FilledButton.tonal(
      onPressed: () {
        HapticFeedback.heavyImpact();
        onTap();
      },
      style: FilledButton.styleFrom(
        backgroundColor: active ? p.amber : p.surfaceElevated,
        foregroundColor: active ? const Color(0xFF1A1200) : p.textPrimary,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}
