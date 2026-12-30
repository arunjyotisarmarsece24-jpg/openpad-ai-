import 'package:flutter/material.dart';
import '../models/note_models.dart';
import '../services/ad_service.dart';
import '../services/handwriting_service.dart';
import '../utils/circle_detector.dart';
import '../widgets/paperclip_popover.dart';
import '../widgets/writing_canvas.dart';

enum PadTool { pen, circleToAI, eraser }

class PadScreen extends StatefulWidget {
  const PadScreen({super.key});

  @override
  State<PadScreen> createState() => _PadScreenState();
}

class _PadScreenState extends State<PadScreen> {
  final HandwritingService _handwritingService = HandwritingService();
  final List<InkStroke> _strokes = [];
  final List<PaperclipWord> _paperclips = [];
  final List<Offset> _activePoints = [];

  PadTool _tool = PadTool.pen;
  Color _penColor = Colors.black87;
  final double _penWidth = 3.2;

  bool _isPrintMode = false;
  PrintFontOption _selectedFont = PrintFontOption.sansClean;

  CircleSelectionResult? _pendingSelection;
  String _recognizedPreview = '';
  bool _isRecognizing = false;

  void _onPanStart(DragStartDetails details) {
    if (_isPrintMode) return;
    setState(() {
      _pendingSelection = null;
      _activePoints
        ..clear()
        ..add(details.localPosition);
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_isPrintMode) return;
    final pos = details.localPosition;

    if (_tool == PadTool.eraser) {
      setState(() {
        _strokes.removeWhere((s) => s.bounds.inflate(10).contains(pos));
      });
      return;
    }

    setState(() {
      _activePoints.add(pos);
    });
  }

  Future<void> _onPanEnd(DragEndDetails details) async {
    if (_isPrintMode || _tool == PadTool.eraser || _activePoints.isEmpty) {
      _activePoints.clear();
      return;
    }

    final pointsCopy = List<Offset>.from(_activePoints);
    _activePoints.clear();

    // Trigger Circle-to-AI when in Circle Mode OR when user draws a closed loop.
    final isLoop = _tool == PadTool.circleToAI ||
        CircleDetector.isClosedLoop(pointsCopy);

    if (isLoop) {
      final selection =
          CircleDetector.findEnclosedStrokes(pointsCopy, _strokes);
      if (selection != null) {
        setState(() {
          _pendingSelection = selection;
          _isRecognizing = true;
        });
        final text = await _handwritingService
            .recognizeStrokes(selection.enclosedStrokes);
        if (!mounted) return;
        setState(() {
          _recognizedPreview = text;
          _isRecognizing = false;
        });
        return;
      }
    }

    // Otherwise save as a normal ink stroke.
    setState(() {
      _strokes.add(
        InkStroke(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          points: pointsCopy,
          color: _penColor,
          strokeWidth: _penWidth,
        ),
      );
    });
  }

  Future<void> _attachPaperclip({required bool withAI}) async {
    final selection = _pendingSelection;
    if (selection == null) return;

    String summary = '';
    String url = '';
    if (withAI) {
      final aiResult =
          await _handwritingService.searchWordWithAI(_recognizedPreview);
      summary = aiResult.summary;
      url = aiResult.searchUrl;
    }

    final newWord = PaperclipWord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      bounds: selection.selectionBounds,
      recognizedText: _recognizedPreview.isEmpty ? 'Note' : _recognizedPreview,
      strokeIds: selection.enclosedStrokes.map((s) => s.id).toList(),
      aiSummary: summary,
      aiSearchUrl: url,
    );

    if (!mounted) return;
    setState(() {
      _paperclips.add(newWord);
      _pendingSelection = null;
    });

    // Immediately open the popover so the user can type their note or view AI.
    _openPaperclip(newWord);
  }

