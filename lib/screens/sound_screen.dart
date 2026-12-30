import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:t02_studio/l10n/strings.dart';
import 'package:t02_studio/state/t02_controller.dart';
import 'package:t02_studio/theme/t02_theme.dart';
import 'package:t02_studio/widgets/eq_curve_painter.dart';
import 'package:t02_studio/widgets/t02_components.dart';

class SoundScreen extends StatelessWidget {
  const SoundScreen({super.key, required this.ctrl, required this.s});
  final T02Controller ctrl;
  final T02Strings s;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    final audio = ctrl.audio;
    final balPct = (audio.balance * 100).round();
    final balText = balPct == 0
        ? s.t('balance_center')
        : (balPct < 0 ? 'L ${balPct.abs()}%' : 'R $balPct%');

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
                    s.t('sound_title'),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${audio.engine} • Session #${audio.sessionId}',
                    style: TextStyle(fontSize: 11.5, color: p.textMuted),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: s.t('eq_reattach'),
              onPressed: () {
                HapticFeedback.selectionClick();
                ctrl.reattachAudio();
              },
              icon: const Icon(Icons.sync_rounded),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Interactive 8-Band EQ Curve Card
        T02Card(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
          borderColor: audio.enabled
              ? p.mint.withValues(alpha: 0.28)
              : p.border,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    Icon(
                      Icons.graphic_eq_rounded,
                      color: audio.enabled ? p.mint : p.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.t('eq_master'),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    Switch(
                      value: audio.enabled,
                      onChanged: (v) =>
                          ctrl.updateAudio(audio.copyWith(enabled: v)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              InteractiveEqCurve(
                bands: audio.bands,
                enabled: audio.enabled,
                height: 220,
                onBandChanged: (i, val) => ctrl.setBandGain(i, val),
              ),
              const SizedBox(height: 6),
              // Numeric readout strip
              Row(
                children: List.generate(audio.bands.length, (i) {
                  final v = audio.bands[i];
                  return Expanded(
                    child: Text(
                      '${v >= 0 ? '+' : ''}${v.toStringAsFixed(0)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: v.abs() > 0.1 && audio.enabled
                            ? p.mint
                            : p.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Presets Carousel + Save Custom
        SectionTitle(
          s.t('presets'),
          trailing: TextButton.icon(
            onPressed: () => _showSavePresetDialog(context),
            icon: const Icon(Icons.bookmark_add_outlined, size: 17),
            label: Text(s.t('save_preset'), style: const TextStyle(fontSize: 12)),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: ctrl.allPresets.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final preset = ctrl.allPresets[idx];
              final selected = ctrl.activePresetId == preset.id;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  ctrl.applyPreset(preset);
                },
                onLongPress: preset.isCustom
                    ? () => ctrl.deleteCustomPreset(preset.id)
                    : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? p.mint : p.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: selected ? p.mint : p.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        s.isAr ? preset.nameAr : preset.nameEn,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? const Color(0xFF061511)
                              : p.textPrimary,
                        ),
                      ),
                      if (preset.isCustom) ...[
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => ctrl.deleteCustomPreset(preset.id),
                          child: Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: selected
                                ? const Color(0xFF061511)
                                : p.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 18),

        // Audio Effect Modules
        T02Card(
          child: Column(
            children: [
              _EffectSlider(
                icon: Icons.speaker_rounded,
                label: s.t('bass_boost'),
                valueText: '${(audio.bassBoost / 10).round()}%',
                value: audio.bassBoost.toDouble(),
                min: 0,
                max: 1000,
                enabled: audio.enabled && audio.supportsBassBoost,
                onChanged: (v) => ctrl.updateAudio(
                  audio.copyWith(bassBoost: v.round()),
                  presetId: 'custom',
                ),
              ),
              Divider(color: p.border, height: 18),
              _EffectSlider(
                icon: Icons.surround_sound_rounded,
                label: s.t('virtualizer'),
                valueText: '${(audio.virtualizer / 10).round()}%',
                value: audio.virtualizer.toDouble(),
                min: 0,
                max: 1000,
                enabled: audio.enabled && audio.supportsVirtualizer,
                onChanged: (v) => ctrl.updateAudio(
                  audio.copyWith(virtualizer: v.round()),
                  presetId: 'custom',
                ),
              ),
              Divider(color: p.border, height: 18),
              _EffectSlider(
                icon: Icons.bolt_rounded,
                label: s.t('loudness'),
                valueText: '+${(audio.loudnessMb / 100).toStringAsFixed(1)} dB',
                value: audio.loudnessMb.toDouble(),
                min: 0,
                max: 1000,
                enabled: audio.enabled && audio.supportsLoudness,
                onChanged: (v) => ctrl.updateAudio(
                  audio.copyWith(loudnessMb: v.round()),
                  presetId: 'custom',
                ),
              ),
              Divider(color: p.border, height: 18),
              _EffectSlider(
                icon: Icons.compare_arrows_rounded,
                label: s.t('balance'),
                valueText: balText,
                value: audio.balance,
                min: -1.0,
                max: 1.0,
                enabled: audio.enabled && audio.supportsBalance,
                onChanged: (v) => ctrl.updateAudio(
                  audio.copyWith(balance: (v * 20).round() / 20.0),
                ),
              ),
              if (!audio.supportsBalance)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    s.t('balance_unavailable'),
                    style: TextStyle(fontSize: 10.5, color: p.amber),
                  ),
                ),
              Divider(color: p.border, height: 18),
              Row(
                children: [
                  Icon(Icons.shield_moon_outlined, size: 19, color: p.mint),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.t('limiter'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  Switch(
                    value: audio.limiter,
                    onChanged: (v) =>
                        ctrl.updateAudio(audio.copyWith(limiter: v)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Driver Tone Test Lab
        SectionTitle(
          s.t('tone_lab'),
          trailing: ctrl.activeToneMode != null
              ? TextButton.icon(
                  onPressed: ctrl.stopTone,
                  icon: Icon(Icons.stop_circle_rounded, color: p.coral, size: 18),
                  label: Text(
                    s.t('tone_stop'),
                    style: TextStyle(color: p.coral, fontSize: 12),
                  ),
                )
              : null,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _ToneButton(
              label: s.t('tone_left'),
              icon: Icons.arrow_back_rounded,
              active: ctrl.activeToneMode == 'test_left',
              onTap: () => ctrl.playTone('test_left'),
            ),
            _ToneButton(
              label: s.t('tone_right'),
              icon: Icons.arrow_forward_rounded,
              active: ctrl.activeToneMode == 'test_right',
              onTap: () => ctrl.playTone('test_right'),
            ),
            _ToneButton(
              label: s.t('tone_stereo'),
              icon: Icons.headphones_rounded,
              active: ctrl.activeToneMode == 'test_stereo',
              onTap: () => ctrl.playTone('test_stereo'),
            ),
            _ToneButton(
              label: s.t('tone_bass'),
              icon: Icons.waves_rounded,
              active: ctrl.activeToneMode == 'test_bass',
              onTap: () => ctrl.playTone('test_bass'),
            ),
            _ToneButton(
              label: s.t('tone_sweep'),
              icon: Icons.trending_up_rounded,
              active: ctrl.activeToneMode == 'test_sweep',
              onTap: () => ctrl.playTone('test_sweep'),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _showSavePresetDialog(BuildContext context) async {
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('save_preset')),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: InputDecoration(hintText: s.t('preset_name_hint')),
        ),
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
    if (name != null && name.trim().isNotEmpty) {
      await ctrl.saveCustomPreset(name);
    }
  }
}

class _EffectSlider extends StatelessWidget {
  const _EffectSlider({
    required this.icon,
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.enabled,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final bool enabled;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: p.mint),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
              Text(
                valueText,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: p.mint,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: enabled ? onChanged : null,
          ),
        ],
      ),
    );
  }
}

class _ToneButton extends StatelessWidget {
  const _ToneButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    return Material(
      color: active ? p.mint : p.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: active ? p.mint : p.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: active ? const Color(0xFF061511) : p.mint,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: active ? const Color(0xFF061511) : p.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
