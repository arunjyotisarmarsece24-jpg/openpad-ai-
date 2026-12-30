import 'dart:typed_data';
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

/// A draggable, compact short-note capsule placed anywhere on a page or PDF.
class NoteCapsule {
  NoteCapsule({
    required this.id,
    required this.position,
    required this.title,
    this.body = '',
    this.color = const Color(0xFFEDE9FE),
  });

  final String id;
  Offset position;
  String title;
  String body;
  Color color;
}

/// A single notebook page (blank or imported PDF page) with strokes, paperclips, and capsules.
class PadPage {
  PadPage({
    required this.id,
    List<InkStroke>? strokes,
    List<PaperclipWord>? paperclips,
    List<NoteCapsule>? capsules,
    this.backgroundImageBytes,
  })  : strokes = strokes ?? [],
        paperclips = paperclips ?? [],
        capsules = capsules ?? [];

  final String id;
  final List<InkStroke> strokes;
  final List<PaperclipWord> paperclips;
  final List<NoteCapsule> capsules;
  final Uint8List? backgroundImageBytes;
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
