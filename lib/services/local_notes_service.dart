import 'package:hive_ce/hive.dart';
import '../models/note.dart';

/// Local Hive-backed storage service for guest users' notes.
class LocalNotesService {
  static const String _boxName = 'guest_notes';

  Future<Box<Map>> _openBox() async {
    if (Hive.isBoxOpen(_boxName)) {
      return Hive.box<Map>(_boxName);
    }
    return Hive.openBox<Map>(_boxName);
  }

  Map<String, dynamic> _noteToMap(Note note, {DateTime? fallbackCreatedAt}) {
    final createdAt = note.createdAt ?? fallbackCreatedAt ?? DateTime.now();
    return {
      'title': note.title,
      'body': note.body,
      'category': note.category,
      'isArchived': note.isArchived,
      'isPinned': note.isPinned,
      'colorValue': note.colorValue,
      'isBold': note.isBold,
      'isItalic': note.isItalic,
      'isUnderlined': note.isUnderlined,
      'textStyleType': note.textStyleType,
      'checklist': note.checklist.map((item) => item.toMap()).toList(),
      'imagePaths': note.imagePaths,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  Note _noteFromMap(String id, Map data) {
    final rawCreatedAt = data['createdAt'];
    DateTime? createdAt;
    if (rawCreatedAt is DateTime) {
      createdAt = rawCreatedAt;
    } else if (rawCreatedAt is String) {
      createdAt = DateTime.tryParse(rawCreatedAt);
    }

    final rawChecklist = (data['checklist'] as List<dynamic>?) ?? [];
    final checklist = rawChecklist
        .whereType<Map>()
        .map((item) => ChecklistItem.fromMap(item))
        .toList();

    final rawImages = (data['imagePaths'] as List<dynamic>?) ?? [];
    final imagePaths = rawImages.whereType<String>().toList();

    return Note(
      id: id,
      title: (data['title'] as String?) ?? '',
      body: (data['body'] as String?) ?? '',
      category: data['category'] as String?,
      isArchived: (data['isArchived'] as bool?) ?? false,
      isPinned: (data['isPinned'] as bool?) ?? false,
      colorValue: data['colorValue'] as int?,
      isBold: (data['isBold'] as bool?) ?? false,
      isItalic: (data['isItalic'] as bool?) ?? false,
      isUnderlined: (data['isUnderlined'] as bool?) ?? false,
      textStyleType: (data['textStyleType'] as String?) ?? 'body',
      checklist: checklist,
      imagePaths: imagePaths,
      createdAt: createdAt,
    );
  }

  // Add note
  Future<Note> addNote(Note note) async {
    final box = await _openBox();
    final id = (note.id != null && note.id!.isNotEmpty)
        ? note.id!
        : DateTime.now().microsecondsSinceEpoch.toString();
    final createdAt = note.createdAt ?? DateTime.now();

    final savedNote = note.copyWith(
      id: id,
      createdAt: createdAt,
    );

    await box.put(id, _noteToMap(savedNote, fallbackCreatedAt: createdAt));
    return savedNote;
  }

  // Get all notes
  Future<List<Note>> getAllNotes() async {
    final box = await _openBox();
    final notes = box.toMap().entries.map((entry) {
      return _noteFromMap(entry.key.toString(), entry.value);
    }).toList();

    notes.sort((a, b) {
      final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });

    return notes;
  }

  // Update note
  Future<void> updateNote(Note note) async {
    if (note.id == null || note.id!.isEmpty) return;
    final box = await _openBox();
    if (!box.containsKey(note.id)) return;

    final existing = box.get(note.id);
    final existingCreatedAt = existing?['createdAt'] is String
        ? DateTime.tryParse(existing!['createdAt'] as String)
        : existing?['createdAt'] as DateTime?;

    await box.put(
      note.id,
      _noteToMap(note, fallbackCreatedAt: existingCreatedAt),
    );
  }

  // Delete note
  Future<void> deleteNote(String noteId) async {
    if (noteId.isEmpty) return;
    final box = await _openBox();
    await box.delete(noteId);
  }
}
