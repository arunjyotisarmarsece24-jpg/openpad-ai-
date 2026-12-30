import 'package:flutter/material.dart';
import '../models/note_models.dart';

/// Dialog for creating or editing a compact Short Note Capsule.
class CapsuleDialog extends StatefulWidget {
  const CapsuleDialog({
    super.key,
    required this.capsule,
    required this.onSave,
    required this.onDelete,
  });

  final NoteCapsule capsule;
  final void Function(String title, String body, Color color) onSave;
  final VoidCallback onDelete;

  @override
  State<CapsuleDialog> createState() => _CapsuleDialogState();
}

class _CapsuleDialogState extends State<CapsuleDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late Color _selectedColor;

  static const List<Color> _capsuleColors = [
    Color(0xFFEDE9FE), // Lavender
    Color(0xFFFEF3C7), // Amber
    Color(0xFFDCFCE7), // Mint
    Color(0xFFE0F2FE), // Sky
    Color(0xFFFCE7F3), // Rose
  ];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.capsule.title);
    _bodyController = TextEditingController(text: widget.capsule.body);
    _selectedColor = widget.capsule.color;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.medication_outlined, color: Colors.deepPurple),
          const SizedBox(width: 8),
          const Expanded(child: Text('Short Note Capsule')),
          IconButton(
            tooltip: 'Delete Capsule',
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
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Capsule Label (shown on pill)',
                hintText: 'e.g. Key Formula, Reminder, Exam Tip',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _bodyController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Short Note Details (tap capsule to view)',
                hintText: 'Write your short note here...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            const Text('Capsule Color:'),
            const SizedBox(height: 6),
            Row(
              children: _capsuleColors.map((c) {
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = c),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _selectedColor == c
                            ? Colors.deepPurple
                            : Colors.grey.shade400,
                        width: _selectedColor == c ? 2.5 : 1,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final title = _titleController.text.trim().isEmpty
                ? 'Quick Note'
                : _titleController.text.trim();
            widget.onSave(title, _bodyController.text.trim(), _selectedColor);
            Navigator.of(context).pop();
          },
          child: const Text('Save Capsule'),
        ),
      ],
    );
  }
}
