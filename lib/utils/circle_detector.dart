import 'package:flutter/material.dart';
import '../models/note_models.dart';

/// Result of analyzing a user-drawn loop around handwritten strokes.
class CircleSelectionResult {
  CircleSelectionResult({
    required this.selectionBounds,
    required this.enclosedStrokes,
  });

  final Rect selectionBounds;
  final List<InkStroke> enclosedStrokes;
}

/// Geometry helper to detect closed-loop circle gestures and find enclosed words.
class CircleDetector {
  /// Returns true if [points] roughly form a closed loop.
  static bool isClosedLoop(List<Offset> points, {double maxGap = 64.0}) {
    if (points.length < 10) return false;
    final start = points.first;
    final end = points.last;
    final distance = (start - end).distance;
    final bounds = _computeBounds(points);
    return distance <= maxGap && bounds.width > 20 && bounds.height > 20;
  }

  /// Finds all strokes whose centers lie inside the drawn loop's bounding box.
  static CircleSelectionResult? findEnclosedStrokes(
    List<Offset> loopPoints,
    List<InkStroke> allStrokes,
  ) {
    if (loopPoints.length < 6) return null;
    final loopBounds = _computeBounds(loopPoints).inflate(6);
    final enclosed = <InkStroke>[];

    for (final stroke in allStrokes) {
      final strokeBounds = stroke.bounds;
      if (loopBounds.contains(strokeBounds.center) ||
          loopBounds.overlaps(strokeBounds)) {
        enclosed.add(stroke);
      }
    }

    if (enclosed.isEmpty) return null;

    // Tighten the selection rectangle around the actual enclosed strokes.
    Rect tightBounds = enclosed.first.bounds;
    for (final s in enclosed.skip(1)) {
      tightBounds = tightBounds.expandToInclude(s.bounds);
    }

    return CircleSelectionResult(
      selectionBounds: tightBounds.inflate(8),
      enclosedStrokes: enclosed,
    );
  }

  static Rect _computeBounds(List<Offset> points) {
    double minX = points.first.dx;
    double maxX = points.first.dx;
    double minY = points.first.dy;
    double maxY = points.first.dy;
    for (final p in points) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }
}
