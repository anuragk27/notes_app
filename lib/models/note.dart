// ============================================================
// lib/models/note.dart
// A "model" is a simple class that describes our data.
// Every note in the app is an object of this class.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';

class Note {
  String? id;
  String title;
  String body;
  bool isArchived;
  bool isPinned;
  DateTime? createdAt;

  // Named parameters in { } with default values.
  Note({
    this.id,
    this.title = '',
    this.body = '',
    this.isArchived = false,
    this.isPinned = false,
    this.createdAt,
  });

  // Convert Note object to a Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'body': body,
      'isArchived': isArchived,
      'isPinned': isPinned,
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

    return Note(
      id: doc.id,
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      isArchived: data['isArchived'] ?? false,
      isPinned: data['isPinned'] ?? false,
      createdAt: createdAt,
    );
  }
}
