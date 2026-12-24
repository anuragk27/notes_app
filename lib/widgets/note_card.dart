// ============================================================
// lib/widgets/note_card.dart
// A small reusable widget that draws ONE note.
// Splitting UI into small widgets keeps code clean and lets us
// reuse the same card in both grid view and list view.
// ============================================================

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

// '../' means "go up one folder" (from widgets/ to lib/), then into models/
import '../models/note.dart';
import '../theme/app_theme.dart';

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

  Widget _buildTrailingMenu(BuildContext context, {required Color iconColor}) {
    return SizedBox(
      width: 28,
      height: 28,
      child: PopupMenuButton<NoteCardAction>(
        padding: EdgeInsets.zero,
        iconSize: 20,
        tooltip: 'More options',
        color: context.appColors.menuSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        icon: Icon(Icons.more_vert, color: iconColor),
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

  Widget _buildTrailingActions(
    BuildContext context, {
    required Color iconColor,
  }) {
    if (!note.isPinned) {
      return _buildTrailingMenu(context, iconColor: iconColor);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 2),
          child: Icon(Icons.push_pin, size: 16, color: iconColor),
        ),
        _buildTrailingMenu(context, iconColor: iconColor),
      ],
    );
  }

  Widget _buildCardImage() {
    final path = note.imagePaths.first;
    final imageWidget = kIsWeb
        ? Image.network(
            path,
            height: 120,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          )
        : Image.file(
            File(path),
            height: 120,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: imageWidget,
      ),
    );
  }

  double _bodyFontSize() {
    switch (note.textStyleType) {
      case 'h1':
        return 20;
      case 'h2':
        return 18;
      default:
        return 16;
    }
  }

  FontWeight _bodyFontWeight() {
    if (note.isBold) return FontWeight.bold;
    if (note.textStyleType == 'h1' || note.textStyleType == 'h2') {
      return FontWeight.w600;
    }
    return FontWeight.normal;
  }

  TextStyle _formattedBodyTextStyle({
    required Color textColor,
    required Color checkedColor,
    double? baseFontSize,
    bool isChecked = false,
  }) {
    final decorations = <TextDecoration>[];
    if (note.isUnderlined) decorations.add(TextDecoration.underline);
    if (isChecked) decorations.add(TextDecoration.lineThrough);

    return TextStyle(
      fontSize: baseFontSize ?? _bodyFontSize(),
      height: 1.4,
      fontWeight: _bodyFontWeight(),
      fontStyle: note.isItalic ? FontStyle.italic : FontStyle.normal,
      decoration: decorations.isEmpty
          ? TextDecoration.none
          : TextDecoration.combine(decorations),
      color: isChecked ? checkedColor : textColor,
    );
  }

  Widget _buildChecklistPreview({
    required Color textColor,
    required Color mutedColor,
  }) {
    const maxPreviewItems = 6;
    final visibleItems = note.checklist.take(maxPreviewItems).toList();
    final remainingCount = note.checklist.length - visibleItems.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final item in visibleItems)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  item.isChecked
                      ? Icons.check_box
                      : Icons.check_box_outline_blank,
                  size: 16,
                  color: mutedColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    item.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _formattedBodyTextStyle(
                      textColor: textColor,
                      checkedColor: mutedColor,
                      baseFontSize: 14,
                      isChecked: item.isChecked,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (remainingCount > 0)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '+ $remainingCount more',
              style: TextStyle(fontSize: 12, color: mutedColor),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;
    final hasChecklist = note.checklist.isNotEmpty;
    final hasCustomColor = note.colorValue != null;
    final cardColor =
        hasCustomColor ? Color(note.colorValue!) : colorScheme.surface;
    final primaryTextColor =
        hasCustomColor ? Colors.black87 : colorScheme.onSurface;
    final mutedColor =
        hasCustomColor ? Colors.black54 : appColors.mutedText;
    final bodyStyle = _formattedBodyTextStyle(
      textColor: primaryTextColor,
      checkedColor: mutedColor,
    );

    // GestureDetector detects taps, long-press, swipes etc.
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity, // take the full width of its column
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          border: Border.all(
            color: hasCustomColor ? Colors.black12 : appColors.cardBorder,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, // left-align text
          // mainAxisSize.min = column is only as tall as its content
          mainAxisSize: MainAxisSize.min,
          children: [
            if (note.imagePaths.isNotEmpty) _buildCardImage(),
            if (note.title.isNotEmpty) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      note.title,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        color: primaryTextColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _buildTrailingActions(context, iconColor: mutedColor),
                ],
              ),
              if (note.body.isNotEmpty || hasChecklist)
                const SizedBox(height: 12),
            ],
            if (hasChecklist)
              note.title.isEmpty
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildChecklistPreview(
                            textColor: primaryTextColor,
                            mutedColor: mutedColor,
                          ),
                        ),
                        const SizedBox(width: 4),
                        _buildTrailingActions(context, iconColor: mutedColor),
                      ],
                    )
                  : _buildChecklistPreview(
                      textColor: primaryTextColor,
                      mutedColor: mutedColor,
                    ),
            if (!hasChecklist && note.body.isNotEmpty)
              note.title.isEmpty
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            note.body,
                            maxLines: 8, // cut long notes like Keep does
                            overflow: TextOverflow.ellipsis,
                            style: bodyStyle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        _buildTrailingActions(context, iconColor: mutedColor),
                      ],
                    )
                  : Text(
                      note.body,
                      maxLines: 8, // cut long notes like Keep does
                      overflow: TextOverflow.ellipsis, // shows "..." when cut
                      style: bodyStyle,
                    ),
            if (note.title.isEmpty && note.body.isEmpty && !hasChecklist)
              Align(
                alignment: Alignment.topRight,
                child: _buildTrailingActions(context, iconColor: mutedColor),
              ),
          ],
        ),
      ),
    );
  }
}