  void _openPaperclip(PaperclipWord word) {
    showDialog<void>(
      context: context,
      builder: (_) => PaperclipPopover(
        word: word,
        onSave: (updated) {
          setState(() => word.noteText = updated);
        },
        onDelete: () {
          setState(() => _paperclips.removeWhere((p) => p.id == word.id));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(
        title: const Text('OpenPad AI'),
        actions: [
          // Toggle between Handwriting Ink and Clean Print Mode.
          FilterChip(
            label: Text(_isPrintMode ? 'Print View' : 'Ink View'),
            avatar: Icon(_isPrintMode ? Icons.print : Icons.draw, size: 18),
            selected: _isPrintMode,
            onSelected: (val) => setState(() => _isPrintMode = val),
          ),
          const SizedBox(width: 8),
          if (_isPrintMode)
            DropdownButton<PrintFontOption>(
              value: _selectedFont,
              underline: const SizedBox.shrink(),
              items: PrintFontOption.values
                  .map(
                    (f) => DropdownMenuItem(value: f, child: Text(f.label)),
                  )
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedFont = val);
              },
            ),
          IconButton(
            tooltip: 'Clear Page',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () {
              setState(() {
                _strokes.clear();
                _paperclips.clear();
                _pendingSelection = null;
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Compact writing toolbar
          _buildToolbar(),
          // Main Writing Pad Area
          Expanded(
            child: Stack(
              children: [
                if (!_isPrintMode)
                  GestureDetector(
                    onPanStart: _onPanStart,
                    onPanUpdate: _onPanUpdate,
                    onPanEnd: _onPanEnd,
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: WritingCanvasPainter(
                        strokes: _strokes,
                        activePoints: _activePoints,
                        activeColor: _penColor,
                        activeStrokeWidth: _penWidth,
                        isCircleMode: _tool == PadTool.circleToAI,
                        selectionBounds: _pendingSelection?.selectionBounds,
                      ),
                    ),
                  )
                else
                  _buildPrintPreview(),

                // Collapsed Paperclip Stickers (notes stay hidden until tapped!)
                ..._paperclips.map((word) {
                  return Positioned(
                    left: word.bounds.right - 14,
                    top: word.bounds.top - 14,
                    child: GestureDetector(
                      onTap: () => _openPaperclip(word),
                      child: Tooltip(
                        message: 'Tap to open note & AI link',
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade200,
                            shape: BoxShape.circle,
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.attach_file,
                            size: 16,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  );
                }),

                // Floating Circle-to-AI Action Pill
                if (_pendingSelection != null)
                  Positioned(
                    left: _pendingSelection!.selectionBounds.left
                        .clamp(12.0, 260.0),
                    top: (_pendingSelection!.selectionBounds.bottom + 8)
                        .clamp(12.0, 500.0),
                    child: Material(
                      elevation: 6,
                      borderRadius: BorderRadius.circular(24),
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: _isRecognizing
                            ? const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  ),
                                  SizedBox(width: 8),
                                  Text('Detecting word...'),
                                ],
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton.icon(
                                    icon: const Icon(Icons.auto_awesome,
                                        size: 18),
                                    label: const Text('Search with AI'),
                                    onPressed: () =>
                                        _attachPaperclip(withAI: true),
                                  ),
                                  TextButton.icon(
                                    icon: const Icon(Icons.attach_file,
                                        size: 18),
                                    label: const Text('Paperclip Note'),
                                    onPressed: () =>
                                        _attachPaperclip(withAI: false),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Non-intrusive ad slot at the very bottom
          const AdBannerSlot(),
        ],
      ),
    );
  }

  Widget _buildToolbar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: Colors.white,
      child: Row(
        children: [
          SegmentedButton<PadTool>(
            segments: const [
              ButtonSegment(
                value: PadTool.pen,
                icon: Icon(Icons.edit, size: 18),
                label: Text('Write'),
              ),
              ButtonSegment(
                value: PadTool.circleToAI,
                icon: Icon(Icons.gesture, size: 18),
                label: Text('Circle AI'),
              ),
              ButtonSegment(
                value: PadTool.eraser,
                icon: Icon(Icons.auto_fix_normal, size: 18),
                label: Text('Erase'),
              ),
            ],
            selected: {_tool},
            onSelectionChanged: (set) => setState(() => _tool = set.first),
          ),
          const Spacer(),
          for (final c in [Colors.black87, Colors.indigo, Colors.teal, Colors.redAccent])
            GestureDetector(
              onTap: () => setState(() {
                _penColor = c;
                _tool = PadTool.pen;
              }),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _penColor == c ? Colors.amber : Colors.transparent,
                    width: 2.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPrintPreview() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Print Preview (${_selectedFont.label})',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const Divider(),
          const SizedBox(height: 12),
          if (_paperclips.isEmpty)
            Text(
              'Circle any handwritten word to detect it and convert it into clean, printable text here.',
              style: TextStyle(
                fontFamily: _selectedFont.fontFamily,
                fontStyle: _selectedFont.fontStyle,
                fontSize: 18,
              ),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _paperclips.map((word) {
                return ActionChip(
                  avatar: const Icon(Icons.attach_file, size: 16),
                  label: Text(
                    word.recognizedText,
                    style: TextStyle(
                      fontFamily: _selectedFont.fontFamily,
                      fontStyle: _selectedFont.fontStyle,
                      fontSize: 18,
                    ),
                  ),
                  onPressed: () => _openPaperclip(word),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
