import 'package:material_ui/material_ui.dart';
import 'package:t02_studio/l10n/strings.dart';
import 'package:t02_studio/models/t02_models.dart';
import 'package:t02_studio/theme/t02_theme.dart';
import 'package:t02_studio/widgets/earbuds_hero_painter.dart';

class T02Card extends StatelessWidget {
  const T02Card({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
    this.color,
    this.radius = 22,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final Color? color;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor ?? p.border, width: 1),
    );
    return Material(
      color: color ?? p.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              customBorder: shape,
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
  }
}

class T02Chip extends StatelessWidget {
  const T02Chip({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.filled = false,
  });

  final String label;
  final IconData? icon;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    final c = color ?? p.mint;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: filled ? c.withValues(alpha: 0.16) : p.surfaceElevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: filled ? c.withValues(alpha: 0.45) : p.border,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: c),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: filled ? c : p.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              color: p.textPrimary,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class BatteryPodTile extends StatelessWidget {
  const BatteryPodTile({
    super.key,
    required this.label,
    required this.level,
    required this.icon,
    this.charging = false,
  });

  final String label;
  final int level;
  final IconData icon;
  final bool charging;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    final hasValue = level >= 0 && level <= 100;
    final barColor = !hasValue
        ? p.textMuted
        : level <= 20
            ? p.coral
            : level <= 45
                ? p.amber
                : p.mint;

    return T02Card(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: hasValue ? barColor : p.textMuted),
              const Spacer(),
              if (charging)
                Icon(Icons.bolt_rounded, size: 15, color: p.amber),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            hasValue ? '$level%' : '—',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: p.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: hasValue ? level / 100.0 : 0,
              minHeight: 5,
              backgroundColor: p.border,
              valueColor: AlwaysStoppedAnimation(barColor),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: p.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class UsageBarChart extends StatelessWidget {
  const UsageBarChart({super.key, required this.minutes, this.height = 96});
  final List<double> minutes;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    final maxVal = minutes.fold<double>(30, (m, v) => v > m ? v : m);
    final labels = const ['6d', '5d', '4d', '3d', '2d', '1d', 'Now'];
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(minutes.length, (i) {
          final frac = (minutes[i] / maxVal).clamp(0.06, 1.0);
          final isToday = i == minutes.length - 1;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: FractionallySizedBox(
                      heightFactor: frac,
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: isToday
                              ? p.mint
                              : (minutes[i] > 0
                                  ? p.mint.withValues(alpha: 0.35)
                                  : p.surfaceElevated),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 9.5,
                      color: isToday ? p.mint : p.textMuted,
                      fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Interactive in-app AirPods-style pop-up overlay card matching native PopupActivity.
class T02PopupOverlay extends StatelessWidget {
  const T02PopupOverlay({
    super.key,
    required this.alias,
    required this.battery,
    required this.strings,
    required this.demoMode,
    required this.onClose,
    required this.onLaunchNative,
  });

  final String alias;
  final BatterySnapshot battery;
  final T02Strings strings;
  final bool demoMode;
  final VoidCallback onClose;
  final VoidCallback onLaunchNative;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    return GestureDetector(
      onTap: onClose,
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.62),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
            child: GestureDetector(
              onTap: () {},
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 1, end: 0),
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                builder: (context, v, child) => Transform.translate(
                  offset: Offset(0, v * 120),
                  child: Opacity(opacity: 1 - v * 0.7, child: child),
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: p.mint.withValues(alpha: 0.35)),
                    boxShadow: [
                      BoxShadow(
                        color: p.mint.withValues(alpha: 0.14),
                        blurRadius: 34,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: p.textMuted.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      const SizedBox(height: 12),
                      T02Chip(
                        label: demoMode
                            ? 'INKAX T02 • DEMO'
                            : 'INKAX T02 • ${battery.source.toUpperCase()}',
                        icon: Icons.bluetooth_connected_rounded,
                        filled: true,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        alias,
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: p.textPrimary,
                        ),
                      ),
                      EarbudsHeroView(
                        connected: true,
                        chargingCase: battery.chargingCase,
                        height: 146,
                      ),
                      if (battery.hasSplit)
                        Row(
                          children: [
                            Expanded(
                              child: BatteryPodTile(
                                label: strings.t('battery_left'),
                                level: battery.left,
                                icon: Icons.headphones_rounded,
                                charging: battery.chargingLeft,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: BatteryPodTile(
                                label: strings.t('battery_right'),
                                level: battery.right,
                                icon: Icons.headphones_rounded,
                                charging: battery.chargingRight,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: BatteryPodTile(
                                label: strings.t('battery_case'),
                                level: battery.caseLevel,
                                icon: Icons.charging_station_rounded,
                                charging: battery.chargingCase,
                              ),
                            ),
                          ],
                        )
                      else
                        BatteryPodTile(
                          label: strings.t('battery_single'),
                          level: battery.primary,
                          icon: Icons.battery_charging_full_rounded,
                        ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: onClose,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                side: BorderSide(color: p.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                strings.t('cancel'),
                                style: TextStyle(color: p.textPrimary),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: FilledButton.icon(
                              onPressed: onLaunchNative,
                              icon: const Icon(Icons.open_in_new_rounded, size: 17),
                              label: Text(
                                strings.isAr ? 'تشغيل الكارت الأصلي' : 'Launch Native Card',
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: p.mint,
                                foregroundColor: const Color(0xFF061511),
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
