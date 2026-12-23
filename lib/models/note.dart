// ============================================================
// lib/models/note.dart
// A "model" is a simple class that describes our data.
// Every note in the app is an object of this class.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';

class ChecklistItem {
  String text;
  bool isChecked;

  ChecklistItem({
    this.text = '',
    this.isChecked = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'text': text,
      'isChecked': isChecked,
    };
  }

  factory ChecklistItem.fromMap(Map<dynamic, dynamic> map) {
    return ChecklistItem(
      text: (map['text'] as String?) ?? '',
      isChecked: (map['isChecked'] as bool?) ?? false,
    );
  }
}

class Note {
  String? id;
  String title;
  String body;
  bool isArchived;
  bool isPinned;
  int? colorValue;
  bool isBold;
  bool isItalic;
  bool isUnderlined;
  String textStyleType; // 'body', 'h1', 'h2'
  List<ChecklistItem> checklist;
  List<String> imagePaths;
  DateTime? createdAt;

  // Named parameters in { } with default values.
  Note({
    this.id,
    this.title = '',
    this.body = '',
    this.isArchived = false,
    this.isPinned = false,
    this.colorValue,
    this.isBold = false,
    this.isItalic = false,
    this.isUnderlined = false,
    this.textStyleType = 'body',
    List<ChecklistItem>? checklist,
    List<String>? imagePaths,
    this.createdAt,
  })  : checklist = checklist ?? [],
        imagePaths = imagePaths ?? [];

  Note copyWith({
    String? id,
    String? title,
    String? body,
    bool? isArchived,
    bool? isPinned,
    int? colorValue,
    bool clearColor = false,
    bool? isBold,
    bool? isItalic,
    bool? isUnderlined,
    String? textStyleType,
    List<ChecklistItem>? checklist,
    List<String>? imagePaths,
    DateTime? createdAt,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      isArchived: isArchived ?? this.isArchived,
      isPinned: isPinned ?? this.isPinned,
      colorValue: clearColor ? null : (colorValue ?? this.colorValue),
      isBold: isBold ?? this.isBold,
      isItalic: isItalic ?? this.isItalic,
      isUnderlined: isUnderlined ?? this.isUnderlined,
      textStyleType: textStyleType ?? this.textStyleType,
      checklist: checklist ??
          this.checklist
              .map((item) =>
                  ChecklistItem(text: item.text, isChecked: item.isChecked))
              .toList(),
      imagePaths: imagePaths ?? List<String>.from(this.imagePaths),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // Convert Note object to a Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'body': body,
      'isArchived': isArchived,
      'isPinned': isPinned,
      'colorValue': colorValue,
      'isBold': isBold,
      'isItalic': isItalic,
      'isUnderlined': isUnderlined,
      'textStyleType': textStyleType,
      'checklist': checklist.map((item) => item.toMap()).toList(),
      'imagePaths': imagePaths,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  // Create a Note object from a Firestore DocumentSnapshot
  factory Note.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final rawCreatedAt = data['createdAt'];
    DateTime? createdAt;
    if (rawCreatedAt is Timestamp) {
      createdAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      createdAt = rawCreatedAt;
    }

    final rawChecklist = data['checklist'] as List<dynamic>? ?? [];
    final checklist = rawChecklist
        .whereType<Map>()
        .map((item) => ChecklistItem.fromMap(item))
        .toList();

    final rawImages = data['imagePaths'] as List<dynamic>? ?? [];
    final imagePaths = rawImages.whereType<String>().toList();

    return Note(
      id: doc.id,
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      isArchived: data['isArchived'] ?? false,
      isPinned: data['isPinned'] ?? false,
      colorValue: data['colorValue'] as int?,
      isBold: data['isBold'] ?? false,
      isItalic: data['isItalic'] ?? false,
      isUnderlined: data['isUnderlined'] ?? false,
      textStyleType: (data['textStyleType'] as String?) ?? 'body',
      checklist: checklist,
      imagePaths: imagePaths,
      createdAt: createdAt,
    );
  }
}
