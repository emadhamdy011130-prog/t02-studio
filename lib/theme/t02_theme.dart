import 'package:material_ui/material_ui.dart';
import 'package:t02_studio/models/t02_models.dart';

/// Semantic color tokens for Obsidian Studio, AMOLED Black, and Studio Light themes.
@immutable
class T02Palette extends ThemeExtension<T02Palette> {
  const T02Palette({
    required this.bg,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.mint,
    required this.mintSoft,
    required this.amber,
    required this.coral,
    required this.blue,
    required this.isDark,
  });

  final Color bg;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textMuted;
  final Color mint;
  final Color mintSoft;
  final Color amber;
  final Color coral;
  final Color blue;
  final bool isDark;

  static const obsidian = T02Palette(
    bg: Color(0xFF0B0D11),
    surface: Color(0xFF13171F),
    surfaceElevated: Color(0xFF1C222D),
    border: Color(0x1FFFFFFF),
    textPrimary: Color(0xFFF2F5F9),
    textMuted: Color(0xFF8A94A6),
    mint: Color(0xFF00E5B0),
    mintSoft: Color(0x1E00E5B0),
    amber: Color(0xFFFFB84D),
    coral: Color(0xFFFF5C6C),
    blue: Color(0xFF4DA3FF),
    isDark: true,
  );

  static const amoled = T02Palette(
    bg: Color(0xFF000000),
    surface: Color(0xFF0C0E12),
    surfaceElevated: Color(0xFF161A22),
    border: Color(0x22FFFFFF),
    textPrimary: Color(0xFFF5F7FA),
    textMuted: Color(0xFF8791A3),
    mint: Color(0xFF00E5B0),
    mintSoft: Color(0x2000E5B0),
    amber: Color(0xFFFFB84D),
    coral: Color(0xFFFF5C6C),
    blue: Color(0xFF5CA8FF),
    isDark: true,
  );

  static const light = T02Palette(
    bg: Color(0xFFF3F6FA),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFE9EEF6),
    border: Color(0x140E1726),
    textPrimary: Color(0xFF0F1724),
    textMuted: Color(0xFF5D6B82),
    mint: Color(0xFF00A881),
    mintSoft: Color(0x1A00A881),
    amber: Color(0xFFD98200),
    coral: Color(0xFFE03E4F),
    blue: Color(0xFF2B7CE9),
    isDark: false,
  );

  static T02Palette of(BuildContext context) =>
      Theme.of(context).extension<T02Palette>() ?? obsidian;

  @override
  T02Palette copyWith({
    Color? bg,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? textPrimary,
    Color? textMuted,
    Color? mint,
    Color? mintSoft,
    Color? amber,
    Color? coral,
    Color? blue,
    bool? isDark,
  }) =>
      T02Palette(
        bg: bg ?? this.bg,
        surface: surface ?? this.surface,
        surfaceElevated: surfaceElevated ?? this.surfaceElevated,
        border: border ?? this.border,
        textPrimary: textPrimary ?? this.textPrimary,
        textMuted: textMuted ?? this.textMuted,
        mint: mint ?? this.mint,
        mintSoft: mintSoft ?? this.mintSoft,
        amber: amber ?? this.amber,
        coral: coral ?? this.coral,
        blue: blue ?? this.blue,
        isDark: isDark ?? this.isDark,
      );

  @override
  T02Palette lerp(ThemeExtension<T02Palette>? other, double t) {
    if (other is! T02Palette) return this;
    return T02Palette(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      mint: Color.lerp(mint, other.mint, t)!,
      mintSoft: Color.lerp(mintSoft, other.mintSoft, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      coral: Color.lerp(coral, other.coral, t)!,
      blue: Color.lerp(blue, other.blue, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

ThemeData buildT02Theme(AppThemePreset preset) {
  final p = switch (preset) {
    AppThemePreset.obsidian => T02Palette.obsidian,
    AppThemePreset.amoled => T02Palette.amoled,
    AppThemePreset.light => T02Palette.light,
  };
  final brightness = p.isDark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.mint,
    onPrimary: const Color(0xFF061511),
    secondary: p.blue,
    onSecondary: Colors.white,
    error: p.coral,
    onError: Colors.white,
    surface: p.surface,
    onSurface: p.textPrimary,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    extensions: [p],
    dividerColor: p.border,
    sliderTheme: SliderThemeData(
      activeTrackColor: p.mint,
      inactiveTrackColor: p.border,
      thumbColor: p.mint,
      overlayColor: p.mintSoft,
      trackHeight: 4,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? const Color(0xFF061511) : p.textMuted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? p.mint : p.surfaceElevated,
      ),
      trackOutlineColor: WidgetStateProperty.all(p.border),
    ),
  );
}
