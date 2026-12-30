import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:t02_studio/l10n/strings.dart';
import 'package:t02_studio/screens/find_screen.dart';
import 'package:t02_studio/screens/home_screen.dart';
import 'package:t02_studio/screens/scanner_screen.dart';
import 'package:t02_studio/screens/settings_screen.dart';
import 'package:t02_studio/screens/sound_screen.dart';
import 'package:t02_studio/state/t02_controller.dart';
import 'package:t02_studio/theme/t02_theme.dart';
import 'package:t02_studio/widgets/t02_components.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.ctrl});
  final T02Controller ctrl;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    final s = T02Strings(ctrl.lang);

    final screens = [
      HomeScreen(ctrl: ctrl, s: s),
      SoundScreen(ctrl: ctrl, s: s),
      FindScreen(ctrl: ctrl, s: s),
      ScannerScreen(ctrl: ctrl, s: s),
      SettingsScreen(ctrl: ctrl, s: s),
    ];

    final items = [
      (icon: Icons.headphones_rounded, label: s.t('nav_home')),
      (icon: Icons.graphic_eq_rounded, label: s.t('nav_sound')),
      (icon: Icons.radar_rounded, label: s.t('nav_find')),
      (icon: Icons.memory_rounded, label: s.t('nav_scanner')),
      (icon: Icons.tune_rounded, label: s.t('nav_settings')),
    ];

    return Directionality(
      textDirection: s.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: p.bg,
        body: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  if (ctrl.demoMode)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      color: p.amber.withValues(alpha: 0.16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: p.amber,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              s.t('demo_banner'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: p.amber,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: IndexedStack(
                      index: ctrl.currentTab,
                      children: screens,
                    ),
                  ),
                ],
              ),
            ),

            // Floating bottom pill navigation bar
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.surface.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: p.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: p.isDark ? 0.45 : 0.12,
                          ),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: List.generate(items.length, (i) {
                        final selected = ctrl.currentTab == i;
                        final it = items[i];
                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              ctrl.setTab(i);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: selected
                                    ? p.mintSoft
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    it.icon,
                                    size: 20,
                                    color: selected ? p.mint : p.textMuted,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    it.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w500,
                                      color: selected ? p.mint : p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),

            // Interactive in-app AirPods-style pop-up preview
            if (ctrl.showInAppPopup)
              Positioned.fill(
                child: T02PopupOverlay(
                  alias: ctrl.alias,
                  battery: ctrl.effectiveBattery,
                  strings: s,
                  demoMode: ctrl.demoMode,
                  onClose: ctrl.closeInAppPopup,
                  onLaunchNative: () {
                    ctrl.closeInAppPopup();
                    ctrl.showNativePopup();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
