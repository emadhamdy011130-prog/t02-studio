import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:t02_studio/theme/t02_theme.dart';

/// Animated Bluetooth RSSI sonar radar with sweeping beam and proximity dot.
class BleRadarView extends StatefulWidget {
  const BleRadarView({
    super.key,
    required this.scanning,
    this.rssi,
    this.size = 230,
  });

  final bool scanning;
  final int? rssi;
  final double size;

  @override
  State<BleRadarView> createState() => _BleRadarViewState();
}

class _BleRadarViewState extends State<BleRadarView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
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
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) => CustomPaint(
          painter: _RadarPainter(
            angle: widget.scanning ? _ctrl.value * 2 * math.pi : 0.7,
            pulse: _ctrl.value,
            scanning: widget.scanning,
            rssi: widget.rssi,
            palette: p,
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.angle,
    required this.pulse,
    required this.scanning,
    required this.rssi,
    required this.palette,
  });

  final double angle;
  final double pulse;
  final bool scanning;
  final int? rssi;
  final T02Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final maxR = size.width / 2 - 8;

    // Subtle radar disc
    canvas.drawCircle(
      c,
      maxR,
      Paint()
        ..color = palette.surfaceElevated.withValues(alpha: palette.isDark ? 0.55 : 0.8),
    );

    // Concentric range rings
    for (int i = 1; i <= 4; i++) {
      final r = maxR * (i / 4);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = palette.mint.withValues(alpha: i == 4 ? 0.30 : 0.14),
      );
    }

    // Crosshairs
    final crossPaint = Paint()
      ..color = palette.border
      ..strokeWidth = 1;
    canvas.drawLine(Offset(c.dx - maxR, c.dy), Offset(c.dx + maxR, c.dy), crossPaint);
    canvas.drawLine(Offset(c.dx, c.dy - maxR), Offset(c.dx, c.dy + maxR), crossPaint);

    // Sweep cone
    if (scanning || rssi != null) {
      final sweepColor = rssi == null ? palette.blue : palette.mint;
      final sweep = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 0.45,
        colors: [
          sweepColor.withValues(alpha: 0.0),
          sweepColor.withValues(alpha: scanning ? 0.34 : 0.12),
        ],
        transform: GradientRotation(angle - math.pi * 0.45),
      );
      canvas.drawCircle(
        c,
        maxR,
        Paint()..shader = sweep.createShader(Rect.fromCircle(center: c, radius: maxR)),
      );
      final lineEnd = Offset(c.dx + math.cos(angle) * maxR, c.dy + math.sin(angle) * maxR);
      canvas.drawLine(
        c,
        lineEnd,
        Paint()
          ..color = sweepColor.withValues(alpha: 0.85)
          ..strokeWidth = 1.6,
      );
    }

    // Phone center node
    canvas.drawCircle(c, 5.5, Paint()..color = palette.textPrimary);
    canvas.drawCircle(
      c,
      9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = palette.textPrimary.withValues(alpha: 0.3),
    );

    // Earbuds beacon mapped by RSSI (-35 very close -> 0.18r, -95 far -> 0.88r)
    if (rssi != null) {
      final clamped = rssi!.clamp(-98, -32);
      final norm = ((-clamped - 32) / (98 - 32)).clamp(0.14, 0.90);
      final targetR = maxR * norm;
      final targetPos = Offset(
        c.dx + math.cos(-math.pi / 3) * targetR,
        c.dy + math.sin(-math.pi / 3) * targetR,
      );
      final beaconColor = clamped >= -58
          ? palette.mint
          : (clamped >= -76 ? palette.amber : palette.coral);

      final ringR = 8 + pulse * 18;
      canvas.drawCircle(
        targetPos,
        ringR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = beaconColor.withValues(alpha: (1 - pulse) * 0.8),
      );
      canvas.drawCircle(
        targetPos,
        7.5,
        Paint()..color = beaconColor,
      );
      canvas.drawCircle(
        targetPos,
        3,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      oldDelegate.angle != angle ||
      oldDelegate.pulse != pulse ||
      oldDelegate.scanning != scanning ||
      oldDelegate.rssi != rssi ||
      oldDelegate.palette != palette;
}

class RssiSparkline extends StatelessWidget {
  const RssiSparkline({super.key, required this.values, this.height = 52});
  final List<int> values;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SparklinePainter(values: values, palette: p),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({required this.values, required this.palette});
  final List<int> values;
  final T02Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) {
      canvas.drawLine(
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
        Paint()
          ..color = palette.border
          ..strokeWidth = 1.2,
      );
      return;
    }

    final pts = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? size.width / 2
          : (i / (values.length - 1)) * size.width;
      final norm = ((values[i].clamp(-100, -30) + 100) / 70.0).clamp(0.0, 1.0);
      final y = size.height - 6 - norm * (size.height - 12);
      pts.add(Offset(x, y));
    }

    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }

    final fill = Path.from(path)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette.mint.withValues(alpha: 0.25),
            palette.mint.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = palette.mint,
    );
    canvas.drawCircle(pts.last, 3.8, Paint()..color = palette.mint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.palette != palette;
}
