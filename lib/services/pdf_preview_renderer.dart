import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

class PdfPreviewRenderer {
  static const _channel = MethodChannel('report_tares/pdf_preview');

  static Stream<PdfRaster> render(Uint8List bytes) async* {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.macOS) {
      // Screen preview does not need print resolution. A lower DPI reduces
      // raster time and memory while the exported PDF bytes remain unchanged.
      yield* Printing.raster(bytes, dpi: 84);
      return;
    }
    final document = await _channel
        .invokeMapMethod<String, dynamic>('open', {'bytes': bytes});
    if (document == null) throw StateError('PDF tidak dapat dibuka.');
    final id = document['id'] as String;
    try {
      for (var page = 0; page < (document['pages'] as int); page++) {
        final result = await _channel.invokeMapMethod<String, dynamic>(
            'render', {'id': id, 'page': page});
        if (result == null) {
          throw StateError('Halaman PDF tidak dapat dirender.');
        }
        yield _PngPage(result['width'] as int, result['height'] as int,
            result['png'] as Uint8List);
      }
    } finally {
      await _channel.invokeMethod<void>('close', {'id': id});
    }
  }
}

class _PngPage extends PdfRaster {
  final Uint8List png;
  _PngPage(int width, int height, this.png)
      : super(width, height, Uint8List(0));
  @override
  Future<Uint8List> toPng() async => png;
}
