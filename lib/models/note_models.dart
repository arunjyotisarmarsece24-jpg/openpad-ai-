import 'package:flutter/material.dart';

/// A single continuous stylus/finger ink stroke stored as vector points.
class InkStroke {
  InkStroke({
    required this.id,
    required this.points,
    required this.color,
    required this.strokeWidth,
  });

  final String id;
  final List<Offset> points;
  final Color color;
  final double strokeWidth;

  /// Returns a deep-copied stroke shifted by [delta] with a new [newId].
  InkStroke copyWithOffset(String newId, Offset delta) {
    return InkStroke(
      id: newId,
      points: points.map((p) => p + delta).toList(),
      color: color,
      strokeWidth: strokeWidth,
    );
  }

  /// Computes the bounding box enclosing all points in this stroke.
  Rect get bounds {
    if (points.isEmpty) return Rect.zero;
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

/// A single notebook page holding its own strokes and hidden paperclip notes.
class PadPage {
  PadPage({
    required this.id,
    List<InkStroke>? strokes,
    List<PaperclipWord>? paperclips,
  })  : strokes = strokes ?? [],
        paperclips = paperclips ?? [];

  final String id;
  final List<InkStroke> strokes;
  final List<PaperclipWord> paperclips;
}

/// A circled/recognized word group that can hold a hidden paperclip note & AI link.
class PaperclipWord {
  PaperclipWord({
    required this.id,
    required this.bounds,
    required this.recognizedText,
    required this.strokeIds,
    this.noteText = '',
    this.aiSummary = '',
    this.aiSearchUrl = '',
  });

  final String id;
  final Rect bounds;
  final String recognizedText;
  final List<String> strokeIds;
  String noteText;
  String aiSummary;
  String aiSearchUrl;
}

/// Commercial-safe print font options (pair with SIL OFL Google Fonts in production).
enum PrintFontOption {
  sansClean('Clean Sans', 'Roboto', FontStyle.normal),
  serifBook('Book Serif', 'Georgia', FontStyle.normal),
  handwrittenPrint('Neat Print', 'Cursive', FontStyle.italic),
  monoCode('Mono Type', 'monospace', FontStyle.normal);

  const PrintFontOption(this.label, this.fontFamily, this.fontStyle);
  final String label;
  final String fontFamily;
  final FontStyle fontStyle;
}
