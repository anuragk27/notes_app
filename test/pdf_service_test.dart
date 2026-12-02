import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notes_app/models/note.dart';
import 'package:notes_app/screens/note_editor_page.dart';
import 'package:notes_app/screens/pdf_preview_page.dart';
import 'package:notes_app/services/pdf_service.dart';

void main() {
  group('PdfService', () {
    final pdfService = PdfService();

    test('generateNotePdf returns valid PDF bytes for a populated note', () async {
      final note = Note(
        id: '1',
        title: 'Meeting Notes',
        body: 'Discuss roadmap and Q3 deliverables.',
        createdAt: DateTime(2026, 12, 2, 14, 30),
      );

      final bytes = await pdfService.generateNotePdf(note);

      expect(bytes, isNotEmpty);
      // PDF files always start with "%PDF-"
      expect(utf8.decode(bytes.take(5).toList()), '%PDF-');
    });

    test('generateNotePdf paginates very long multi-line and single-paragraph notes', () async {
      final longMultiLineBody = List.generate(
        150,
        (i) => 'Line ${i + 1}: Detailed note content for multi-page PDF rendering.',
      ).join('\n');
      final longSingleParagraph = List.filled(
        400,
        'Continuous paragraph content without line breaks.',
      ).join(' ');

      final multiPageBytes = await pdfService.generateNotePdf(
        Note(
          id: 'long-1',
          title: 'Long Multi-line Note',
          body: longMultiLineBody,
          createdAt: DateTime(2026, 12, 2, 17, 20),
        ),
      );
      expect(utf8.decode(multiPageBytes.take(5).toList()), '%PDF-');

      final singleParaBytes = await pdfService.generateNotePdf(
        Note(
          id: 'long-2',
          title: 'Long Single Paragraph Note',
          body: longSingleParagraph,
          createdAt: DateTime(2026, 12, 2, 17, 20),
        ),
      );
      expect(utf8.decode(singleParaBytes.take(5).toList()), '%PDF-');
    });

    test('generateNotePdf throws PdfServiceException for an empty note', () async {
      final emptyNote = Note(title: '   ', body: '');

      await expectLater(
        () => pdfService.generateNotePdf(emptyNote),
        throwsA(isA<PdfServiceException>()),
      );
    });

    test('buildFileName sanitizes special characters and falls back to note.pdf', () {
      expect(
        pdfService.buildFileName(Note(title: 'Project: Plan/2026?*')),
        'Project_Plan2026.pdf',
      );
      expect(
        pdfService.buildFileName(Note(title: '   ')),
        'note.pdf',
      );
    });

    test('formatCreatedDate formats date and time consistently', () {
      final formatted = pdfService.formatCreatedDate(
        DateTime(2026, 12, 2, 17, 5),
      );
      expect(formatted, 'Dec 2, 2026 at 5:05 PM');
    });
  });

  group('PDF UI integration', () {
    testWidgets('NoteEditorPage shows SnackBar when downloading an empty note', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: NoteEditorPage(
            note: Note(),
            isNew: true,
          ),
        ),
      );

      final downloadButton = find.byTooltip('Download PDF');
      expect(downloadButton, findsOneWidget);

      await tester.tap(downloadButton);
      await tester.pump();

      expect(
        find.text('Add a title or content before downloading a PDF.'),
        findsOneWidget,
      );
    });

    testWidgets('NoteEditorPage navigates to PdfPreviewPage for non-empty note', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: NoteEditorPage(
            note: Note(
              id: 'n1',
              title: 'Shopping List',
              body: 'Milk\nEggs\nBread',
              createdAt: DateTime(2026, 12, 2, 10, 0),
            ),
            isNew: false,
          ),
        ),
      );

      await tester.tap(find.byTooltip('Download PDF'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(PdfPreviewPage), findsOneWidget);
      expect(find.byTooltip('Share PDF'), findsOneWidget);
    });
  });
}
