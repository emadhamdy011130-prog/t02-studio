import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:t02_studio/theme/t02_theme.dart';

/// Interactive custom-painted Inkax T02 earbuds & charging case illustration.
/// Supports gentle hover animation, ambient glow, L/R ping ripples, and tap-to-ping.
class EarbudsHeroView extends StatefulWidget {
  const EarbudsHeroView({
    super.key,
    required this.connected,
    this.chargingCase = false,
    this.pingLeft = false,
    this.pingRight = false,
    this.height = 198,
    this.onTapLeft,
    this.onTapRight,
  });

  final bool connected;
  final bool chargingCase;
  final bool pingLeft;
  final bool pingRight;
  final double height;
  final VoidCallback? onTapLeft;
  final VoidCallback? onTapRight;

  @override
  State<EarbudsHeroView> createState() => _EarbudsHeroViewState();
}

class _EarbudsHeroViewState extends State<EarbudsHeroView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) => CustomPaint(
              size: Size.infinite,
              painter: _T02Painter(
                phase: _ctrl.value,
                connected: widget.connected,
                chargingCase: widget.chargingCase,
                pingLeft: widget.pingLeft,
                pingRight: widget.pingRight,
                palette: p,
              ),
            ),
          ),
          if (widget.onTapLeft != null || widget.onTapRight != null)
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: widget.onTapLeft,
                    child: const SizedBox.expand(),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: widget.onTapRight,
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _T02Painter extends CustomPainter {
  _T02Painter({
    required this.phase,
    required this.connected,
    required this.chargingCase,
    required this.pingLeft,
    required this.pingRight,
    required this.palette,
  });

  final double phase;
  final bool connected;
  final bool chargingCase;
  final bool pingLeft;
  final bool pingRight;
  final T02Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final s = size.height / 200.0;
    final floatY = math.sin(phase * 2 * math.pi) * (connected ? 5.0 * s : 2.0 * s);

    // Ambient radial glow behind hardware
    final haloColor = connected ? palette.mint : palette.blue;
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          haloColor.withValues(alpha: connected ? 0.24 : 0.08),
          haloColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: 112 * s));
    canvas.drawCircle(Offset(cx, cy), 112 * s, haloPaint);

    // Subtle concentric studio rings
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = (connected ? palette.mint : palette.textMuted)
          .withValues(alpha: connected ? 0.14 : 0.08);
    canvas.drawCircle(Offset(cx, cy), 84 * s, ringPaint);
    canvas.drawCircle(
      Offset(cx, cy),
      (102 + math.sin(phase * 2 * math.pi) * 2.5) * s,
      ringPaint,
    );

    // Ground contact shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: palette.isDark ? 0.45 : 0.14)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 12 * s);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy + 72 * s), width: 170 * s, height: 18 * s),
      shadowPaint,
    );

    // Ping pulse rings
    final leftCenter = Offset(cx - 72 * s, cy - 16 * s + floatY);
    final rightCenter = Offset(cx + 72 * s, cy - 16 * s - floatY * 0.6);
    if (pingLeft) _drawPingRipples(canvas, leftCenter, s);
    if (pingRight) _drawPingRipples(canvas, rightCenter, s);

    // Draw sleek glossy earbuds
    _drawEarbud(canvas, leftCenter, s, isLeft: true);
    _drawEarbud(canvas, rightCenter, s, isLeft: false);

    // Charging case centered slightly forward
    _drawCase(canvas, Offset(cx, cy + 28 * s), s);
  }

  void _drawPingRipples(Canvas canvas, Offset center, double s) {
    for (int i = 0; i < 3; i++) {
      final t = (phase * 2.2 + i * 0.33) % 1.0;
      final r = (18 + t * 58) * s;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4 * s
        ..color = palette.amber.withValues(alpha: (1.0 - t) * 0.85);
      canvas.drawCircle(center, r, paint);
    }
  }

  void _drawEarbud(Canvas canvas, Offset center, double s, {required bool isLeft}) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate((isLeft ? -0.14 : 0.14));

    final bodyGrad = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: const [
        Color(0xFFFFFFFF),
        Color(0xFFEDF1F7),
        Color(0xFFC8D2E1),
      ],
      stops: const [0.0, 0.55, 1.0],
    );

    final budPaint = Paint()
      ..shader = bodyGrad.createShader(
        Rect.fromCenter(center: Offset.zero, width: 56 * s, height: 112 * s),
      );

    // Stem
    final stemX = isLeft ? -11 * s : -7 * s;
    final stemRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(stemX, -8 * s, 18 * s, 68 * s),
      topLeft: Radius.circular(6 * s),
      topRight: Radius.circular(6 * s),
      bottomLeft: Radius.circular(9 * s),
      bottomRight: Radius.circular(9 * s),
    );
    canvas.drawRRect(stemRect, budPaint);

    // Bottom silver charging contact ring
    final capPaint = Paint()..color = const Color(0xFF9AA7B9);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(stemX + 1.5 * s, 53 * s, 15 * s, 7 * s),
        Radius.circular(3.5 * s),
      ),
      capPaint,
    );

    // Acoustic head
    final headOffset = isLeft ? 10 * s : -10 * s;
    final headRect = Rect.fromCenter(
      center: Offset(headOffset, -20 * s),
      width: 48 * s,
      height: 40 * s,
    );
    canvas.drawOval(headRect, budPaint);

    // Earbud speaker grill mesh
    final grillCenter = Offset(isLeft ? 28 * s : -28 * s, -21 * s);
    final grillPaint = Paint()..color = const Color(0xFF1A202B);
    canvas.drawOval(
      Rect.fromCenter(center: grillCenter, width: 13 * s, height: 18 * s),
      grillPaint,
    );

    // Optical sensor dot
    final sensorCenter = Offset(headOffset * 0.55, -20 * s);
    canvas.drawCircle(sensorCenter, 4.2 * s, Paint()..color = const Color(0xFF202736));

    // Specular glossy highlight arc
    final gloss = Paint()
      ..color = Colors.white.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(stemX + 4.5 * s, 6 * s),
      Offset(stemX + 4.5 * s, 44 * s),
      gloss,
    );

    // Status LED micro dot on stem
    final ledColor = (isLeft ? pingLeft : pingRight)
        ? palette.amber
        : (connected ? palette.mint : const Color(0xFF8A94A6));
    if (connected || (isLeft ? pingLeft : pingRight)) {
      canvas.drawCircle(
        Offset(stemX + 9 * s, 42 * s),
        6 * s,
        Paint()
          ..color = ledColor.withValues(alpha: 0.35)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * s),
      );
    }
    canvas.drawCircle(Offset(stemX + 9 * s, 42 * s), 2.5 * s, Paint()..color = ledColor);

    canvas.restore();
  }

  void _drawCase(Canvas canvas, Offset center, double s) {
    final w = 96 * s;
    final h = 68 * s;
    final rect = Rect.fromCenter(center: center, width: w, height: h);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(24 * s));

    final caseGrad = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: const [
        Color(0xFFFFFFFF),
        Color(0xFFE6ECF4),
        Color(0xFFC2CCDC),
      ],
    );

    canvas.drawRRect(rrect, Paint()..shader = caseGrad.createShader(rect));

    // Subtle crisp outline for light mode contrast
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.black.withValues(alpha: 0.08),
    );

    // Lid seam & thumb notch
    final seamY = center.dy - 9 * s;
    canvas.drawLine(
      Offset(rect.left + 8 * s, seamY),
      Offset(rect.right - 8 * s, seamY),
      Paint()
        ..color = const Color(0xFF98A4B6).withValues(alpha: 0.55)
        ..strokeWidth = 1.4 * s,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(center.dx, seamY + 1.5 * s), width: 22 * s, height: 4.5 * s),
        Radius.circular(3 * s),
      ),
      Paint()..color = const Color(0xFFAAB5C6),
    );

    // Front case LED
    final ledColor = chargingCase
        ? palette.amber
        : (connected ? palette.mint : const Color(0xFF8A94A6));
    final pulse = chargingCase ? (0.55 + 0.45 * math.sin(phase * 4 * math.pi)) : 1.0;
    canvas.drawCircle(
      Offset(center.dx, center.dy + 13 * s),
      7 * s,
      Paint()
        ..color = ledColor.withValues(alpha: 0.35 * pulse)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * s),
    );
    canvas.drawCircle(
      Offset(center.dx, center.dy + 13 * s),
      3.0 * s,
      Paint()..color = ledColor.withValues(alpha: pulse),
    );
  }

  @override
  bool shouldRepaint(covariant _T02Painter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.connected != connected ||
      oldDelegate.chargingCase != chargingCase ||
      oldDelegate.pingLeft != pingLeft ||
      oldDelegate.pingRight != pingRight ||
      oldDelegate.palette != palette;
}
