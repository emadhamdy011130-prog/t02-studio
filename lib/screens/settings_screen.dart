import 'package:material_ui/material_ui.dart';
import 'package:t02_studio/l10n/strings.dart';
import 'package:t02_studio/models/t02_models.dart';
import 'package:t02_studio/state/t02_controller.dart';
import 'package:t02_studio/theme/t02_theme.dart';
import 'package:t02_studio/widgets/t02_components.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.ctrl, required this.s});
  final T02Controller ctrl;
  final T02Strings s;

  String _formatMinutes(int seconds) {
    final mins = (seconds / 60).round();
    if (mins < 60) return '${mins}m';
    final h = mins ~/ 60;
    final m = mins % 60;
    return '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    final drain = ctrl.estimatedDrainPerHour;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        Text(
          s.t('settings_title'),
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: 14),

        // Device Alias & Appearance
        SectionTitle(s.t('appearance')),
        const SizedBox(height: 8),
        T02Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.label_outline_rounded, color: p.mint),
                title: Text(
                  s.t('alias_label'),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                    fontSize: 13.5,
                  ),
                ),
                subtitle: Text(
                  ctrl.alias,
                  style: TextStyle(color: p.textMuted, fontSize: 12),
                ),
                trailing: Icon(Icons.edit_rounded, color: p.textMuted, size: 18),
                onTap: () => _editAlias(context),
              ),
              Divider(color: p.border, height: 14),
              Text(
                s.t('language'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: p.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _SelectPill(
                      label: 'العربية',
                      selected: ctrl.lang == AppLang.ar,
                      onTap: () => ctrl.setLang(AppLang.ar),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SelectPill(
                      label: 'English',
                      selected: ctrl.lang == AppLang.en,
                      onTap: () => ctrl.setLang(AppLang.en),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _SelectPill(
                      label: s.t('theme_obsidian'),
                      selected: ctrl.themePreset == AppThemePreset.obsidian,
                      onTap: () => ctrl.setThemePreset(AppThemePreset.obsidian),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _SelectPill(
                      label: s.t('theme_amoled'),
                      selected: ctrl.themePreset == AppThemePreset.amoled,
                      onTap: () => ctrl.setThemePreset(AppThemePreset.amoled),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _SelectPill(
                      label: s.t('theme_light'),
                      selected: ctrl.themePreset == AppThemePreset.light,
                      onTap: () => ctrl.setThemePreset(AppThemePreset.light),
                    ),
                  ),
                ],
              ),
              Divider(color: p.border, height: 18),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s.t('demo_badge'),
                  style: TextStyle(fontSize: 13, color: p.textPrimary),
                ),
                value: ctrl.demoMode,
                onChanged: ctrl.toggleDemoMode,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Pop-up & Background Monitor
        SectionTitle(s.t('monitor_section')),
        const SizedBox(height: 8),
        T02Card(
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s.t('auto_popup'),
                  style: TextStyle(fontSize: 13, color: p.textPrimary),
                ),
                value: ctrl.autoPopup,
                onChanged: ctrl.setAutoPopup,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s.t('popup_dark'),
                  style: TextStyle(fontSize: 13, color: p.textPrimary),
                ),
                value: ctrl.popupDark,
                onChanged: ctrl.setPopupDark,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s.t('monitor_enabled'),
                  style: TextStyle(fontSize: 13, color: p.textPrimary),
                ),
                value: ctrl.monitorEnabled,
                onChanged: ctrl.setMonitorEnabled,
              ),
              Divider(color: p.border, height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.t('low_bat_thresh'),
                      style: TextStyle(fontSize: 13, color: p.textPrimary),
                    ),
                  ),
                  T02Chip(
                    label: '${ctrl.lowBatteryThreshold}%',
                    color: p.coral,
                    filled: true,
                  ),
                ],
              ),
              Slider(
                value: ctrl.lowBatteryThreshold.toDouble(),
                min: 5,
                max: 45,
                divisions: 8,
                onChanged: (v) => ctrl.setLowBatteryThreshold(v.round()),
              ),
              Divider(color: p.border, height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.picture_in_picture_alt_rounded,
                  color: ctrl.permissions.overlay ? p.mint : p.amber,
                ),
                title: Text(
                  s.t('overlay_perm'),
                  style: TextStyle(fontSize: 13, color: p.textPrimary),
                ),
                trailing: Icon(
                  ctrl.permissions.overlay
                      ? Icons.check_circle_rounded
                      : Icons.chevron_right_rounded,
                  color: ctrl.permissions.overlay ? p.mint : p.textMuted,
                ),
                onTap: ctrl.openOverlaySettings,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.battery_saver_rounded,
                  color: ctrl.ignoringBatteryOpt ? p.mint : p.amber,
                ),
                title: Text(
                  s.t('battery_opt'),
                  style: TextStyle(fontSize: 13, color: p.textPrimary),
                ),
                trailing: Icon(
                  ctrl.ignoringBatteryOpt
                      ? Icons.check_circle_rounded
                      : Icons.chevron_right_rounded,
                  color: ctrl.ignoringBatteryOpt ? p.mint : p.textMuted,
                ),
                onTap: ctrl.requestIgnoreBatteryOptimizations,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // OS Integrations
        SectionTitle(s.t('os_integrations')),
        const SizedBox(height: 8),
        T02Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () async {
                    final ok = await ctrl.pinWidget();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? s.t('widget_pinned')
                              : (s.isAr
                                  ? 'أضف ويدجت T02 Studio يدوياً من الشاشة الرئيسية'
                                  : 'Add the T02 Studio widget from your home screen'),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.widgets_rounded, size: 18),
                  label: Text(s.t('pin_widget')),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                s.t('widget_hint'),
                style: TextStyle(fontSize: 11.5, color: p.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Touch Controls Reference Guide
        SectionTitle(s.t('touch_guide')),
        const SizedBox(height: 8),
        T02Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t('touch_note'),
                style: TextStyle(fontSize: 11.5, color: p.textMuted),
              ),
              const SizedBox(height: 10),
              _GestureRow(
                gesture: s.isAr ? 'ضغطة واحدة (L أو R)' : '1× Tap (L / R)',
                action: s.isAr
                    ? 'تشغيل / إيقاف أو رد / إنهاء مكالمة'
                    : 'Play / Pause • Answer / End call',
              ),
              _GestureRow(
                gesture: s.isAr ? 'ضغطتين (R / L)' : '2× Tap (R / L)',
                action: s.isAr ? 'التراك التالي / السابق' : 'Next / Previous track',
              ),
              _GestureRow(
                gesture: s.isAr ? '3 ضغطات (R / L)' : '3× Tap (R / L)',
                action: s.isAr ? 'رفع الصوت / خفض الصوت' : 'Volume Up / Volume Down',
              ),
              _GestureRow(
                gesture: s.isAr ? 'ضغطة طويلة 2 ثانية' : 'Hold 2s',
                action: s.isAr ? 'رفض المكالمة الواردة' : 'Reject incoming call',
              ),
              _GestureRow(
                gesture: s.isAr ? 'ضغطة طويلة 3 ثواني' : 'Hold 3s',
                action: s.isAr ? 'تشغيل المساعد الصوتي' : 'Voice Assistant',
              ),
              _GestureRow(
                gesture: s.isAr ? 'ضغطة طويلة 5 ثواني' : 'Hold 5s',
                action: s.isAr ? 'إغلاق السماعة يدوياً' : 'Manual power off',
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Usage Stats & Battery Health
        SectionTitle(
          s.t('usage_section'),
          trailing: TextButton(
            onPressed: ctrl.clearUsage,
            child: Text(
              s.t('clear_stats'),
              style: TextStyle(fontSize: 11.5, color: p.coral),
            ),
          ),
        ),
        const SizedBox(height: 8),
        T02Card(
          child: Column(
            children: [
              Row(
                children: [
                  _MiniStat(
                    label: s.t('sessions_count'),
                    value: ctrl.demoMode && ctrl.usageSessions.isEmpty
                        ? '14'
                        : '${ctrl.usageSessions.length}',
                  ),
                  _MiniStat(
                    label: s.t('today_time'),
                    value: ctrl.demoMode && ctrl.todayUsageSeconds == 0
                        ? '1h 14m'
                        : _formatMinutes(ctrl.todayUsageSeconds),
                  ),
                  _MiniStat(
                    label: s.t('total_time'),
                    value: ctrl.demoMode && ctrl.totalUsageSeconds == 0
                        ? '7h 54m'
                        : _formatMinutes(ctrl.totalUsageSeconds),
                  ),
                  _MiniStat(
                    label: s.t('drain_rate'),
                    value: drain != null ? '${drain.toStringAsFixed(0)}%/h' : '—',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              UsageBarChart(minutes: ctrl.last7DaysMinutes, height: 92),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Technical Honesty Footer
        T02Card(
          borderColor: p.blue.withValues(alpha: 0.35),
          color: p.blue.withValues(alpha: 0.06),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.verified_user_outlined, color: p.blue, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('honesty_title'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.t('honesty_body'),
                      style: TextStyle(fontSize: 11.5, color: p.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _editAlias(BuildContext context) async {
    final c = TextEditingController(text: ctrl.alias);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('alias_label')),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text),
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    c.dispose();
    if (res != null) await ctrl.setAlias(res);
  }
}

class _SelectPill extends StatelessWidget {
  const _SelectPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.mint : p.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? p.mint : p.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? const Color(0xFF061511) : p.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _GestureRow extends StatelessWidget {
  const _GestureRow({required this.gesture, required this.action});
  final String gesture;
  final String action;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: p.surfaceElevated,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              gesture,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: p.mint,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              action,
              style: TextStyle(fontSize: 12, color: p.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: p.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: p.textMuted),
          ),
        ],
      ),
    );
  }
}
