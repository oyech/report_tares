import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:flutter_test/flutter_test.dart';
import 'package:printing/printing.dart';
import 'package:report_tares/widgets/report_pdf_preview.dart';

class TestPage extends PdfRaster {
  TestPage() : super(2, 2, Uint8List(16));
  @override
  Future<Uint8List> toPng() async =>
      Uint8List.fromList(img.encodePng(img.Image(width: 2, height: 2)));
}

Stream<PdfRaster> failedRenderer(Uint8List _) async* {
  throw StateError('Native raster failed');
}

Stream<PdfRaster> goodRenderer(Uint8List _) async* {
  yield TestPage();
}

void main() {
  final bytes = Uint8List.fromList([1]);
  testWidgets(
      'Empty renderer shows an actionable error instead of blank preview',
      (tester) async {
    var retries = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ReportPdfPreview(
      document: Future.value(bytes),
      renderer: (_) => const Stream.empty(),
      onRetry: () => retries++,
    ))));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(find.text('Pratinjau PDF belum dapat ditampilkan.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    expect(retries, 1);
  });
  testWidgets('Render failure is visible and a replacement document recovers',
      (tester) async {
    Widget preview(Future<Uint8List> document, PdfPageRenderer renderer) =>
        MaterialApp(
            home: Scaffold(
                body: ReportPdfPreview(
          document: document,
          renderer: renderer,
          onRetry: () {},
        )));
    await tester.pumpWidget(preview(Future.value(bytes), failedRenderer));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Native raster failed'), findsOneWidget);
    await tester.pumpWidget(preview(Future.value(bytes), goodRenderer));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(find.text('Halaman 1'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });
  testWidgets('A late old request cannot replace the selected document',
      (tester) async {
    final old = Completer<Uint8List>();
    var renders = 0;
    Widget preview(Future<Uint8List> document) => MaterialApp(
            home: Scaffold(
                body: ReportPdfPreview(
          document: document,
          renderer: (_) {
            renders++;
            return goodRenderer(bytes);
          },
          onRetry: () {},
        )));
    await tester.pumpWidget(preview(old.future));
    await tester.pumpWidget(preview(Future.value(bytes)));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    old.complete(bytes);
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(renders, 1);
    expect(find.text('Halaman 1'), findsOneWidget);
  });
}
