import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:t02_studio/l10n/strings.dart';
import 'package:t02_studio/state/t02_controller.dart';
import 'package:t02_studio/theme/t02_theme.dart';
import 'package:t02_studio/widgets/earbuds_hero_painter.dart';
import 'package:t02_studio/widgets/t02_components.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.ctrl, required this.s});
  final T02Controller ctrl;
  final T02Strings s;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    final connected = ctrl.effectiveConnected;
    final bat = ctrl.effectiveBattery;
    final dev = ctrl.connectedDevice;
    final sourceLabel = switch (bat.source) {
      'HFP' => s.t('source_hfp'),
      'BLE 0x004C' => s.t('source_ble'),
      'GATT 0x180F' => s.t('source_gatt'),
      'DEMO' => s.t('source_demo'),
      _ => s.t('source_none'),
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        // Top header bar
        Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('app_name'),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  ctrl.alias,
                  style: TextStyle(fontSize: 12.5, color: p.textMuted),
                ),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                ctrl.toggleDemoMode(!ctrl.demoMode);
              },
              child: T02Chip(
                label: ctrl.demoMode ? s.t('exit_demo') : s.t('try_demo'),
                icon: ctrl.demoMode
                    ? Icons.close_rounded
                    : Icons.auto_awesome_rounded,
                color: ctrl.demoMode ? p.amber : p.mint,
                filled: ctrl.demoMode,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Permission or Bluetooth Off banner (hidden in demo mode)
        if (!ctrl.demoMode && !ctrl.permissions.allCoreGranted)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: T02Card(
              borderColor: p.amber.withValues(alpha: 0.45),
              color: p.amber.withValues(alpha: 0.08),
              child: Row(
                children: [
                  Icon(Icons.shield_outlined, color: p.amber, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.t('grant_perms_title'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.t('grant_perms_body'),
                          style: TextStyle(fontSize: 11.5, color: p.textMuted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: ctrl.requestPermissions,
                    style: FilledButton.styleFrom(
                      backgroundColor: p.amber,
                      foregroundColor: const Color(0xFF1A1200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    child: Text(
                      s.t('grant_btn'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else if (!ctrl.demoMode &&
            ctrl.permissions.bluetoothSupported &&
            !ctrl.permissions.bluetoothEnabled)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: T02Card(
              borderColor: p.coral.withValues(alpha: 0.4),
              color: p.coral.withValues(alpha: 0.08),
              child: Row(
                children: [
                  Icon(Icons.bluetooth_disabled_rounded, color: p.coral),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.t('bt_off_title'),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: ctrl.openBluetoothSettings,
                    child: Text(s.t('open_bt')),
                  ),
                ],
              ),
            ),
          ),

        // Hero Card with custom-painted interactive earbuds
        T02Card(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          radius: 28,
          borderColor: connected
              ? p.mint.withValues(alpha: 0.32)
              : p.border,
          child: Column(
            children: [
              Row(
                children: [
                  T02Chip(
                    label: connected ? s.t('connected') : s.t('disconnected'),
                    icon: connected
                        ? Icons.bluetooth_connected_rounded
                        : Icons.bluetooth_rounded,
                    color: connected ? p.mint : p.textMuted,
                    filled: connected,
                  ),
                  const Spacer(),
                  if (ctrl.activeRadarRssi != null)
                    T02Chip(
                      label: '${ctrl.activeRadarRssi} dBm',
                      icon: Icons.network_cell_rounded,
                      color: p.blue,
                    ),
                ],
              ),
              EarbudsHeroView(
                connected: connected,
                chargingCase: bat.chargingCase,
                pingLeft: ctrl.activeToneMode == 'test_left' ||
                    ctrl.activeToneMode == 'find_left',
                pingRight: ctrl.activeToneMode == 'test_right' ||
                    ctrl.activeToneMode == 'find_right',
                height: 204,
                onTapLeft: () {
                  HapticFeedback.lightImpact();
                  ctrl.playTone('test_left');
                },
                onTapRight: () {
                  HapticFeedback.lightImpact();
                  ctrl.playTone('test_right');
                },
              ),
              Text(
                s.t('tap_bud_hint'),
                style: TextStyle(fontSize: 11, color: p.textMuted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  T02Chip(
                    label: 'A2DP',
                    color: (ctrl.demoMode || (dev?.isA2dpConnected == true))
                        ? p.mint
                        : p.textMuted,
                    filled: ctrl.demoMode || (dev?.isA2dpConnected == true),
                  ),
                  T02Chip(
                    label: 'HFP',
                    color: (ctrl.demoMode || (dev?.isHfpConnected == true))
                        ? p.mint
                        : p.textMuted,
                    filled: ctrl.demoMode || (dev?.isHfpConnected == true),
                  ),
                  T02Chip(
                    label: 'AVRCP',
                    color: (ctrl.demoMode || (dev?.hasAvrcpUuid == true))
                        ? p.blue
                        : p.textMuted,
                    filled: ctrl.demoMode || (dev?.hasAvrcpUuid == true),
                  ),
                  T02Chip(
                    label: 'BLE 0x004C',
                    color: (ctrl.demoMode || ctrl.latestApplePacket != null)
                        ? p.amber
                        : p.textMuted,
                    filled: ctrl.demoMode || ctrl.latestApplePacket != null,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Battery trio or single source
        SectionTitle(
          s.t('battery_single'),
          trailing: T02Chip(
            label: sourceLabel,
            color: bat.hasAny ? p.mint : p.textMuted,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: BatteryPodTile(
                label: s.t('battery_left'),
                level: bat.hasSplit ? bat.left : bat.primary,
                icon: Icons.headphones_rounded,
                charging: bat.chargingLeft,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: BatteryPodTile(
                label: s.t('battery_right'),
                level: bat.hasSplit ? bat.right : bat.primary,
                icon: Icons.headphones_rounded,
                charging: bat.chargingRight,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: BatteryPodTile(
                label: s.t('battery_case'),
                level: bat.hasSplit ? bat.caseLevel : -1,
                icon: Icons.charging_station_rounded,
                charging: bat.chargingCase,
              ),
            ),
          ],
        ),
        if (!bat.hasSplit && !ctrl.demoMode) ...[
          const SizedBox(height: 8),
          Text(
            s.t('split_note'),
            style: TextStyle(fontSize: 11, color: p.textMuted),
          ),
        ],
        const SizedBox(height: 18),

        // Media & Volume control
        SectionTitle(
          s.t('media_ctrl'),
          trailing: T02Chip(
            label: '${ctrl.volume.percent}%',
            icon: ctrl.volume.percent > 80
                ? Icons.volume_up_rounded
                : Icons.volume_down_rounded,
            color: ctrl.volume.percent > 80 ? p.coral : p.mint,
          ),
        ),
        const SizedBox(height: 10),
        T02Card(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      ctrl.sendMedia('previous');
                    },
                    icon: const Icon(Icons.skip_previous_rounded),
                  ),
                  const SizedBox(width: 14),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: p.mint,
                      foregroundColor: const Color(0xFF061511),
                      minimumSize: const Size(56, 56),
                    ),
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      ctrl.sendMedia('play_pause');
                    },
                    icon: Icon(
                      ctrl.volume.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 14),
                  IconButton.filledTonal(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      ctrl.sendMedia('next');
                    },
                    icon: const Icon(Icons.skip_next_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.volume_mute_rounded, color: p.textMuted, size: 19),
                  Expanded(
                    child: Slider(
                      value: ctrl.volume.percent.toDouble().clamp(0, 100),
                      min: 0,
                      max: 100,
                      divisions: 20,
                      onChanged: (v) => ctrl.setVolumePercent(v.round()),
                    ),
                  ),
                  Icon(Icons.volume_up_rounded, color: p.mint, size: 19),
                ],
              ),
              if (ctrl.volume.percent >= 85)
                Row(
                  children: [
                    Icon(Icons.hearing_rounded, color: p.amber, size: 15),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        s.t('safe_volume_warn'),
                        style: TextStyle(fontSize: 11, color: p.amber),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Quick Actions Grid
        SectionTitle(s.t('quick_actions')),
        const SizedBox(height: 10),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.08,
          children: [
            _ActionTile(
              icon: Icons.layers_rounded,
              label: s.t('act_popup'),
              color: p.mint,
              onTap: ctrl.openInAppPopup,
            ),
            _ActionTile(
              icon: Icons.radar_rounded,
              label: s.t('act_find'),
              color: p.amber,
              onTap: () => ctrl.setTab(2),
            ),
            _ActionTile(
              icon: Icons.equalizer_rounded,
              label: s.t('act_eq'),
              color: p.blue,
              onTap: () => ctrl.setTab(1),
            ),
            _ActionTile(
              icon: Icons.edit_rounded,
              label: s.t('act_rename'),
              color: p.mint,
              onTap: () => _showRenameDialog(context),
            ),
            _ActionTile(
              icon: Icons.memory_rounded,
              label: s.t('act_scan'),
              color: p.blue,
              onTap: () => ctrl.setTab(3),
            ),
            _ActionTile(
              icon: Icons.widgets_rounded,
              label: s.t('act_widget'),
              color: p.amber,
              onTap: () async {
                final ok = await ctrl.pinWidget();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? s.t('widget_pinned')
                          : (s.isAr
                              ? 'أضف الويدجت يدوياً من الشاشة الرئيسية'
                              : 'Add T02 Studio widget from your launcher'),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _showRenameDialog(BuildContext context) async {
    final textCtrl = TextEditingController(text: ctrl.alias);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('alias_label')),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Inkax T02'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, textCtrl.text),
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    if (res != null) await ctrl.setAlias(res);
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    return T02Card(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      radius: 18,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: p.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
