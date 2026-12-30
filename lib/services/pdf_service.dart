import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/note_models.dart';

/// Handles importing PDFs into editable PadPages and exporting pages back to PDF.
class PdfService {
  /// Picks a PDF file and rasterizes its pages into [PadPage]s.
  Future<List<PadPage>> importPdfPages() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return [];

    Uint8List? bytes = result.files.first.bytes;
    if (bytes == null && result.files.first.path != null) {
      bytes = await File(result.files.first.path!).readAsBytes();
    }
    if (bytes == null) return [];

    final imported = <PadPage>[];
    int pageNum = 0;
    await for (final page in Printing.raster(bytes, dpi: 144)) {
      pageNum++;
      final pngBytes = await page.toPng();
      imported.add(
        PadPage(
          id: 'pdf_${DateTime.now().microsecondsSinceEpoch}_$pageNum',
          backgroundImageBytes: pngBytes,
        ),
      );
    }
    return imported;
  }

  /// Exports all [pages] (PDF background + ink strokes + note capsules) and opens share/print.
  Future<void> exportPagesToPdf(List<PadPage> pages) async {
    final doc = pw.Document();

    for (final padPage in pages) {
      final bgImage = padPage.backgroundImageBytes != null
          ? pw.MemoryImage(padPage.backgroundImageBytes!)
          : null;

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (pw.Context ctx) {
            final pageW = PdfPageFormat.a4.width;
            final pageH = PdfPageFormat.a4.height;

            return pw.Stack(
              children: [
                if (bgImage != null)
                  pw.Positioned.fill(
                    child: pw.Image(bgImage, fit: pw.BoxFit.contain),
                  ),
                // Draw ink strokes as vector paths on top of the PDF.
                pw.Positioned.fill(
                  child: pw.CustomPaint(
                    size: PdfPoint(pageW, pageH),
                    painter: (PdfGraphics canvas, PdfPoint size) {
                      for (final stroke in padPage.strokes) {
                        if (stroke.points.length < 2) continue;
                        canvas
                          ..setStrokeColor(PdfColor.fromInt(stroke.color.toARGB32()))
                          ..setLineWidth(stroke.strokeWidth * 0.7)
                          ..setLineCap(PdfLineCap.round)
                          ..setLineJoin(PdfLineJoin.round)
                          ..moveTo(
                            stroke.points.first.dx,
                            size.y - stroke.points.first.dy,
                          );
                        for (final p in stroke.points.skip(1)) {
                          canvas.lineTo(p.dx, size.y - p.dy);
                        }
                        canvas.strokePath();
                      }
                    },
                  ),
                ),
                // Draw note capsules as compact labels.
                for (final cap in padPage.capsules)
                  pw.Positioned(
                    left: cap.position.dx.clamp(8.0, pageW - 140),
                    top: cap.position.dy.clamp(8.0, pageH - 40),
                    child: pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: pw.BoxDecoration(
                        color: PdfColor.fromInt(cap.color.toARGB32()),
                        borderRadius: pw.BorderRadius.circular(12),
                        border: pw.Border.all(color: PdfColors.deepPurple),
                      ),
                      child: pw.Text(
                        cap.body.isEmpty
                            ? cap.title
                            : '${cap.title}: ${cap.body}',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );
    }

    final pdfBytes = await doc.save();
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: 'openpad-ai-edited.pdf',
    );
  }
}
