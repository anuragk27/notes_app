import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notes_app/models/note.dart';
import 'package:notes_app/screens/note_editor_page.dart';
import 'package:notes_app/widgets/note_card.dart';

void main() {
  testWidgets('NoteEditorPage bottom + button opens Take photo, Add image, Tick boxes',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NoteEditorPage(note: Note(), isNew: true),
      ),
    );

    final addButton = find.byIcon(Icons.add_box_outlined);
    expect(addButton, findsOneWidget);

    await tester.tap(addButton);
    await tester.pumpAndSettle();

    expect(find.text('Take photo'), findsOneWidget);
    expect(find.text('Add image'), findsOneWidget);
    expect(find.text('Tick boxes'), findsOneWidget);
  });

  testWidgets('Tapping Tick boxes enables checklist mode and saves items',
      (WidgetTester tester) async {
    Note? savedNote;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              savedNote = await Navigator.push<Note>(
                context,
                MaterialPageRoute(
                  builder: (_) => NoteEditorPage(note: Note(), isNew: true),
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add_box_outlined));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tick boxes'));
    await tester.pumpAndSettle();

    expect(find.byType(Checkbox), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'List item'), 'Buy milk');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    expect(savedNote, isNotNull);
    expect(savedNote!.checklist.length, 1);
    expect(savedNote!.checklist.first.text, 'Buy milk');
    expect(savedNote!.checklist.first.isChecked, isTrue);
  });

  testWidgets('NoteCard renders checklist items', (WidgetTester tester) async {
    final note = Note(
      id: '1',
      title: 'Groceries',
      checklist: [
        ChecklistItem(text: 'Eggs', isChecked: false),
        ChecklistItem(text: 'Bread', isChecked: true),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NoteCard(note: note, onTap: () {}),
        ),
      ),
    );

    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Eggs'), findsOneWidget);
    expect(find.text('Bread'), findsOneWidget);
    expect(find.byIcon(Icons.check_box_outline_blank), findsOneWidget);
    expect(find.byIcon(Icons.check_box), findsOneWidget);
  });

  testWidgets('Palette button changes note color and NoteCard renders it',
      (WidgetTester tester) async {
    Note? savedNote;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              savedNote = await Navigator.push<Note>(
                context,
                MaterialPageRoute(
                  builder: (_) => NoteEditorPage(note: Note(), isNew: true),
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Note'), 'Colored note');

    await tester.tap(find.byIcon(Icons.palette_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Color'), findsOneWidget);

    // Tap Coral (0xFFFAAFA8) swatch
    final coralSwatch = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).color == const Color(0xFFFAAFA8),
    );
    expect(coralSwatch, findsOneWidget);
    await tester.tap(coralSwatch);
    await tester.pumpAndSettle();

    // Close bottom sheet and save
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    expect(savedNote, isNotNull);
    expect(savedNote!.colorValue, 0xFFFAAFA8);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NoteCard(note: savedNote!, onTap: () {}),
        ),
      ),
    );

    final cardContainer = tester.widget<Container>(
      find.descendant(
        of: find.byType(NoteCard),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == const Color(0xFFFAAFA8),
        ),
      ),
    );
    expect(cardContainer, isNotNull);
  });

  testWidgets('Text formatting button toggles H1, Bold, Italic, Underline and saves',
      (WidgetTester tester) async {
    Note? savedNote;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              savedNote = await Navigator.push<Note>(
                context,
                MaterialPageRoute(
                  builder: (_) => NoteEditorPage(note: Note(), isNew: true),
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Note'), 'Formatted');

    await tester.tap(find.byIcon(Icons.text_format));
    await tester.pumpAndSettle();

    await tester.tap(find.text('H1'));
    await tester.tap(find.byIcon(Icons.format_bold));
    await tester.tap(find.byIcon(Icons.format_italic));
    await tester.tap(find.byIcon(Icons.format_underlined));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    expect(savedNote, isNotNull);
    expect(savedNote!.textStyleType, 'h1');
    expect(savedNote!.isBold, isTrue);
    expect(savedNote!.isItalic, isTrue);
    expect(savedNote!.isUnderlined, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NoteCard(note: savedNote!, onTap: () {}),
        ),
      ),
    );

    final bodyText = tester.widget<Text>(find.text('Formatted'));
    expect(bodyText.style?.fontWeight, FontWeight.bold);
    expect(bodyText.style?.fontStyle, FontStyle.italic);
    expect(bodyText.style?.fontSize, 20);
  });
}
