import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../models/note.dart';
import '../services/pdf_service.dart';

/// Displays a live PDF preview of a [Note] with download/print and share actions.
class PdfPreviewPage extends StatefulWidget {
  final Note note;
  final PdfService? pdfService;

  const PdfPreviewPage({
    super.key,
    required this.note,
    this.pdfService,
  });

  @override
  State<PdfPreviewPage> createState() => _PdfPreviewPageState();
}

class _PdfPreviewPageState extends State<PdfPreviewPage> {
  late final PdfService _pdfService;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _pdfService = widget.pdfService ?? PdfService();
  }

  Future<void> _handleDownload() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await _pdfService.downloadNotePdf(widget.note);
    } on PdfServiceException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Unable to download PDF: $e');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _handleShare() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await _pdfService.shareNotePdf(widget.note);
    } on PdfServiceException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Unable to share PDF: $e');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.note.title.trim();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(title.isEmpty ? 'PDF Preview' : title),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'Download PDF',
            onPressed: _isBusy ? null : _handleDownload,
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share PDF',
            onPressed: _isBusy ? null : _handleShare,
          ),
        ],
      ),
      body: PdfPreview(
        build: (format) => _pdfService.generateNotePdf(
          widget.note,
          format: format,
        ),
        pdfFileName: _pdfService.buildFileName(widget.note),
        allowPrinting: true,
        allowSharing: true,
        canChangeOrientation: false,
        canChangePageFormat: false,
        canDebug: false,
        loadingWidget: const Center(child: CircularProgressIndicator()),
        onError: (context, error) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.picture_as_pdf_outlined,
                  size: 56,
                  color: Colors.redAccent,
                ),
                const SizedBox(height: 16),
                Text(
                  'Failed to generate PDF preview.\n$error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 15),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
