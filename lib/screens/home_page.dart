import 'package:material_ui/material_ui.dart';
import '../models/note.dart';
import '../services/firestore_service.dart';
import '../widgets/keep_drawer.dart';
import '../widgets/note_card.dart';
import 'deleted_notes_page.dart';
import 'note_editor_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const Color bgColor = Colors.white;
  static const Color searchBarColor = Color(0xFFF1F3F4);

  final FirestoreService _firestoreService = FirestoreService();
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

    if (result == 'delete' && note != null && note.id != null) {
      // Soft-delete: move to trash collection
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
    } else if ((result == 'archive' || result == 'unarchive') &&
        note != null &&
        note.id != null) {
      final shouldArchive = result == 'archive';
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
    } else if (result is Note) {
      if (note == null || note.id == null) {
        await _firestoreService.addNote(result);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Note saved')),
          );
        }
      } else {
        await _firestoreService.updateNote(result);
        if (mounted) {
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
      appBar: selectedMenu == 4
          ? AppBar(
              backgroundColor: bgColor,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              ),
              title: const Text('Deleted Notes'),
            )
          : null,
      body: selectedMenu == 4
          ? const DeletedNotesBody()
          : SafeArea(
        child: Column(
          children: [
            _buildSearchBar(),
            Expanded(
              child: StreamBuilder<List<Note>>(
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

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final allNotes = snapshot.data ?? [];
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
                          style: const TextStyle(
                              fontSize: 16, color: Colors.grey),
                        ),
                      ),
                    );
                  }

                  return isGrid
                      ? _buildGrid(filtered)
                      : _buildList(filtered);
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
                    : 'Search your notes',
                border: InputBorder.none,
              ),
              style: const TextStyle(fontSize: 18),
            ),
          ),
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
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildGrid(List<Note> list) {
    final left = <Widget>[];
    final right = <Widget>[];
    for (int i = 0; i < list.length; i++) {
      final card = Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: NoteCard(
            note: list[i], onTap: () => _openEditor(note: list[i])),
      );
      (i % 2 == 0 ? left : right).add(card);
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 100),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Column(children: left)),
          const SizedBox(width: 10),
          Expanded(child: Column(children: right)),
        ],
      ),
    );
  }

  Widget _buildList(List<Note> list) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 100),
      itemCount: list.length,
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: NoteCard(
            note: list[i], onTap: () => _openEditor(note: list[i])),
      ),
    );
  }
}
