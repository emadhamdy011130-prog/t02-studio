import 'package:material_ui/material_ui.dart';
import 'package:t02_studio/models/t02_models.dart';
import 'package:t02_studio/theme/t02_theme.dart';

/// Interactive 8-band frequency response graph.
/// Users can tap or drag vertically across any frequency column to sculpt the EQ live.
class InteractiveEqCurve extends StatefulWidget {
  const InteractiveEqCurve({
    super.key,
    required this.bands,
    required this.enabled,
    required this.onBandChanged,
    this.height = 228,
  });

  final List<double> bands;
  final bool enabled;
  final void Function(int index, double valueDb) onBandChanged;
  final double height;

  @override
  State<InteractiveEqCurve> createState() => _InteractiveEqCurveState();
}

class _InteractiveEqCurveState extends State<InteractiveEqCurve> {
  int? _draggingIndex;

  void _handleTouch(Offset localPos, Size size, {required bool lockIndex}) {
    if (!widget.enabled) return;
    const padX = 24.0;
    const padTop = 24.0;
    const padBottom = 34.0;
    final usableW = (size.width - padX * 2).clamp(1.0, double.infinity);
    final usableH = (size.height - padTop - padBottom).clamp(1.0, double.infinity);

    final idx = (!lockIndex && _draggingIndex != null)
        ? _draggingIndex!
        : (((localPos.dx - padX) / usableW) * (widget.bands.length - 1))
            .round()
            .clamp(0, widget.bands.length - 1);
    _draggingIndex = idx;

    final ratio = ((localPos.dy - padTop) / usableH).clamp(0.0, 1.0);
    final rawDb = 12.0 - ratio * 24.0;
    final snapped = (rawDb * 2).round() / 2.0; // 0.5 dB steps
    widget.onBandChanged(idx, snapped.clamp(-12.0, 12.0));
  }

  @override
  Widget build(BuildContext context) {
    final p = T02Palette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, widget.height);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            _handleTouch(d.localPosition, size, lockIndex: true);
            setState(() => _draggingIndex = null);
          },
          onPanStart: (d) {
            _handleTouch(d.localPosition, size, lockIndex: true);
            setState(() {});
          },
          onPanUpdate: (d) => _handleTouch(d.localPosition, size, lockIndex: false),
          onPanEnd: (_) => setState(() => _draggingIndex = null),
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: CustomPaint(
              painter: _EqCurvePainter(
                bands: widget.bands,
                enabled: widget.enabled,
                draggingIndex: _draggingIndex,
                palette: p,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EqCurvePainter extends CustomPainter {
  _EqCurvePainter({
    required this.bands,
    required this.enabled,
    required this.draggingIndex,
    required this.palette,
  });

  final List<double> bands;
  final bool enabled;
  final int? draggingIndex;
  final T02Palette palette;

  @override
  void paint(Canvas canvas, Size size) {
    const padX = 24.0;
    const padTop = 24.0;
    const padBottom = 34.0;
    final usableW = size.width - padX * 2;
    final usableH = size.height - padTop - padBottom;
    final zeroY = padTop + usableH / 2;

    // Grid lines (+12, +6, 0, -6, -12)
    final gridPaint = Paint()
      ..color = palette.border
      ..strokeWidth = 1;
    final dbSteps = [12, 6, 0, -6, -12];
    for (final db in dbSteps) {
      final y = padTop + ((12 - db) / 24.0) * usableH;
      canvas.drawLine(
        Offset(padX, y),
        Offset(size.width - padX, y),
        db == 0
            ? (Paint()
              ..color = palette.textMuted.withValues(alpha: 0.35)
              ..strokeWidth = 1.2)
            : gridPaint,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: db > 0 ? '+$db' : '$db',
          style: TextStyle(
            fontSize: 9.5,
            color: palette.textMuted.withValues(alpha: 0.75),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, y - tp.height / 2));
    }

    // Points
    final points = <Offset>[];
    for (int i = 0; i < bands.length; i++) {
      final x = padX + (i / (bands.length - 1)) * usableW;
      final val = enabled ? bands[i] : 0.0;
      final y = padTop + ((12.0 - val) / 24.0) * usableH;
      points.add(Offset(x, y));

      // Subtle vertical rail
      canvas.drawLine(
        Offset(x, padTop),
        Offset(x, padTop + usableH),
        Paint()
          ..color = palette.border.withValues(alpha: 0.4)
          ..strokeWidth = 1,
      );

      // Frequency label
      final lbl = EqPreset.bandLabels[i];
      final tp = TextPainter(
        text: TextSpan(
          text: lbl,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: draggingIndex == i ? FontWeight.bold : FontWeight.w500,
            color: draggingIndex == i ? palette.mint : palette.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, size.height - 20));
    }

    if (points.length < 2) return;

    // Smooth cubic bezier curve
    final curve = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      curve.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    final lineColor = enabled ? palette.mint : palette.textMuted;

    // Area fill relative to 0 dB line
    final fill = Path.from(curve)
      ..lineTo(points.last.dx, zeroY)
      ..lineTo(points.first.dx, zeroY)
      ..close();
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: enabled ? 0.30 : 0.08),
          lineColor.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, padTop, size.width, usableH));
    canvas.drawPath(fill, fillPaint);

    // Glow stroke
    if (enabled) {
      canvas.drawPath(
        curve,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = lineColor.withValues(alpha: 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }

    canvas.drawPath(
      curve,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = lineColor,
    );

    // Nodes + active tooltip
    for (int i = 0; i < points.length; i++) {
      final pt = points[i];
      final active = draggingIndex == i;
      canvas.drawCircle(
        pt,
        active ? 10 : 6.2,
        Paint()..color = lineColor.withValues(alpha: active ? 0.28 : 0.16),
      );
      canvas.drawCircle(
        pt,
        active ? 6 : 4.2,
        Paint()..color = palette.surface,
      );
      canvas.drawCircle(
        pt,
        active ? 5 : 3.2,
        Paint()..color = lineColor,
      );

      if (active) {
        final v = bands[i];
        final text = '${v >= 0 ? '+' : ''}${v.toStringAsFixed(1)} dB';
        final tp = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: palette.bg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final bx = (pt.dx - tp.width / 2 - 7).clamp(4.0, size.width - tp.width - 18.0);
        final by = (pt.dy - 30).clamp(0.0, size.height - 40);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(bx, by, tp.width + 14, tp.height + 6),
            const Radius.circular(8),
          ),
          Paint()..color = palette.mint,
        );
        tp.paint(canvas, Offset(bx + 7, by + 3));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _EqCurvePainter oldDelegate) =>
      oldDelegate.bands != bands ||
      oldDelegate.enabled != enabled ||
      oldDelegate.draggingIndex != draggingIndex ||
      oldDelegate.palette != palette;
}
