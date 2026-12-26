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
      width: 26,
      height: 26,
      child: PopupMenuButton<NoteCardAction>(
        padding: EdgeInsets.zero,
        iconSize: 18,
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
        return 17;
      case 'h2':
        return 15.5;
      default:
        return 14;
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
      height: 1.45,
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
    const maxPreviewItems = 4;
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
                  size: 15,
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
                      baseFontSize: 13.5,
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

  String? _formatTimestamp(DateTime? createdAt) {
    if (createdAt == null) return null;
    final now = DateTime.now();
    final diff = now.difference(createdAt);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';

    final today = DateTime(now.year, now.month, now.day);
    final noteDay = DateTime(createdAt.year, createdAt.month, createdAt.day);
    final dayDiff = today.difference(noteDay).inDays;

    if (dayDiff == 0) return '${diff.inHours}h ago';
    if (dayDiff == 1) return 'Yesterday';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[createdAt.month - 1]} ${createdAt.day}';
  }

  String? _badgeLabel() {
    if (note.category != null && note.category!.isNotEmpty) {
      return note.category!;
    }
    if (note.checklist.isNotEmpty) {
      final done = note.checklist.where((item) => item.isChecked).length;
      return '$done/${note.checklist.length} done';
    }
    if (note.isPinned) return 'Pinned';
    if (note.imagePaths.isNotEmpty) return 'Image';
    return null;
  }

  Widget? _buildFooter(
    BuildContext context, {
    required Color accentColor,
    required Color mutedColor,
    required bool isDark,
  }) {
    final badge = _badgeLabel();
    final timestamp = _formatTimestamp(note.createdAt);
    if (badge == null && timestamp == null) return null;

    final pillBg = accentColor.withValues(alpha: isDark ? 0.22 : 0.14);
    final pillTextColor = isDark
        ? Color.lerp(accentColor, Colors.white, 0.45)!
        : Color.lerp(accentColor, Colors.black, 0.35)!;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          if (badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: pillBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: pillTextColor,
                ),
              ),
            ),
          const Spacer(),
          if (timestamp != null)
            Text(
              timestamp,
              style: TextStyle(
                fontSize: 11.5,
                color: mutedColor,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = context.appColors;
    final isDark = theme.brightness == Brightness.dark;
    final hasChecklist = note.checklist.isNotEmpty;

    final categoryColorVal = categoryAccentValue(note.category);
    final accentColor = categoryColorVal != null
        ? Color(categoryColorVal)
        : (note.colorValue != null
            ? Color(note.colorValue!)
            : colorScheme.primary);
    final titleColor = colorScheme.onSurface;
    final mutedColor = appColors.mutedText;
    final bodyStyle = _formattedBodyTextStyle(
      textColor: mutedColor,
      checkedColor: mutedColor.withValues(alpha: 0.65),
    );
    final footer = _buildFooter(
      context,
      accentColor: accentColor,
      mutedColor: mutedColor,
      isDark: isDark,
    );

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border.all(color: appColors.cardBorder),
          borderRadius: BorderRadius.circular(16),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: const Color(0xFF18182B).withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4.5,
              child: ColoredBox(color: accentColor),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: titleColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        _buildTrailingActions(context, iconColor: mutedColor),
                      ],
                    ),
                    if (note.body.isNotEmpty || hasChecklist)
                      const SizedBox(height: 6),
                  ],
                  if (hasChecklist)
                    note.title.isEmpty
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _buildChecklistPreview(
                                  textColor: mutedColor,
                                  mutedColor: mutedColor,
                                ),
                              ),
                              const SizedBox(width: 4),
                              _buildTrailingActions(
                                context,
                                iconColor: mutedColor,
                              ),
                            ],
                          )
                        : _buildChecklistPreview(
                            textColor: mutedColor,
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
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: bodyStyle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              _buildTrailingActions(
                                context,
                                iconColor: mutedColor,
                              ),
                            ],
                          )
                        : Text(
                            note.body,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: bodyStyle,
                          ),
                  if (note.title.isEmpty &&
                      note.body.isEmpty &&
                      !hasChecklist)
                    Align(
                      alignment: Alignment.topRight,
                      child: _buildTrailingActions(
                        context,
                        iconColor: mutedColor,
                      ),
                    ),
                  ?footer,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
