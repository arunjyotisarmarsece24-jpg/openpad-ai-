import 'package:flutter/material.dart';
import '../models/note_models.dart';

/// Popover dialog that stays hidden until the user taps a word or its paperclip sticker.
class PaperclipPopover extends StatefulWidget {
  const PaperclipPopover({
    super.key,
    required this.word,
    required this.onSave,
    required this.onDelete,
  });

  final PaperclipWord word;
  final void Function(String updatedNote) onSave;
  final VoidCallback onDelete;

  @override
  State<PaperclipPopover> createState() => _PaperclipPopoverState();
}

class _PaperclipPopoverState extends State<PaperclipPopover> {
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.word.noteText);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
      title: Row(
        children: [
          const Icon(Icons.attach_file, color: Colors.deepPurple),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.word.recognizedText,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            tooltip: 'Remove paperclip',
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: () {
              widget.onDelete();
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.word.aiSummary.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.deepPurple.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.auto_awesome,
                            size: 16, color: Colors.deepPurple),
                        SizedBox(width: 6),
                        Text(
                          'AI Summary & Link',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(widget.word.aiSummary, style: theme.textTheme.bodySmall),
                    if (widget.word.aiSearchUrl.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      SelectableText(
                        widget.word.aiSearchUrl,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.blue,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Paperclip Note (hidden on page)',
                hintText: 'Write a quick reminder or formula...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        FilledButton(
          onPressed: () {
            widget.onSave(_noteController.text.trim());
            Navigator.of(context).pop();
          },
          child: const Text('Save Note'),
        ),
      ],
    );
  }
}
