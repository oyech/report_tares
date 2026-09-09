import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:report_tares/services/pdf_preview_renderer.dart';

typedef PdfPageRenderer = Stream<PdfRaster> Function(Uint8List bytes);

/// Owns each render request so late pages from an old template cannot replace
/// the current preview. Empty or stalled renderers produce a retryable error.
class ReportPdfPreview extends StatefulWidget {
  final Future<Uint8List> document;
  final VoidCallback onRetry;
  final PdfPageRenderer? renderer;
  const ReportPdfPreview(
      {super.key,
      required this.document,
      required this.onRetry,
      this.renderer});

  @override
  State<ReportPdfPreview> createState() => _ReportPdfPreviewState();
}

class _ReportPdfPreviewState extends State<ReportPdfPreview> {
  final List<Uint8List> _pages = [];
  int _request = 0;
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _render();
  }

  @override
  void didUpdateWidget(ReportPdfPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.document != widget.document) _render();
  }

  Future<void> _render() async {
    final request = ++_request;
    _pages.clear();
    _loading = true;
    _error = null;
    try {
      final bytes = await widget.document;
      if (!mounted || request != _request) return;
      final stream =
          widget.renderer?.call(bytes) ?? PdfPreviewRenderer.render(bytes);
      await for (final page in stream.timeout(const Duration(seconds: 30))) {
        final png = await page.toPng().timeout(const Duration(seconds: 15));
        if (!mounted || request != _request) return;
        if (png.isEmpty || page.width <= 0 || page.height <= 0) {
          throw StateError('Renderer mengembalikan halaman kosong.');
        }
        setState(() => _pages.add(png));
      }
      if (!mounted || request != _request) return;
      if (_pages.isEmpty) {
        throw StateError('Tidak ada halaman PDF yang dapat ditampilkan.');
      }
      setState(() => _loading = false);
    } catch (error) {
      if (!mounted || request != _request) return;
      debugPrint('PDF preview failed: $error');
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  @override
  void dispose() {
    _request++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.picture_as_pdf_outlined, size: 40),
                  const SizedBox(height: 12),
                  const Text('Pratinjau PDF belum dapat ditampilkan.',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text('$_error',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                      onPressed: widget.onRetry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba lagi')),
                ],
              )));
    }
    if (_pages.isEmpty) {
      return const Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        CircularProgressIndicator(),
        SizedBox(height: 12),
        Text('Menyiapkan pratinjau PDF...'),
      ]));
    }
    return Column(children: [
      if (_loading) const LinearProgressIndicator(),
      Expanded(
          child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _pages.length,
        itemBuilder: (_, index) => Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(children: [
                Text('Halaman ${index + 1}',
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
                ColoredBox(
                    color: Colors.white,
                    child: Image.memory(
                      _pages[index],
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                      errorBuilder: (_, error, stack) => Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text('Gagal menampilkan halaman: $error'),
                      ),
                    )),
              ])),
        )),
      )),
    ]);
  }
}
