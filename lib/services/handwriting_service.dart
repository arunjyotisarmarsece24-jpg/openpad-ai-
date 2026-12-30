import '../models/note_models.dart';

/// Handles handwriting-to-text detection and AI word search.
///
/// In production, wire [recognizeStrokes] to:
/// - `google_mlkit_digital_ink` (free, offline on Android & iOS)
/// - or Apple Vision (`VNRecognizeTextRequest`) on iPadOS.
class HandwritingService {
  /// Recognizes a list of vector strokes into text.
  Future<String> recognizeStrokes(List<InkStroke> strokes) async {
    // Offline placeholder: returns a sample recognized phrase until ML Kit is enabled.
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (strokes.isEmpty) return '';
    return 'Photosynthesis';
  }

  /// Generates an AI explanation & search link for a circled word.
  /// Can be backed by a free-tier proxy or rewarded-ad-unlocked Gemini API call.
  Future<({String summary, String searchUrl})> searchWordWithAI(
    String word,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final cleanWord = word.trim().isEmpty ? 'Note' : word.trim();
    final encoded = Uri.encodeComponent('$cleanWord explanation');
    return (
      summary:
          'AI Quick Note for "$cleanWord": Tap the link below to open a full AI-assisted search, or edit this paperclip note with your own summary.',
      searchUrl: 'https://www.google.com/search?q=$encoded',
    );
  }
}
