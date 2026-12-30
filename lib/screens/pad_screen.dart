import 'package:flutter/material.dart';
import '../models/note_models.dart';
import '../services/ad_service.dart';
import '../services/handwriting_service.dart';
import '../services/pdf_service.dart';
import '../services/update_service.dart';
import '../utils/circle_detector.dart';
import '../widgets/capsule_dialog.dart';
import '../widgets/paperclip_popover.dart';
import '../widgets/writing_canvas.dart';

enum PadTool { pen, circleToAI, capsule, eraser }

class PadScreen extends StatefulWidget {
  const PadScreen({super.key});

  @override
  State<PadScreen> createState() => _PadScreenState();
}

class _PadScreenState extends State<PadScreen> {
  final HandwritingService _handwritingService = HandwritingService();
  final UpdateService _updateService = UpdateService();
  final PdfService _pdfService = PdfService();

  // Unlimited pages support (blank or imported PDF pages).
  final List<PadPage> _pages = [PadPage(id: 'page_1')];
  int _currentPageIndex = 0;

  // Cross-page lasso clipboard for Cut / Copy / Paste.
  List<InkStroke> _clipboardStrokes = [];
  int _pasteCount = 0;

  final List<Offset> _activePoints = [];

  PadTool _tool = PadTool.pen;
  Color _penColor = Colors.black87;
  double _penWidth = 3.2;

  static const List<double> _thicknessPresets = [1.8, 3.2, 5.5, 9.0];

  bool _isPrintMode = false;
  bool _isBusyPdf = false;
  PrintFontOption _selectedFont = PrintFontOption.sansClean;

  CircleSelectionResult? _pendingSelection;
  String _recognizedPreview = '';
  bool _isRecognizing = false;

  PadPage get _currentPage => _pages[_currentPageIndex];
  List<InkStroke> get _strokes => _currentPage.strokes;
  List<PaperclipWord> get _paperclips => _currentPage.paperclips;
  List<NoteCapsule> get _capsules => _currentPage.capsules;

  @override
  void initState() {
    super.initState();
    _checkForUpdates(silent: true);
  }

