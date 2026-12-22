import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../models/note.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/local_notes_service.dart';
import '../widgets/keep_drawer.dart';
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
  static const Color bgColor = Colors.white;
  static const Color searchBarColor = Color(0xFFF1F3F4);

  final FirestoreService _firestoreService = FirestoreService();
  static final AuthService _authService = AuthService();

  LocalNotesService get _localNotesService => LocalNotesService();
  bool get _isGuest => _safeCurrentUser() == null;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int selectedMenu = 0;
  bool isGrid = true;
  bool isReversed = false;
  String query = '';

  void _onMenuSelect(int index) {
    // 0 = Notes, 3 = Archive, 4 = Deleted
    const selectable = [0, 3, 4];
    if (selectable.contains(index)) {
      setState(() => selectedMenu = index);
    }
  }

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
            onPressed: () => setState(() => selectedMenu = 4),
          ),
        ),
      );
    }
  }

  Future<void> _setArchived(Note note, bool shouldArchive) async {
    if (note.id == null) return;
    if (_isGuest) {
      final updated = Note(
        id: note.id,
        title: note.title,
        body: note.body,
        isArchived: shouldArchive,
        isPinned: note.isPinned,
        createdAt: note.createdAt,
      );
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
                  Note(
                    id: note.id,
                    title: note.title,
                    body: note.body,
                    isArchived: !shouldArchive,
                    isPinned: note.isPinned,
                    createdAt: note.createdAt,
                  ),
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
      final updated = Note(
        id: note.id,
        title: note.title,
        body: note.body,
        isArchived: note.isArchived,
        isPinned: shouldPin,
        createdAt: note.createdAt,
      );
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
                  Note(
                    id: note.id,
                    title: note.title,
                    body: note.body,
                    isArchived: note.isArchived,
                    isPinned: !shouldPin,
                    createdAt: note.createdAt,
                  ),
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
    final result = await Navigator.push<Object?>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            NoteEditorPage(note: note ?? Note(), isNew: note == null),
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
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: bgColor,
      drawer: KeepDrawer(selectedIndex: selectedMenu, onSelect: _onMenuSelect),
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchBar(),
            Expanded(
              child: selectedMenu == 4
                  ? (_isGuest
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32.0),
                            child: Text(
                              'Sign in to use Trash. Guest notes are deleted permanently.',
                              textAlign: TextAlign.center,
                              style:
                                  TextStyle(fontSize: 16, color: Colors.grey),
                            ),
                          ),
                        )
                      : DeletedNotesBody(query: query, isReversed: isReversed))
                  : _isGuest
                      ? FutureBuilder<List<Note>>(
                          future: _localNotesService.getAllNotes(),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24.0),
                                  child: Text(
                                    'Error loading local notes: ${snapshot.error}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Colors.red),
                                  ),
                                ),
                              );
                            }

                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                  child: CircularProgressIndicator());
                            }

                            final allNotes = (snapshot.data ?? [])
                                .where((n) => n.isArchived == (selectedMenu == 3))
                                .toList();
                            return _buildNotesContent(allNotes);
                          },
                        )
                      : StreamBuilder<List<Note>>(
                          stream: selectedMenu == 3
                              ? _firestoreService.getArchivedNotesStream()
                              : _firestoreService.getNotesStream(),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24.0),
                                  child: Text(
                                    'Error connecting to Firestore: ${snapshot.error}\n\n'
                                    'Make sure Firestore Database rules in Firebase Console allow read/write.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Colors.red),
                                  ),
                                ),
                              );
                            }

                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                  child: CircularProgressIndicator());
                            }

                            return _buildNotesContent(snapshot.data ?? []);
                          },
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: (selectedMenu == 3 || selectedMenu == 4)
          ? null
          : FloatingActionButton(
              onPressed: () => _openEditor(),
              backgroundColor: const Color(0xFF2B50AA),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
              child: const Icon(Icons.add, size: 36),
            ),
    );
  }

  Widget _buildNotesContent(List<Note> allNotes) {
    var filtered = allNotes.where((n) {
      final text = '${n.title} ${n.body}'.toLowerCase();
      return text.contains(query.toLowerCase());
    }).toList();

    if (isReversed) filtered = filtered.reversed.toList();

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Text(
            query.isEmpty
                ? (selectedMenu == 3
                    ? 'Your archived notes appear here.'
                    : 'No notes yet. Tap + to add your first note!')
                : 'No matching notes found.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ),
      );
    }

    if (selectedMenu == 3) {
      return _buildArchivedList(filtered);
    }

    final pinned = filtered.where((n) => n.isPinned).toList();
    final others = filtered.where((n) => !n.isPinned).toList();

    if (pinned.isEmpty) {
      return isGrid ? _buildGrid(others) : _buildList(others);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('PINNED'),
          isGrid ? _buildGridColumns(pinned) : _buildListColumn(pinned),
          if (others.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildSectionHeader('OTHERS'),
            isGrid ? _buildGridColumns(others) : _buildListColumn(others),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
          color: Color(0xFF5F6368),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: searchBarColor,
        borderRadius: BorderRadius.circular(30),
      ),
      height: 56,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          Expanded(
            child: TextField(
              onChanged: (v) => setState(() => query = v),
              decoration: InputDecoration(
                hintText: selectedMenu == 3
                    ? 'Search archived notes'
                    : selectedMenu == 4
                        ? 'Search deleted notes'
                        : 'Search your notes',
                border: InputBorder.none,
              ),
              style: const TextStyle(fontSize: 18),
            ),
          ),
          if (selectedMenu == 0)
            IconButton(
              icon: Icon(isGrid
                  ? Icons.view_agenda_outlined
                  : Icons.grid_view),
              onPressed: () => setState(() => isGrid = !isGrid),
            ),
          IconButton(
            icon: const Icon(Icons.swap_vert),
            onPressed: () => setState(() => isReversed = !isReversed),
          ),
          _buildAccountButton(),
          const SizedBox(width: 4),
        ],
      ),
    );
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
    final initial = label.isNotEmpty ? label[0].toLowerCase() : '';

    return IconButton(
      tooltip: user == null ? 'Continue with Google' : label,
      icon: user == null
          ? const Icon(Icons.account_circle_outlined, size: 28)
          : CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF5C6BC0),
              backgroundImage:
                  user.photoURL != null ? NetworkImage(user.photoURL!) : null,
              child: user.photoURL == null
                  ? Text(
                      initial.isNotEmpty ? initial : 'a',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    )
                  : null,
            ),
      onPressed: () async {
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
    );
  }

  Widget _buildGridColumns(List<Note> list) {
    final left = <Widget>[];
    final right = <Widget>[];
    for (int i = 0; i < list.length; i++) {
      final card = Padding(
        padding: const EdgeInsets.only(bottom: 10),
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
        const SizedBox(width: 10),
        Expanded(child: Column(children: right)),
      ],
    );
  }

  Widget _buildGrid(List<Note> list) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 100),
      child: _buildGridColumns(list),
    );
  }

  Widget _buildArchivedList(List<Note> list) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final note = list[index];
        return Container(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE0E0E0)),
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
                  icon: const Icon(
                    Icons.unarchive_outlined,
                    color: Color(0xFF5F6368),
                  ),
                  onPressed: () => _setArchived(note, false),
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Color(0xFF5F6368)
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

  Widget _buildListColumn(List<Note> list) {
    return Column(
      children: [
        for (final note in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: NoteCard(
              note: note,
              onTap: () => _openEditor(note: note),
              onActionSelected: (action) => _handleNoteAction(note, action),
            ),
          ),
      ],
    );
  }

  Widget _buildList(List<Note> list) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 100),
      itemCount: list.length,
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: NoteCard(
          note: list[i],
          onTap: () => _openEditor(note: list[i]),
          onActionSelected: (action) => _handleNoteAction(list[i], action),
        ),
      ),
    );
  }
}
