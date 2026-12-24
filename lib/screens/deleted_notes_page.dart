// ============================================================
// lib/screens/deleted_notes_page.dart
// Shows notes moved to trash. Supports restore & permanent delete.
// ============================================================

import 'package:material_ui/material_ui.dart';
import '../models/note.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class DeletedNotesPage extends StatelessWidget {
  const DeletedNotesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Deleted Notes'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: const DeletedNotesBody(),
    );
  }
}

class DeletedNotesBody extends StatefulWidget {
  final String query;
  final bool isReversed;

  const DeletedNotesBody({
    super.key,
    this.query = '',
    this.isReversed = false,
  });

  @override
  State<DeletedNotesBody> createState() => _DeletedNotesBodyState();
}

class _DeletedNotesBodyState extends State<DeletedNotesBody> {
  final FirestoreService _firestoreService = FirestoreService();

  Future<void> _restore(Note note) async {
    await _firestoreService.restoreNote(note);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Note restored to Notes')),
      );
    }
  } 

  Future<void> _permanentDelete(Note note) async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete permanently?'),
        content: const Text(
          'This note will be deleted forever and cannot be recovered.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: TextButton.styleFrom(foregroundColor: colorScheme.primary),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && note.id != null) {
      await _firestoreService.permanentlyDelete(note.id!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Note permanently deleted')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    return StreamBuilder<List<Note>>(
        stream: _firestoreService.getDeletedNotesStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) { 
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
                style: TextStyle(color: colorScheme.error),
                textAlign: TextAlign.center,
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final deleted = snapshot.data ?? [];

          if (deleted.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.delete_outline,
                        size: 64, color: appColors.mutedText),
                    const SizedBox(height: 16),
                    Text(
                      'No deleted notes',
                      style: TextStyle(
                          fontSize: 18, color: appColors.mutedText),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Notes you delete will appear here.',
                      style: TextStyle(
                          fontSize: 14, color: appColors.mutedText),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          var filtered = deleted.where((n) {
            final text = '${n.title} ${n.body}'.toLowerCase();
            return text.contains(widget.query.toLowerCase());
          }).toList();
          if (widget.isReversed) filtered = filtered.reversed.toList();

          if (filtered.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'No matching deleted notes found.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: appColors.mutedText),
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final note = filtered[index];
              return Container(
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  border: Border.all(color: appColors.cardBorder),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  title: note.title.isNotEmpty
                      ? Text(
                          note.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w500,
                          ),
                        )
                      : null,
                  subtitle: note.body.isNotEmpty
                      ? Padding(
                          padding: EdgeInsets.only(top: note.title.isNotEmpty ? 4 : 0),
                          child: Text(
                            note.body,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, height: 1.4),
                          ),
                        )
                      : null,
                  // Restore icon
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Restore',
                        icon: Icon(Icons.restore, color: appColors.mutedText),
                        onPressed: () => _restore(note),
                      ),
                      IconButton(
                        tooltip: 'Delete permanently',
                        icon: Icon(Icons.delete_forever,
                            color: colorScheme.error),
                        onPressed: () => _permanentDelete(note),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      );
  }
}
