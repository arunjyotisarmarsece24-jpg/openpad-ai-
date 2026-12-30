import 'package:flutter/material.dart';
import '../models/note_models.dart';

/// CustomPainter that draws ruled pad lines, vector ink strokes, and active circle halos.
class WritingCanvasPainter extends CustomPainter {
  WritingCanvasPainter({
    required this.strokes,
    required this.activePoints,
    required this.activeColor,
    required this.activeStrokeWidth,
    required this.isCircleMode,
    required this.selectionBounds,
    this.showRuledLines = true,
  });

  final List<InkStroke> strokes;
  final List<Offset> activePoints;
  final Color activeColor;
  final double activeStrokeWidth;
  final bool isCircleMode;
  final Rect? selectionBounds;
  final bool showRuledLines;

  @override
  void paint(Canvas canvas, Size size) {
    if (showRuledLines) {
      // Subtle ruled notebook lines.
      final linePaint = Paint()
        ..color = const Color(0xFFE2E8F0)
        ..strokeWidth = 1.0;
      const double lineSpacing = 36.0;
      for (double y = lineSpacing; y < size.height; y += lineSpacing) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
      }
    }

    // Saved vector strokes.
    for (final stroke in strokes) {
      _drawSmoothStroke(
        canvas,
        stroke.points,
        stroke.color,
        stroke.strokeWidth,
      );
    }

    // Currently drawn stroke or circle lasso.
    if (activePoints.isNotEmpty) {
      _drawSmoothStroke(
        canvas,
        activePoints,
        isCircleMode ? Colors.deepPurple : activeColor,
        isCircleMode ? 2.5 : activeStrokeWidth,
      );
    }

    // Highlight halo around a circled word.
    if (selectionBounds != null) {
      final haloPaint = Paint()
        ..color = Colors.deepPurple.withValues(alpha: 0.12)
        ..style = PaintingStyle.fill;
      final borderPaint = Paint()
        ..color = Colors.deepPurple
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8;
      final rrect = RRect.fromRectAndRadius(
        selectionBounds!,
        const Radius.circular(10),
      );
      canvas.drawRRect(rrect, haloPaint);
      canvas.drawRRect(rrect, borderPaint);
    }
  }

  void _drawSmoothStroke(
    Canvas canvas,
    List<Offset> points,
    Color color,
    double width,
  ) {
    if (points.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (points.length == 1) {
      canvas.drawCircle(points.first, width / 2, paint..style = PaintingStyle.fill);
      return;
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length - 1; i++) {
      final mid = Offset(
        (points[i].dx + points[i + 1].dx) / 2,
        (points[i].dy + points[i + 1].dy) / 2,
      );
      path.quadraticBezierTo(points[i].dx, points[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant WritingCanvasPainter oldDelegate) => true;
}
