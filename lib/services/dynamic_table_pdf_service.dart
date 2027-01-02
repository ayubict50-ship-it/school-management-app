import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class DynamicTablePdfService {
  static String _sanitizeFileName(String raw) {
    final cleaned = raw
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_')
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? 'dynamic_table' : cleaned;
  }

  static Future<pw.Widget> _paintCell(
    String text, {
    required double width,
    required double fontSize,
    required bool isBold,
    required ui.TextAlign align,
    required ui.Color textColor,
    required ui.Color bgColor,
    double hPad = 5,
    double vPad = 4,
  }) async {
    final safeText = text.trim().isEmpty ? ' ' : text;
    const double scale = 3.0;
    final double innerWidth = (width - hPad * 2).clamp(12.0, 2400.0);

    final paragraphStyle = ui.ParagraphStyle(
      textAlign: align,
      fontSize: fontSize,
      fontWeight: isBold ? ui.FontWeight.bold : ui.FontWeight.normal,
    );
    final textStyle = ui.TextStyle(
      color: textColor,
      fontSize: fontSize,
      fontWeight: isBold ? ui.FontWeight.bold : ui.FontWeight.normal,
    );

    final builder = ui.ParagraphBuilder(paragraphStyle)
      ..pushStyle(textStyle)
      ..addText(safeText);

    final paragraph = builder.build()
      ..layout(ui.ParagraphConstraints(width: innerWidth));

    final double textHeight =
        paragraph.height < (fontSize + 4) ? (fontSize + 4) : paragraph.height;
    final double totalHeight = textHeight + vPad * 2;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.scale(scale, scale);

    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, width, totalHeight),
      ui.Paint()..color = bgColor,
    );
    canvas.drawParagraph(paragraph, ui.Offset(hPad, vPad));

    final picture = recorder.endRecording();
    final img = await picture.toImage(
      (width * scale).ceil().clamp(1, 4500),
      (totalHeight * scale).ceil().clamp(1, 4500),
    );
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    picture.dispose();

    return pw.Image(
      pw.MemoryImage(byteData!.buffer.asUint8List()),
      width: width,
      height: totalHeight,
      fit: pw.BoxFit.contain,
    );
  }

  static Future<void> downloadOrSharePdf({
    required String fileBaseName,
    required String title,
    required String subtitle,
    required List<String> headers,
    required List<List<String>> rows,
    bool landscape = true,
    bool showSerial = true,
  }) async {
    final doc = pw.Document();

    final effectiveHeaders = <String>[
      if (showSerial) '#',
      ...headers,
    ];

    final pageFormat =
        landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4;
    final double usableWidth = pageFormat.availableWidth;
    final int colCount = effectiveHeaders.length.clamp(1, 20);
    final double colWidth = usableWidth / colCount;

    final headerWidgets = <pw.Widget>[];
    for (int c = 0; c < colCount; c++) {
      headerWidgets.add(
        await _paintCell(
          effectiveHeaders[c],
          width: colWidth,
          fontSize: 9.5,
          isBold: true,
          align: ui.TextAlign.center,
          textColor: const ui.Color(0xFFFFFFFF),
          bgColor: const ui.Color(0xFF0B2545),
        ),
      );
    }

    final tableRows = <pw.TableRow>[
      pw.TableRow(children: headerWidgets),
    ];

    for (int r = 0; r < rows.length; r++) {
      final rowBg = r % 2 == 1
          ? const ui.Color(0xFFF8FAFC)
          : const ui.Color(0xFFFFFFFF);
      final cells = <pw.Widget>[];

      for (int c = 0; c < colCount; c++) {
        String value = '';
        if (showSerial && c == 0) {
          value = '${r + 1}';
        } else {
          final dataColIdx = showSerial ? c - 1 : c;
          if (dataColIdx < rows[r].length) {
            value = rows[r][dataColIdx];
          }
        }

        cells.add(
          await _paintCell(
            value,
            width: colWidth,
            fontSize: 9.0,
            isBold: showSerial && c == 0,
            align: (showSerial && c == 0)
                ? ui.TextAlign.center
                : ui.TextAlign.left,
            textColor: const ui.Color(0xFF0F172A),
            bgColor: rowBg,
          ),
        );
      }

      tableRows.add(pw.TableRow(children: cells));
    }

    final titleWidget = await _paintCell(
      title,
      width: usableWidth,
      fontSize: 15,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF0B2545),
      bgColor: const ui.Color(0xFFE2E8F0),
      vPad: 6,
    );

    final subtitleWidget = await _paintCell(
      subtitle,
      width: usableWidth,
      fontSize: 10,
      isBold: false,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF334155),
      bgColor: const ui.Color(0xFFFFFFFF),
      vPad: 3,
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(16),
        build: (context) => [
          titleWidget,
          pw.SizedBox(height: 4),
          subtitleWidget,
          pw.SizedBox(height: 10),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.6),
            columnWidths: {
              for (int i = 0; i < colCount; i++) i: pw.FixedColumnWidth(colWidth),
            },
            children: tableRows,
          ),
        ],
      ),
    );

    final bytes = await doc.save();

    Directory dir;
    if (Platform.isAndroid) {
      dir = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
    } else {
      dir = await getApplicationDocumentsDirectory();
    }

    final safeName = _sanitizeFileName(fileBaseName);
    final file = File('${dir.path}/${safeName}_table.pdf');
    await file.writeAsBytes(bytes, flush: true);

    await OpenFilex.open(file.path);
  }
}
