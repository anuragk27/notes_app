import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../models/note.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/local_notes_service.dart';
import '../theme/app_theme.dart';
import '../widgets/note_card.dart';
import 'deleted_notes_page.dart';
import 'note_editor_page.dart';
import 'pdf_preview_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const String _filterAll = 'All';
  static const String _filterPinned = 'Pinned';
  static const String _filterArchived = 'Archived';
  static const String _filterDeleted = 'Deleted';

  final FirestoreService _firestoreService = FirestoreService();
  static final AuthService _authService = AuthService();

  LocalNotesService get _localNotesService => LocalNotesService();
  bool get _isGuest => _safeCurrentUser() == null;

  String selectedFilter = _filterAll;
  bool isGrid = false;
  bool isSearchOpen = false;
  String query = '';

  bool get _isArchivedTab => selectedFilter == _filterArchived;
  bool get _isDeletedTab => selectedFilter == _filterDeleted;

  Future<void> _moveToTrash(Note note) async {
    if (note.id == null) return;
    if (_isGuest) {
      await _localNotesService.deleteNote(note.id!);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Note deleted')),
        );
      }
      return;
    }
    await _firestoreService.moveToTrash(note);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Note moved to Deleted'),
          action: SnackBarAction(
            label: 'VIEW',
            onPressed: () => setState(() => selectedFilter = _filterDeleted),
          ),
        ),
      );
    }
  }

  Future<void> _setArchived(Note note, bool shouldArchive) async {
    if (note.id == null) return;
    if (_isGuest) {
      final updated = note.copyWith(isArchived: shouldArchive);
      await _localNotesService.updateNote(updated);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(shouldArchive ? 'Note archived' : 'Note unarchived'),
            action: SnackBarAction(
              label: 'UNDO',
              onPressed: () async {
                await _localNotesService.updateNote(
                  note.copyWith(isArchived: !shouldArchive),
                );
                if (mounted) setState(() {});
              },
            ),
          ),
        );
      }
      return;
    }
    await _firestoreService.setArchived(note.id!, shouldArchive);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(shouldArchive ? 'Note archived' : 'Note unarchived'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () =>
                _firestoreService.setArchived(note.id!, !shouldArchive),
          ),
        ),
      );
    }
  }

  Future<void> _setPinned(Note note, bool shouldPin) async {
    if (note.id == null) return;
    if (_isGuest) {
      final updated = note.copyWith(isPinned: shouldPin);
      await _localNotesService.updateNote(updated);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(shouldPin ? 'Note pinned' : 'Note unpinned'),
            action: SnackBarAction(
              label: 'UNDO',
              onPressed: () async {
                await _localNotesService.updateNote(
                  note.copyWith(isPinned: !shouldPin),
                );
                if (mounted) setState(() {});
              },
            ),
          ),
        );
      }
      return;
    }
    await _firestoreService.setPinned(note.id!, shouldPin);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(shouldPin ? 'Note pinned' : 'Note unpinned'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () => _firestoreService.setPinned(note.id!, !shouldPin),
          ),
        ),
      );
    }
  }

  Future<void> _handleNoteAction(Note note, NoteCardAction action) async {
    switch (action) {
      case NoteCardAction.pin:
        await _setPinned(note, !note.isPinned);
        break;
      case NoteCardAction.archive:
        await _setArchived(note, !note.isArchived);
        break;
      case NoteCardAction.downloadPdf:
        if (note.title.trim().isEmpty && note.body.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Add a title or content before downloading a PDF.'),
            ),
          );
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PdfPreviewPage(note: note)),
        );
        break;
      case NoteCardAction.delete:
        await _moveToTrash(note);
        break;
    }
  }

  // Opens the editor to create or edit a note
  Future<void> _openEditor({Note? note}) async {
    final defaultCategory = kNoteCategories.any((c) => c.name == selectedFilter)
        ? selectedFilter
        : null;

    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorPage(
          note: note ?? Note(category: defaultCategory),
          isNew: note == null,
        ),
      ),
    );

    if (!mounted || result == null) return;

    if (result is Note) {
      if (note == null || note.id == null) {
        if (_isGuest) {
          await _localNotesService.addNote(result);
        } else {
          await _firestoreService.addNote(result);
        }
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Note saved')),
          );
        }
      } else {
        if (_isGuest) {
          await _localNotesService.updateNote(result);
        } else {
          await _firestoreService.updateNote(result);
        }
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Note updated')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    return Scaffold(
      body: SafeArea(
        child: _isDeletedTab
            ? Column(
                children: [
                  _buildHeader(pinnedCount: 0),
                  if (isSearchOpen) _buildSearchField(),
                  _buildCategoryChips(pinnedCount: 0),
                  Expanded(
                    child: _isGuest
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32.0),
                              child: Text(
                                'Sign in to use Trash. Guest notes are deleted permanently.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: appColors.mutedText,
                                ),
                              ),
                            ),
                          )
                        : DeletedNotesBody(query: query),
                  ),
                ],
              )
            : _isGuest
                ? FutureBuilder<List<Note>>(
                    future: _localNotesService.getAllNotes(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Column(
                          children: [
                            _buildHeader(pinnedCount: 0),
                            _buildCategoryChips(pinnedCount: 0),
                            Expanded(
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24.0),
                                  child: Text(
                                    'Error loading local notes: ${snapshot.error}',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: colorScheme.error),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      }

                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Column(
                          children: [
                            _buildHeader(pinnedCount: 0),
                            _buildCategoryChips(pinnedCount: 0),
                            const Expanded(
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          ],
                        );
                      }

                      final allLocal = snapshot.data ?? [];
                      final activeNotes =
                          allLocal.where((n) => !n.isArchived).toList();
                      final archivedNotes =
                          allLocal.where((n) => n.isArchived).toList();
                      final pinnedCount =
                          activeNotes.where((n) => n.isPinned).length;

                      return Column(
                        children: [
                          _buildHeader(pinnedCount: pinnedCount),
                          if (isSearchOpen) _buildSearchField(),
                          _buildCategoryChips(pinnedCount: pinnedCount),
                          Expanded(
                            child: _buildNotesContent(
                              _isArchivedTab ? archivedNotes : activeNotes,
                            ),
                          ),
                        ],
                      );
                    },
                  )
                : StreamBuilder<List<Note>>(
                    stream: _isArchivedTab
                        ? _firestoreService.getArchivedNotesStream()
                        : _firestoreService.getNotesStream(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Column(
                          children: [
                            _buildHeader(pinnedCount: 0),
                            _buildCategoryChips(pinnedCount: 0),
                            Expanded(
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24.0),
                                  child: Text(
                                    'Error connecting to Firestore: ${snapshot.error}\n\n'
                                    'Make sure Firestore Database rules in Firebase Console allow read/write.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: colorScheme.error),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      }

                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Column(
                          children: [
                            _buildHeader(pinnedCount: 0),
                            _buildCategoryChips(pinnedCount: 0),
                            const Expanded(
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          ],
                        );
                      }

                      final notes = snapshot.data ?? [];
                      final pinnedCount = _isArchivedTab
                          ? 0
                          : notes.where((n) => n.isPinned).length;

                      return Column(
                        children: [
                          _buildHeader(pinnedCount: pinnedCount),
                          if (isSearchOpen) _buildSearchField(),
                          _buildCategoryChips(pinnedCount: pinnedCount),
                          Expanded(child: _buildNotesContent(notes)),
                        ],
                      );
                    },
                  ),
      ),
      floatingActionButton: (_isArchivedTab || _isDeletedTab)
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openEditor(),
              icon: const Icon(Icons.add, size: 22),
              label: const Text(
                'New',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
    );
  }

  Widget _buildHeader({required int pinnedCount}) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 8),
      child: Row(
        children: [
          Text(
            'Notes',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: colorScheme.onSurface,
            ),
          ),
          const Spacer(),
          if (!_isArchivedTab && !_isDeletedTab)
            _headerIconButton(
              icon: isGrid ? Icons.view_agenda_outlined : Icons.grid_view,
              tooltip: isGrid ? 'List view' : 'Grid view',
              bgColor: appColors.searchBar,
              iconColor: colorScheme.onSurfaceVariant,
              onPressed: () => setState(() => isGrid = !isGrid),
            ),
          const SizedBox(width: 8),
          _headerIconButton(
            icon: isSearchOpen ? Icons.close : Icons.search,
            tooltip: isSearchOpen ? 'Close search' : 'Search notes',
            bgColor: isSearchOpen
                ? colorScheme.primaryContainer
                : appColors.searchBar,
            iconColor: isSearchOpen
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
            onPressed: () {
              setState(() {
                isSearchOpen = !isSearchOpen;
                if (!isSearchOpen) query = '';
              });
            },
          ),
          const SizedBox(width: 8),
          _buildAccountButton(),
        ],
      ),
    );
  }

  Widget _headerIconButton({
    required IconData icon,
    required String tooltip,
    required Color bgColor,
    required Color iconColor,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: bgColor,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, size: 20, color: iconColor),
        constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        padding: EdgeInsets.zero,
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildSearchField() {
    final appColors = context.appColors;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: appColors.searchBar,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: appColors.cardBorder),
      ),
      height: 46,
      child: Row(
        children: [
          Icon(Icons.search, size: 20, color: appColors.mutedText),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              autofocus: true,
              onChanged: (v) => setState(() => query = v),
              decoration: InputDecoration(
                hintText: _isArchivedTab
                    ? 'Search archived notes'
                    : _isDeletedTab
                        ? 'Search deleted notes'
                        : 'Search notes...',
                hintStyle: TextStyle(color: appColors.mutedText, fontSize: 15),
                border: InputBorder.none,
                isDense: true,
              ),
              style: TextStyle(fontSize: 15, color: colorScheme.onSurface),
            ),
          ),
          if (query.isNotEmpty)
            GestureDetector(
              onTap: () => setState(() => query = ''),
              child: Icon(Icons.clear, size: 18, color: appColors.mutedText),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips({required int pinnedCount}) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    final chips = <_FilterChipItem>[
      const _FilterChipItem(id: _filterAll, label: 'All'),
      _FilterChipItem(
        id: _filterPinned,
        label: pinnedCount > 0 ? 'Pinned · $pinnedCount' : 'Pinned',
      ),
      for (final cat in kNoteCategories)
        _FilterChipItem(id: cat.name, label: cat.name),
      const _FilterChipItem(id: _filterArchived, label: 'Archived'),
      const _FilterChipItem(id: _filterDeleted, label: 'Deleted'),
    ];

    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final chip = chips[index];
          final selected = selectedFilter == chip.id;

          return GestureDetector(
            onTap: () => setState(() => selectedFilter = chip.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
              decoration: BoxDecoration(
                color: selected ? colorScheme.primary : appColors.searchBar,
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Text(
                chip.label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? colorScheme.onPrimary : appColors.mutedText,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildNotesContent(List<Note> allNotes) {
    var filtered = allNotes.where((n) {
      if (!_isArchivedTab) {
        if (selectedFilter == _filterPinned && !n.isPinned) {
          return false;
        }
        if (kNoteCategories.any((c) => c.name == selectedFilter) &&
            n.category != selectedFilter) {
          return false;
        }
      }

      if (query.isEmpty) return true;
      final checklistText = n.checklist.map((c) => c.text).join(' ');
      final text =
          '${n.title} ${n.body} ${n.category ?? ''} $checklistText'.toLowerCase();
      return text.contains(query.toLowerCase());
    }).toList();

    if (filtered.isEmpty) {
      String emptyText;
      if (query.isNotEmpty) {
        emptyText = 'No matching notes found.';
      } else if (_isArchivedTab) {
        emptyText = 'Your archived notes appear here.';
      } else if (selectedFilter == _filterPinned) {
        emptyText = 'No pinned notes yet.';
      } else if (selectedFilter != _filterAll) {
        emptyText = 'No notes in $selectedFilter yet.';
      } else {
        emptyText = 'No notes yet. Tap + New to add your first note!';
      }

      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Text(
            emptyText,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: context.appColors.mutedText),
          ),
        ),
      );
    }

    if (_isArchivedTab) {
      return _buildArchivedList(filtered);
    }

    if (selectedFilter == _filterAll) {
      final pinned = filtered.where((n) => n.isPinned).toList();
      final others = filtered.where((n) => !n.isPinned).toList();

      if (pinned.isNotEmpty) {
        final ordered = [...pinned, ...others];
        return isGrid ? _buildGrid(ordered) : _buildList(ordered);
      }
    }

    return isGrid ? _buildGrid(filtered) : _buildList(filtered);
  }

  User? _safeCurrentUser() {
    try {
      return _authService.currentUser;
    } catch (_) {
      return null;
    }
  }

  Widget _buildAccountButton() {
    final user = _safeCurrentUser();
    final label = (user?.displayName?.trim().isNotEmpty ?? false)
        ? user!.displayName!.trim()
        : (user?.email?.trim() ?? '');
    final initial = label.isNotEmpty ? label[0].toUpperCase() : 'A';
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: () async {
        if (user == null) {
          try {
            await _authService.signInWithGoogle();
            if (mounted) setState(() {});
            debugPrint('Google authentication successful');
          } catch (e) {
            debugPrint('Google authentication failed: $e');
          }
          return;
        }

        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(user.displayName ?? 'Google Account'),
            content: Text(user.email ?? 'Signed in'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Close'),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.of(dialogContext).pop();
                  await _authService.logout();
                  if (mounted) setState(() {});
                },
                child: const Text('Sign out'),
              ),
            ],
          ),
        );
      },
      child: Tooltip(
        message: user == null ? 'Continue with Google' : label,
        child: CircleAvatar(
          radius: 20,
          backgroundColor: colorScheme.primary,
          backgroundImage:
              user?.photoURL != null ? NetworkImage(user!.photoURL!) : null,
          child: user?.photoURL == null
              ? Text(
                  initial,
                  style: TextStyle(
                    color: colorScheme.onPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildGridColumns(List<Note> list) {
    final left = <Widget>[];
    final right = <Widget>[];
    for (int i = 0; i < list.length; i++) {
      final card = Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: NoteCard(
          note: list[i],
          onTap: () => _openEditor(note: list[i]),
          onActionSelected: (action) => _handleNoteAction(list[i], action),
        ),
      );
      (i % 2 == 0 ? left : right).add(card);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Column(children: left)),
        const SizedBox(width: 12),
        Expanded(child: Column(children: right)),
      ],
    );
  }

  Widget _buildGrid(List<Note> list) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      child: _buildGridColumns(list),
    );
  }

  Widget _buildArchivedList(List<Note> list) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final note = list[index];
        return Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border.all(color: appColors.cardBorder),
            borderRadius: BorderRadius.circular(14),
          ),
          child: ListTile(
            onTap: () => _openEditor(note: note),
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
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Unarchive',
                  icon: Icon(
                    Icons.unarchive_outlined,
                    color: appColors.mutedText,
                  ),
                  onPressed: () => _setArchived(note, false),
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: Icon(
                    Icons.delete_outline,
                    color: appColors.mutedText,
                  ),
                  onPressed: () => _moveToTrash(note),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildList(List<Note> list) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      itemCount: list.length,
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: NoteCard(
          note: list[i],
          onTap: () => _openEditor(note: list[i]),
          onActionSelected: (action) => _handleNoteAction(list[i], action),
        ),
      ),
    );
  }
}

class _FilterChipItem {
  final String id;
  final String label;

  const _FilterChipItem({required this.id, required this.label});
}