  Future<void> _checkForUpdates({bool silent = false}) async {
    final info = await _updateService.fetchLatestRelease();
    if (!mounted) return;
    if (info == null) {
      if (!silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not check updates right now.')),
        );
      }
      return;
    }
    if (!silent) {
      showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('App Update'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Latest Build: ${info.releaseName}'),
              if (info.publishedAt.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('Published: ${info.publishedAt}',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
              const SizedBox(height: 10),
              const Text('Copy or open this link to download the latest APK:'),
              const SizedBox(height: 6),
              SelectableText(
                info.downloadUrl,
                style: const TextStyle(
                  color: Colors.blue,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _importPdf() async {
    setState(() => _isBusyPdf = true);
    try {
      final importedPages = await _pdfService.importPdfPages();
      if (!mounted) return;
      if (importedPages.isEmpty) return;

      setState(() {
        final insertAt = _pages.length;
        _pages.addAll(importedPages);
        _currentPageIndex = insertAt;
        _pendingSelection = null;
        _isPrintMode = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Imported ${importedPages.length} PDF page(s). Draw or drop capsules on top!',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not import PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusyPdf = false);
    }
  }

  Future<void> _exportPdf() async {
    setState(() => _isBusyPdf = true);
    try {
      await _pdfService.exportPagesToPdf(_pages);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusyPdf = false);
    }
  }

  void _addNewPage() {
    setState(() {
      _pages.add(
        PadPage(id: 'page_${DateTime.now().microsecondsSinceEpoch}'),
      );
      _currentPageIndex = _pages.length - 1;
      _pendingSelection = null;
      _activePoints.clear();
    });
  }

  void _goToPage(int index) {
    if (index < 0 || index >= _pages.length) return;
    setState(() {
      _currentPageIndex = index;
      _pendingSelection = null;
      _activePoints.clear();
    });
  }

  void _deleteCurrentPage() {
    if (_pages.length <= 1) return;
    setState(() {
      _pages.removeAt(_currentPageIndex);
      if (_currentPageIndex >= _pages.length) {
        _currentPageIndex = _pages.length - 1;
      }
      _pendingSelection = null;
      _activePoints.clear();
    });
  }

  void _onTapCanvas(TapUpDetails details) {
    if (_isPrintMode || _tool != PadTool.capsule) return;

    final newCapsule = NoteCapsule(
      id: 'cap_${DateTime.now().microsecondsSinceEpoch}',
      position: details.localPosition,
      title: 'Quick Note',
    );
    _editCapsule(newCapsule, isNew: true);
  }

  void _editCapsule(NoteCapsule capsule, {bool isNew = false}) {
    showDialog<void>(
      context: context,
      builder: (_) => CapsuleDialog(
        capsule: capsule,
        onSave: (title, body, color) {
          setState(() {
            capsule.title = title;
            capsule.body = body;
            capsule.color = color;
            if (isNew) {
              _capsules.add(capsule);
            }
          });
        },
        onDelete: () {
          setState(() {
            _capsules.removeWhere((c) => c.id == capsule.id);
          });
        },
      ),
    );
  }

  void _onPanStart(DragStartDetails details) {
    if (_isPrintMode || _tool == PadTool.capsule) return;
    setState(() {
      _pendingSelection = null;
      _activePoints
        ..clear()
        ..add(details.localPosition);
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_isPrintMode || _tool == PadTool.capsule) return;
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
    if (_isPrintMode ||
        _tool == PadTool.eraser ||
        _tool == PadTool.capsule ||
        _activePoints.isEmpty) {
      _activePoints.clear();
      return;
    }

    final pointsCopy = List<Offset>.from(_activePoints);
    _activePoints.clear();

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

  void _copySelection({required bool cut}) {
    final selection = _pendingSelection;
    if (selection == null) return;

    final selectedIds = selection.enclosedStrokes.map((s) => s.id).toSet();
    final copied = selection.enclosedStrokes
        .map((s) => s.copyWithOffset(s.id, Offset.zero))
        .toList();

    setState(() {
      _clipboardStrokes = copied;
      _pasteCount = 0;
      if (cut) {
        _strokes.removeWhere((s) => selectedIds.contains(s.id));
        _paperclips.removeWhere(
          (p) => p.strokeIds.any((id) => selectedIds.contains(id)),
        );
      }
      _pendingSelection = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(
          cut
              ? 'Cut ${copied.length} stroke(s). Tap Paste on any page.'
              : 'Copied ${copied.length} stroke(s). Tap Paste on any page.',
        ),
      ),
    );
  }

  void _pasteClipboard() {
    if (_clipboardStrokes.isEmpty || _isPrintMode) return;
    _pasteCount += 1;
    final offset = Offset(18.0 * _pasteCount, 18.0 * _pasteCount);
    final baseId = DateTime.now().microsecondsSinceEpoch;

    setState(() {
      for (int i = 0; i < _clipboardStrokes.length; i++) {
        _strokes.add(
          _clipboardStrokes[i].copyWithOffset('${baseId}_$i', offset),
        );
      }
      _pendingSelection = null;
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
          if (_clipboardStrokes.isNotEmpty && !_isPrintMode)
            TextButton.icon(
              icon: const Icon(Icons.paste, size: 18),
              label: const Text('Paste'),
              onPressed: _pasteClipboard,
            ),
          IconButton(
            tooltip: 'Import PDF to Edit',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: _isBusyPdf ? null : _importPdf,
          ),
          IconButton(
            tooltip: 'Export / Share Edited PDF',
            icon: const Icon(Icons.ios_share),
            onPressed: _isBusyPdf ? null : _exportPdf,
          ),
          FilterChip(
            label: Text(_isPrintMode ? 'Print' : 'Ink'),
            avatar: Icon(_isPrintMode ? Icons.print : Icons.draw, size: 16),
            selected: _isPrintMode,
            onSelected: (val) => setState(() => _isPrintMode = val),
          ),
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
            tooltip: 'Check for App Updates',
            icon: const Icon(Icons.system_update_outlined),
            onPressed: () => _checkForUpdates(silent: false),
          ),
          IconButton(
            tooltip: 'Clear Current Page',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () {
              setState(() {
                _strokes.clear();
                _paperclips.clear();
                _capsules.clear();
                _pendingSelection = null;
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildToolbar(),
          _buildPageBar(),
          if (_isBusyPdf) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: Stack(
              children: [
                // Optional imported PDF page background
                if (!_isPrintMode && _currentPage.backgroundImageBytes != null)
                  Positioned.fill(
                    child: Image.memory(
                      _currentPage.backgroundImageBytes!,
                      fit: BoxFit.contain,
                    ),
                  ),

                if (!_isPrintMode)
                  GestureDetector(
                    onTapUp: _onTapCanvas,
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
                        showRuledLines: _currentPage.backgroundImageBytes == null,
                      ),
                    ),
                  )
                else
                  _buildPrintPreview(),

                // Draggable Short Note Capsules
                ..._capsules.map((cap) {
                  return Positioned(
                    left: cap.position.dx,
                    top: cap.position.dy,
                    child: GestureDetector(
                      onTap: () => _editCapsule(cap),
                      onPanUpdate: (details) {
                        setState(() {
                          cap.position += details.delta;
                        });
                      },
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 190),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: cap.color,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.deepPurple.shade300,
                            width: 1.2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.sticky_note_2_outlined,
                              size: 15,
                              color: Colors.deepPurple,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                cap.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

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

                // Floating Circle Action Pill: AI Search, Paperclip, Cut, Copy
                if (_pendingSelection != null)
                  Positioned(
                    left: _pendingSelection!.selectionBounds.left
                        .clamp(12.0, 120.0),
                    top: (_pendingSelection!.selectionBounds.bottom + 8)
                        .clamp(12.0, 500.0),
                    child: Material(
                      elevation: 6,
                      borderRadius: BorderRadius.circular(24),
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: _isRecognizing
                            ? const Padding(
                                padding: EdgeInsets.all(6),
                                child: Row(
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
                                ),
                              )
                            : Wrap(
                                spacing: 2,
                                children: [
                                  TextButton.icon(
                                    icon: const Icon(Icons.auto_awesome,
                                        size: 17),
                                    label: const Text('AI Search'),
                                    onPressed: () =>
                                        _attachPaperclip(withAI: true),
                                  ),
                                  TextButton.icon(
                                    icon: const Icon(Icons.attach_file,
                                        size: 17),
                                    label: const Text('Paperclip'),
                                    onPressed: () =>
                                        _attachPaperclip(withAI: false),
                                  ),
                                  TextButton.icon(
                                    icon: const Icon(Icons.content_cut,
                                        size: 17),
                                    label: const Text('Cut'),
                                    onPressed: () => _copySelection(cut: true),
                                  ),
                                  TextButton.icon(
                                    icon: const Icon(Icons.content_copy,
                                        size: 17),
                                    label: const Text('Copy'),
                                    onPressed: () => _copySelection(cut: false),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const AdBannerSlot(),
        ],
      ),
    );
  }

  Widget _buildToolbar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      color: Colors.white,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            SegmentedButton<PadTool>(
              segments: const [
                ButtonSegment(
                  value: PadTool.pen,
                  icon: Icon(Icons.edit, size: 17),
                  label: Text('Write'),
                ),
                ButtonSegment(
                  value: PadTool.circleToAI,
                  icon: Icon(Icons.gesture, size: 17),
                  label: Text('Circle'),
                ),
                ButtonSegment(
                  value: PadTool.capsule,
                  icon: Icon(Icons.sticky_note_2_outlined, size: 17),
                  label: Text('Capsule'),
                ),
                ButtonSegment(
                  value: PadTool.eraser,
                  icon: Icon(Icons.auto_fix_normal, size: 17),
                  label: Text('Erase'),
                ),
              ],
              selected: {_tool},
              onSelectionChanged: (set) => setState(() => _tool = set.first),
            ),
            const SizedBox(width: 12),
            // Pencil Thickness Presets
            for (final w in _thicknessPresets)
              Tooltip(
                message: 'Thickness ${w.toStringAsFixed(1)}',
                child: GestureDetector(
                  onTap: () => setState(() {
                    _penWidth = w;
                    _tool = PadTool.pen;
                  }),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _penWidth == w
                          ? Colors.deepPurple.withValues(alpha: 0.14)
                          : Colors.transparent,
                      border: Border.all(
                        color: _penWidth == w
                            ? Colors.deepPurple
                            : Colors.grey.shade300,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: (w + 2).clamp(4.0, 14.0),
                      height: (w + 2).clamp(4.0, 14.0),
                      decoration: BoxDecoration(
                        color: _penColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(width: 10),
            // Ink Color Presets
            for (final c in [
              Colors.black87,
              Colors.indigo,
              Colors.teal,
              Colors.redAccent,
            ])
              GestureDetector(
                onTap: () => setState(() {
                  _penColor = c;
                  _tool = PadTool.pen;
                }),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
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
      ),
    );
  }

  Widget _buildPageBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        border: Border(
          top: BorderSide(color: Colors.grey.shade300),
          bottom: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous Page',
            icon: const Icon(Icons.chevron_left),
            onPressed: _currentPageIndex > 0
                ? () => _goToPage(_currentPageIndex - 1)
                : null,
          ),
          Text(
            'Page ${_currentPageIndex + 1} / ${_pages.length}',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          IconButton(
            tooltip: 'Next Page',
            icon: const Icon(Icons.chevron_right),
            onPressed: _currentPageIndex < _pages.length - 1
                ? () => _goToPage(_currentPageIndex + 1)
                : null,
          ),
          const Spacer(),
          if (_pages.length > 1)
            IconButton(
              tooltip: 'Delete Current Page',
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: _deleteCurrentPage,
            ),
          FilledButton.tonalIcon(
            icon: const Icon(Icons.note_add_outlined, size: 18),
            label: const Text('Add Page'),
            onPressed: _addNewPage,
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
            'Print Preview — Page ${_currentPageIndex + 1} (${_selectedFont.label})',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const Divider(),
          const SizedBox(height: 12),
          if (_paperclips.isEmpty && _capsules.isEmpty)
            Text(
              'Circle any handwritten word or add a Capsule to see clean, printable notes here.',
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
              children: [
                ..._paperclips.map((word) {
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
                }),
                ..._capsules.map((cap) {
                  return ActionChip(
                    avatar: const Icon(Icons.sticky_note_2_outlined, size: 16),
                    backgroundColor: cap.color,
                    label: Text(
                      cap.body.isEmpty ? cap.title : '${cap.title}: ${cap.body}',
                      style: TextStyle(
                        fontFamily: _selectedFont.fontFamily,
                        fontStyle: _selectedFont.fontStyle,
                        fontSize: 16,
                      ),
                    ),
                    onPressed: () => _editCapsule(cap),
                  );
                }),
              ],
            ),
        ],
      ),
    );
  }
}
