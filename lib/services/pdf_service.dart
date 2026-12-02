import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/note.dart';

/// Exception thrown when PDF generation, download, or sharing fails.
class PdfServiceException implements Exception {
  final String message;

  const PdfServiceException(this.message);

  @override
  String toString() => message;
}

/// Service responsible for generating, downloading, and sharing note PDFs.
class PdfService {
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Generates a formatted PDF document for [note] and returns its bytes.
  Future<Uint8List> generateNotePdf(
    Note note, {
    PdfPageFormat format = PdfPageFormat.a4,
  }) async {
    final trimmedTitle = note.title.trim();
    final trimmedBody = note.body.trim();

    if (trimmedTitle.isEmpty && trimmedBody.isEmpty) {
      throw const PdfServiceException(
        'Cannot generate a PDF for an empty note.',
      );
    }

    final displayTitle = trimmedTitle.isEmpty ? 'Untitled Note' : trimmedTitle;
    final createdDateText = formatCreatedDate(note.createdAt);

    try {
      final document = pw.Document(
        title: displayTitle,
        creator: 'Notes App',
      );

      document.addPage(
        pw.MultiPage(
          pageFormat: format,
          margin: const pw.EdgeInsets.all(40),
          footer: (context) => pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(
                fontSize: 10,
                color: PdfColors.grey600,
              ),
            ),
          ),
          build: (context) => [
            pw.Text(
              displayTitle,
              style: pw.TextStyle(
                fontSize: 22,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey900,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Text(
              'Created: $createdDateText',
              style: const pw.TextStyle(
                fontSize: 11,
                color: PdfColors.grey600,
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Divider(color: PdfColors.grey300, thickness: 1),
            pw.SizedBox(height: 16),
            if (trimmedBody.isNotEmpty)
              ..._buildBodyParagraphs(trimmedBody)
            else
              pw.Text(
                'No content.',
                style: pw.TextStyle(
                  fontSize: 13,
                  fontStyle: pw.FontStyle.italic,
                  color: PdfColors.grey500,
                ),
              ),
          ],
        ),
      );

      return await document.save();
    } on PdfServiceException {
      rethrow;
    } catch (e) {
      throw PdfServiceException('Failed to generate PDF: $e');
    }
  }

  /// Opens the platform print/save dialog so the user can download or print the PDF.
  Future<void> downloadNotePdf(Note note) async {
    final fileName = buildFileName(note);
    try {
      final completed = await Printing.layoutPdf(
        name: fileName,
        onLayout: (format) => generateNotePdf(note, format: format),
      );
      if (!completed) {
        return;
      }
    } on PdfServiceException {
      rethrow;
    } catch (e) {
      throw PdfServiceException('Failed to download PDF: $e');
    }
  }

  /// Opens the platform share sheet with the generated PDF.
  Future<void> shareNotePdf(Note note) async {
    final bytes = await generateNotePdf(note);
    final fileName = buildFileName(note);
    try {
      await Printing.sharePdf(bytes: bytes, filename: fileName);
    } catch (e) {
      throw PdfServiceException('Failed to share PDF: $e');
    }
  }

  /// Splits [body] into page-safe paragraph widgets so [pw.MultiPage] can
  /// paginate long notes cleanly without overflowing a single page.
  List<pw.Widget> _buildBodyParagraphs(String body) {
    const style = pw.TextStyle(
      fontSize: 13,
      lineSpacing: 5,
      color: PdfColors.grey800,
    );
    const maxCharsPerBlock = 1200;

    final widgets = <pw.Widget>[];
    for (final line in body.split('\n')) {
      final trimmedLine = line.trimRight();
      if (trimmedLine.isEmpty) {
        widgets.add(pw.SizedBox(height: 8));
        continue;
      }

      if (trimmedLine.length <= maxCharsPerBlock) {
        widgets.add(
          pw.Paragraph(
            text: trimmedLine,
            style: style,
            margin: const pw.EdgeInsets.only(bottom: 4),
          ),
        );
      } else {
        for (final chunk in _chunkText(trimmedLine, maxCharsPerBlock)) {
          widgets.add(
            pw.Paragraph(
              text: chunk,
              style: style,
              margin: const pw.EdgeInsets.only(bottom: 4),
            ),
          );
        }
      }
    }
    return widgets;
  }

  List<String> _chunkText(String text, int maxLength) {
    final chunks = <String>[];
    var start = 0;
    while (start < text.length) {
      var end = start + maxLength;
      if (end >= text.length) {
        chunks.add(text.substring(start));
        break;
      }
      final lastSpace = text.lastIndexOf(' ', end);
      if (lastSpace > start) {
        end = lastSpace;
      }
      chunks.add(text.substring(start, end).trimRight());
      start = end;
      while (start < text.length && text[start] == ' ') {
        start++;
      }
    }
    return chunks;
  }

  /// Builds a filesystem-safe `.pdf` filename from [note.title].
  String buildFileName(Note note) {
    final raw = note.title.trim();
    final sanitized = raw
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '')
        .replaceAll(RegExp(r'\s+'), '_');

    final base = sanitized.isEmpty ? 'note' : sanitized;
    final truncated = base.length > 50 ? base.substring(0, 50) : base;
    return '$truncated.pdf';
  }

  /// Formats [date] into a readable string, falling back to the current time if null.
  String formatCreatedDate(DateTime? date) {
    final target = (date ?? DateTime.now()).toLocal();
    final month = _months[target.month - 1];
    final hour24 = target.hour;
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    final minute = target.minute.toString().padLeft(2, '0');
    final period = hour24 >= 12 ? 'PM' : 'AM';
    return '$month ${target.day}, ${target.year} at $hour12:$minute $period';
  }
}
