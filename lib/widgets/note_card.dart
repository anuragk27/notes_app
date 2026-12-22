// ============================================================
// lib/widgets/note_card.dart
// A small reusable widget that draws ONE note.
// Splitting UI into small widgets keeps code clean and lets us
// reuse the same card in both grid view and list view.
// ============================================================

// import 'package:flutter/material.dart';
import 'package:material_ui/material_ui.dart';

// '../' means "go up one folder" (from widgets/ to lib/), then into models/
import '../models/note.dart';

enum NoteCardAction { pin, archive, downloadPdf, delete }

class NoteCard extends StatelessWidget {
  final Note note;
  final VoidCallback onTap; // function to run when the card is tapped
  final ValueChanged<NoteCardAction>? onActionSelected;

  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    this.onActionSelected,
  });

  Widget _buildTrailingMenu() {
    return SizedBox(
      width: 28,
      height: 28,
      child: PopupMenuButton<NoteCardAction>(
        padding: EdgeInsets.zero,
        iconSize: 20,
        tooltip: 'More options',
        color: const Color(0xFFECEEF4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        icon: const Icon(Icons.more_vert, color: Colors.black54),
        onSelected: onActionSelected,
        itemBuilder: (context) => [
          PopupMenuItem(
            value: NoteCardAction.pin,
            child: Row(
              children: [
                Icon(
                  note.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Text(note.isPinned ? 'Unpin' : 'Pin'),
              ],
            ),
          ),
          PopupMenuItem(
            value: NoteCardAction.archive,
            child: Row(
              children: [
                Icon(
                  note.isArchived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Text(note.isArchived ? 'Unarchive' : 'Archive'),
              ],
            ),
          ),
          const PopupMenuItem(
            value: NoteCardAction.downloadPdf,
            child: Row(
              children: [
                Icon(Icons.download_outlined, size: 20),
                SizedBox(width: 12),
                Text('Download PDF'),
              ],
            ),
          ),
          const PopupMenuItem(
            value: NoteCardAction.delete,
            child: Row(
              children: [
                Icon(Icons.delete_outline, size: 20),
                SizedBox(width: 12),
                Text('Delete'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrailingActions() {
    if (!note.isPinned) {
      return _buildTrailingMenu();
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Padding(
          padding: EdgeInsets.only(right: 2),
          child: Icon(Icons.push_pin, size: 16, color: Colors.black54),
        ),
        _buildTrailingMenu(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // GestureDetector detects taps, long-press, swipes etc.
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity, // take the full width of its column
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE0E0E0)), // thin grey outline
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, // left-align text
          // mainAxisSize.min = column is only as tall as its content
          mainAxisSize: MainAxisSize.min,
          children: [
            if (note.title.isNotEmpty) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      note.title,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _buildTrailingActions(),
                ],
              ),
              if (note.body.isNotEmpty) const SizedBox(height: 12),
            ],
            if (note.body.isNotEmpty)
              note.title.isEmpty
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            note.body,
                            maxLines: 8, // cut long notes like Keep does
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16, height: 1.4),
                          ),
                        ),
                        const SizedBox(width: 4),
                        _buildTrailingActions(),
                      ],
                    )
                  : Text(
                      note.body,
                      maxLines: 8, // cut long notes like Keep does
                      overflow: TextOverflow.ellipsis, // shows "..." when cut
                      style: const TextStyle(fontSize: 16, height: 1.4),
                    ),
            if (note.title.isEmpty && note.body.isEmpty)
              Align(
                alignment: Alignment.topRight,
                child: _buildTrailingActions(),
              ),
          ],
        ),
      ),
    );
  }
}