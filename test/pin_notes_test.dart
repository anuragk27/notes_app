import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notes_app/models/note.dart';
import 'package:notes_app/widgets/note_card.dart';

void main() {
  test('Note defaults isPinned to false and includes it in toMap()', () {
    final note = Note(title: 'Test', body: 'Body');
    expect(note.isPinned, isFalse);
    expect(note.toMap()['isPinned'], isFalse);

    final pinnedNote = Note(title: 'Pinned', body: 'Body', isPinned: true);
    expect(pinnedNote.isPinned, isTrue);
    expect(pinnedNote.toMap()['isPinned'], isTrue);
  });

  testWidgets('NoteCard shows Pin above Archive and triggers pin action',
      (WidgetTester tester) async {
    NoteCardAction? selectedAction;
    final note = Note(id: '1', title: 'Sample', body: 'Content');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NoteCard(
            note: note,
            onTap: () {},
            onActionSelected: (action) => selectedAction = action,
          ),
        ),
      ),
    );

    // No pin indicator icon on card when unpinned
    expect(find.byIcon(Icons.push_pin), findsNothing);

    // Open the popup menu
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();

    final pinFinder = find.text('Pin');
    final archiveFinder = find.text('Archive');
    expect(pinFinder, findsOneWidget);
    expect(archiveFinder, findsOneWidget);

    // Verify Pin appears above Archive
    expect(
      tester.getTopLeft(pinFinder).dy,
      lessThan(tester.getTopLeft(archiveFinder).dy),
    );

    await tester.tap(pinFinder);
    await tester.pumpAndSettle();

    expect(selectedAction, NoteCardAction.pin);
  });

  testWidgets('NoteCard shows Unpin and pin icon when note is pinned',
      (WidgetTester tester) async {
    final note = Note(id: '1', title: 'Pinned', body: 'Content', isPinned: true);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NoteCard(
            note: note,
            onTap: () {},
            onActionSelected: (_) {},
          ),
        ),
      ),
    );

    // Pin indicator icon is visible on the card
    expect(find.byIcon(Icons.push_pin), findsOneWidget);

    // Open the popup menu and verify 'Unpin' is above 'Archive'
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();

    final unpinFinder = find.text('Unpin');
    final archiveFinder = find.text('Archive');
    expect(unpinFinder, findsOneWidget);
    expect(archiveFinder, findsOneWidget);
    expect(
      tester.getTopLeft(unpinFinder).dy,
      lessThan(tester.getTopLeft(archiveFinder).dy),
    );
  });
}
