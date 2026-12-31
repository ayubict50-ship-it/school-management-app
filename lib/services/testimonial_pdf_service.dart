import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/testimonial_record.dart';

class TestimonialPdfService {
  static const String _logoPath = 'assets/images/school_logo.png';
  static const String _govLogoPath = 'assets/images/gov.png';

  static Future<Uint8List> _loadAssetBytes(String path) async {
    try {
      final data = await rootBundle.load(path);
      return data.buffer.asUint8List();
    } catch (_) {
      return Uint8List(0);
    }
  }

  // Decorative certificate frame. This is intentionally kept inside this
  // service so no other application file or asset reference needs changing.
  static Future<Uint8List> _buildOrnateFrame() async {
    const double w = 1680;
    const double h = 1188;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);

    final paper = ui.Paint()..color = const ui.Color(0xFFFAF7EC);
    canvas.drawRect(const ui.Rect.fromLTWH(0, 0, w, h), paper);

    final gold = ui.Paint()
      ..color = const ui.Color(0xFFC6A04A)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 5;
    final darkGold = ui.Paint()
      ..color = const ui.Color(0xFF9A762D)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final navy = ui.Paint()
      ..color = const ui.Color(0xFF173653)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 13
      ..strokeJoin = ui.StrokeJoin.round;

    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        const ui.Rect.fromLTWH(24, 24, w - 48, h - 48),
        const ui.Radius.circular(34),
      ),
      navy,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        const ui.Rect.fromLTWH(43, 43, w - 86, h - 86),
        const ui.Radius.circular(27),
      ),
      gold,
    );
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        const ui.Rect.fromLTWH(57, 57, w - 114, h - 114),
        const ui.Radius.circular(22),
      ),
      darkGold,
    );

    void drawFlourish(double x, double y, double sx, double sy) {
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(sx, sy);
      final p = ui.Paint()
        ..color = const ui.Color(0xFFB99A50)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = ui.StrokeCap.round;
      final fill = ui.Paint()
        ..color = const ui.Color(0xFFD8C18A)
        ..style = ui.PaintingStyle.fill;
      final path = ui.Path()
        ..moveTo(0, 112)
        ..cubicTo(18, 65, 5, 28, 52, 4)
        ..cubicTo(82, -9, 110, 12, 96, 38)
        ..cubicTo(84, 59, 55, 49, 63, 29)
        ..moveTo(4, 91)
        ..cubicTo(48, 82, 70, 102, 84, 132)
        ..moveTo(29, 58)
        ..cubicTo(7, 45, 12, 20, 34, 17)
        ..moveTo(49, 80)
        ..cubicTo(83, 72, 111, 83, 126, 111);
      canvas.drawPath(path, p);
      final leaf1 = ui.Path()
        ..moveTo(23, 77)
        ..quadraticBezierTo(1, 45, 39, 48)
        ..quadraticBezierTo(47, 68, 23, 77)
        ..close();
      final leaf2 = ui.Path()
        ..moveTo(77, 92)
        ..quadraticBezierTo(82, 57, 111, 73)
        ..quadraticBezierTo(106, 96, 77, 92)
        ..close();
      canvas.drawPath(leaf1, fill);
      canvas.drawPath(leaf1, p);
      canvas.drawPath(leaf2, fill);
      canvas.drawPath(leaf2, p);
      canvas.drawCircle(const ui.Offset(8, 110), 5, fill);
      canvas.restore();
    }

    // Four matching corner ornaments.
    drawFlourish(62, 62, 1.0, 1.0);
    drawFlourish(w - 62, 62, -1.0, 1.0);
    drawFlourish(62, h - 62, 1.0, -1.0);
    drawFlourish(w - 62, h - 62, -1.0, -1.0);

    // Small gold dots and fine corner rails echo the supplied sample.
    final dot = ui.Paint()..color = const ui.Color(0xFFC6A04A);
    for (final point in <ui.Offset>[
      const ui.Offset(150, 88), const ui.Offset(w - 150, 88),
      const ui.Offset(150, h - 88), const ui.Offset(w - 150, h - 88),
    ]) {
      canvas.drawCircle(point, 5, dot);
    }
    final rail = ui.Paint()
      ..color = const ui.Color(0xFFD4BD83)
      ..strokeWidth = 2;
    canvas.drawLine(const ui.Offset(145, 72), const ui.Offset(w - 145, 72), rail);
    canvas.drawLine(const ui.Offset(145, h - 72), const ui.Offset(w - 145, h - 72), rail);

    final picture = recorder.endRecording();
    final image = await picture.toImage(w.toInt(), h.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    return data!.buffer.asUint8List();
  }

  static Future<pw.Widget> _paintBoxText(
    String text, {
    required double width,
    double fontSize = 11.5,
    bool isBold = false,
    ui.TextAlign align = ui.TextAlign.left,
    ui.Color textColor = const ui.Color(0xFF0F172A),
    ui.Color? bgColor,
    ui.Color? gradientEndColor,
    ui.Color? borderColor,
    double borderWidth = 1.0,
    double borderRadius = 0,
    double hPad = 8,
    double vPad = 4,
    double? fixedHeight,
    double lineHeight = 1.32,
    double scale = 4.2,
    bool drawBottomLine = false,
  }) async {
    final safeText = text.trim().isEmpty ? ' ' : text;
    final double innerWidth = (width - (hPad * 2)).clamp(12.0, 3800.0);

    final paragraphStyle = ui.ParagraphStyle(
      textAlign: align,
      fontSize: fontSize,
      fontWeight: isBold ? ui.FontWeight.bold : ui.FontWeight.normal,
      height: lineHeight,
    );

    final textStyle = ui.TextStyle(
      color: textColor,
      fontSize: fontSize,
      fontWeight: isBold ? ui.FontWeight.bold : ui.FontWeight.normal,
    );

    final builder = ui.ParagraphBuilder(paragraphStyle)
      ..pushStyle(textStyle)
      ..addText(safeText);

    final paragraph = builder.build();
    paragraph.layout(ui.ParagraphConstraints(width: innerWidth));

    final double minTextHeight = fontSize * lineHeight;
    final double textHeight =
        paragraph.height < minTextHeight ? minTextHeight : paragraph.height;
    final double totalHeight = fixedHeight ?? (textHeight + (vPad * 2));

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.scale(scale, scale);

    final rect = ui.Rect.fromLTWH(0, 0, width, totalHeight);

    if (bgColor != null) {
      final fillPaint = ui.Paint()..style = ui.PaintingStyle.fill;
      if (gradientEndColor != null) {
        fillPaint.shader = ui.Gradient.linear(
          const ui.Offset(0, 0),
          ui.Offset(width, totalHeight),
          [bgColor, gradientEndColor],
        );
      } else {
        fillPaint.color = bgColor;
      }

      if (borderRadius > 0) {
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(rect, ui.Radius.circular(borderRadius)),
          fillPaint,
        );
      } else {
        canvas.drawRect(rect, fillPaint);
      }
    }

    if (borderColor != null && borderWidth > 0) {
      final borderPaint = ui.Paint()
        ..color = borderColor
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = borderWidth;
      final inset = borderWidth / 2;
      if (borderRadius > 0) {
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            rect.deflate(inset),
            ui.Radius.circular((borderRadius - inset).clamp(0.0, 50.0)),
          ),
          borderPaint,
        );
      } else {
        canvas.drawRect(rect.deflate(inset), borderPaint);
      }
    }

    final double dy = fixedHeight != null
        ? ((fixedHeight - paragraph.height) / 2).clamp(0.0, fixedHeight)
        : vPad;

    canvas.drawParagraph(paragraph, ui.Offset(hPad, dy));

    if (drawBottomLine) {
      final linePaint = ui.Paint()
        ..color = const ui.Color(0xFF94A3B8)
        ..strokeWidth = 0.8;
      canvas.drawLine(
        ui.Offset(hPad, totalHeight - 2),
        ui.Offset(width - hPad, totalHeight - 2),
        linePaint,
      );
    }

    final picture = recorder.endRecording();
    final int imgW = (width * scale).ceil().clamp(1, 5600);
    final int imgH = (totalHeight * scale).ceil().clamp(1, 5600);

    final ui.Image image = await picture.toImage(imgW, imgH);
    final ByteData? byteData =
        await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();

    final Uint8List pngBytes = byteData!.buffer.asUint8List();
    return pw.Image(
      pw.MemoryImage(pngBytes),
      width: width,
      height: totalHeight,
      fit: pw.BoxFit.contain,
    );
  }

  static Future<Uint8List> buildPdfBytes(TestimonialRecord record) async {
    final doc = pw.Document();
    final logoBytes = await _loadAssetBytes(_logoPath);
    final govLogoBytes = await _loadAssetBytes(_govLogoPath);
    final frameBytes = await _buildOrnateFrame();

    const double innerW = 786.0;

    final govBanner = await _paintBoxText(
      'গণপ্রজাতন্ত্রী বাংলাদেশ সরকার - প্রাথমিক শিক্ষা অধিদপ্তর',
      width: 490,
      fontSize: 13.5,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFFFEF3C7),
      bgColor: const ui.Color(0xFF0B2545),
      gradientEndColor: const ui.Color(0xFF1E3A5F),
      borderColor: const ui.Color(0xFFD4AF37),
      borderWidth: 1.6,
      borderRadius: 14,
      vPad: 5,
    );

    final tableTitle = await _paintBoxText(
      'মূল্যায়ন ও নম্বর বিভাজন',
      width: 196,
      fontSize: 9.5,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 1.5,
      lineHeight: 1.1,
    );

    const scoreRows = [
      ('নম্বর', 'শিখনের অর্জিতমাত্রা'),
      ('০-৩৯', 'সহায়তা প্রয়োজন'),
      ('৪০-৫৯', 'সন্তোষজনক'),
      ('৬০-৭৯', 'উত্তম'),
      ('৮০-১০০', 'অতি উত্তম'),
    ];
    final tableWidgets = <pw.TableRow>[];
    for (int i = 0; i < scoreRows.length; i++) {
      final isHeader = i == 0;
      final isMatch =
          !isHeader && record.attainmentLevel.trim() == scoreRows[i].$2.trim();
      tableWidgets.add(
        pw.TableRow(
          children: [
            await _paintBoxText(
              scoreRows[i].$1,
              width: 64,
              fontSize: isHeader ? 9.2 : 8.8,
              isBold: true,
              align: ui.TextAlign.center,
              textColor: const ui.Color(0xFF0F172A),
              bgColor: isHeader
                  ? const ui.Color(0xFFE6D5A7)
                  : (isMatch
                      ? const ui.Color(0xFFEAB308)
                      : const ui.Color(0xFFFFFDF7)),
              vPad: 2.0,
              hPad: 2,
              lineHeight: 1.1,
            ),
            await _paintBoxText(
              scoreRows[i].$2,
              width: 132,
              fontSize: isHeader ? 9.2 : 8.8,
              isBold: isHeader || isMatch,
              align: ui.TextAlign.center,
              textColor: const ui.Color(0xFF0F172A),
              bgColor: isHeader
                  ? const ui.Color(0xFFE6D5A7)
                  : (isMatch
                      ? const ui.Color(0xFFEAB308)
                      : const ui.Color(0xFFFFFDF7)),
              vPad: 2.0,
              hPad: 2,
              lineHeight: 1.1,
            ),
          ],
        ),
      );
    }

    final schoolNameLine = await _paintBoxText(
      record.schoolName,
      width: 490,
      fontSize: 21.5,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 2,
      lineHeight: 1.15,
    );

    final schoolAddrLine = await _paintBoxText(
      'উপজেলা: ${record.upazila}  |  জেলা: ${record.district}।',
      width: 490,
      fontSize: 12.5,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF1E293B),
      vPad: 1.5,
    );

    final titlePill = await _paintBoxText(
      '✦  প্রত্যয়ন পত্র  ✦',
      width: 240,
      fontSize: 18.5,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFFFEF9C3),
      bgColor: const ui.Color(0xFF0B2545),
      gradientEndColor: const ui.Color(0xFF1E3A5F),
      borderColor: const ui.Color(0xFFD4AF37),
      borderWidth: 1.8,
      borderRadius: 18,
      vPad: 4,
    );

    final serialChip = await _paintBoxText(
      'স্মারক নং- ${record.serialNo}',
      width: 185,
      fontSize: 11.5,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      bgColor: const ui.Color(0xFFFFFDF7),
      borderColor: const ui.Color(0xFFB45309),
      borderRadius: 4,
      vPad: 3,
    );

    final dateChip = await _paintBoxText(
      'তারিখ: ${record.issueDate}',
      width: 205,
      fontSize: 11.5,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF0F172A),
      bgColor: const ui.Color(0xFFFFFDF7),
      borderColor: const ui.Color(0xFFB45309),
      borderRadius: 4,
      vPad: 3,
    );

    final nameLine = await _paintBoxText(
      'প্রত্যয়ন করা যাচ্ছে যে:  ${record.studentName}',
      width: innerW - 36,
      fontSize: 15,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 4,
      hPad: 4,
      drawBottomLine: true,
    );

    final parentsLine = await _paintBoxText(
      'পিতা: ${record.fatherName},  মাতা: ${record.motherName}',
      width: innerW - 36,
      fontSize: 14.5,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 4,
      hPad: 4,
      drawBottomLine: true,
    );

    final dobWordsPart = record.dateOfBirthWords.trim().isEmpty
        ? ''
        : ' (কথায়) ${record.dateOfBirthWords.trim()}';

    final dobLine = await _paintBoxText(
      'জন্ম তারিখ: ${record.dateOfBirthDigits} খ্রি.$dobWordsPart',
      width: innerW - 36,
      fontSize: 14.5,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 4,
      hPad: 4,
      drawBottomLine: true,
    );

    final classLine = await _paintBoxText(
      'রোল: ${record.roll}                 সে এই বিদ্যালয়ে ${record.academicYear} ইং শিক্ষাবর্ষে ${record.className} শ্রেণিতে অধ্যয়ন করেছে। তার ${record.className} শ্রেণির',
      width: innerW - 36,
      fontSize: 14,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 4,
      hPad: 4,
      drawBottomLine: true,
    );

    final evalLine = await _paintBoxText(
      'প্রান্তিক মূল্যায়ন ${record.academicYear} এ অবস্থানগত মান:  ${record.attainmentLevel}',
      width: innerW - 36,
      fontSize: 14.5,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 4,
      hPad: 4,
      drawBottomLine: true,
    );

    final wishLine = await _paintBoxText(
      'আমি তার উজ্জ্বল ভবিষ্যৎ ও সর্বাঙ্গীন মঙ্গল কামনা করছি।',
      width: innerW - 36,
      fontSize: 14.2,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 3,
      hPad: 4,
    );

    final leftSign = await _paintBoxText(
      'শ্রেণি শিক্ষক\n'
      '........................................\n'
      'স্বাক্ষর\n'
      'নাম: ${record.classTeacherName.isEmpty ? '..........................' : record.classTeacherName}\n'
      'পদবি: শ্রেণি শিক্ষক\n'
      'মোবাইল: ${record.classTeacherPhone.isEmpty ? '..........................' : record.classTeacherPhone}',
      width: 265,
      fontSize: 11.5,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 2,
      lineHeight: 1.32,
    );

    final sealCircle = await _paintBoxText(
      'অফিসিয়াল সিলমোহর\n\n\nপ্রতিষ্ঠিত: ১৯৮৯',
      width: 116,
      fontSize: 9.8,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF1E293B),
      bgColor: const ui.Color(0xFFFFFDF8),
      borderColor: const ui.Color(0xFF334155),
      borderWidth: 1.8,
      borderRadius: 58,
      fixedHeight: 98,
      vPad: 4,
    );

    final rightSign = await _paintBoxText(
      'প্রধান শিক্ষক\n'
      '........................................\n'
      'স্বাক্ষর\n'
      'নাম: ${record.headTeacherName.isEmpty ? '..........................' : record.headTeacherName}\n'
      'পদবি: প্রধান শিক্ষক\n'
      'মোবাইল: ${record.headTeacherPhone.isEmpty ? '..........................' : record.headTeacherPhone}',
      width: 275,
      fontSize: 11.5,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 2,
      lineHeight: 1.32,
    );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(10),
        build: (_) => pw.Container(
          decoration: pw.BoxDecoration(
            color: PdfColor.fromHex('#FDFBF5'),
            border: pw.Border.all(
              color: PdfColor.fromHex('#0B2545'),
              width: 4.5,
            ),
            borderRadius: pw.BorderRadius.circular(14),
          ),
          padding: const pw.EdgeInsets.all(4),
          child: pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(
                color: PdfColor.fromHex('#C59B27'),
                width: 2.0,
              ),
              borderRadius: pw.BorderRadius.circular(10),
            ),
            padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: pw.Stack(
              children: [
                pw.Positioned.fill(
                  child: pw.Image(
                    pw.MemoryImage(frameBytes),
                    fit: pw.BoxFit.fill,
                  ),
                ),
                if (logoBytes.isNotEmpty)
                  pw.Positioned.fill(
                    child: pw.Center(
                      child: pw.Opacity(
                        opacity: 0.08,
                        child: pw.ClipOval(
                          child: pw.Image(
                            pw.MemoryImage(logoBytes),
                            width: 220,
                            height: 220,
                            fit: pw.BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(top: 24),
                          child: pw.Container(
                            width: 88,
                            height: 88,
                            decoration: pw.BoxDecoration(
                              shape: pw.BoxShape.circle,
                              border: pw.Border.all(
                                color: PdfColor.fromHex('#C59B27'),
                                width: 2.4,
                              ),
                            ),
                            child: pw.ClipOval(
                              child: logoBytes.isNotEmpty
                                  ? pw.Image(
                                      pw.MemoryImage(logoBytes),
                                      fit: pw.BoxFit.cover,
                                    )
                                  : pw.Center(child: pw.Text('LOGO')),
                            ),
                          ),
                        ),
                        pw.Expanded(
                          child: pw.Column(
                            children: [
                              govBanner,
                              pw.SizedBox(height: 6),
                              schoolNameLine,
                              schoolAddrLine,
                              pw.SizedBox(height: 6),
                              titlePill,
                            ],
                          ),
                        ),
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.center,
                          children: [
                            pw.Container(
                              width: 84,
                              height: 84,
                              decoration: pw.BoxDecoration(
                                shape: pw.BoxShape.circle,
                                border: pw.Border.all(
                                  color: PdfColor.fromHex('#C59B27'),
                                  width: 2.0,
                                ),
                              ),
                              child: pw.ClipOval(
                                child: govLogoBytes.isNotEmpty
                                    ? pw.Image(
                                        pw.MemoryImage(govLogoBytes),
                                        fit: pw.BoxFit.contain,
                                      )
                                    : pw.Center(child: pw.Text('GOV')),
                              ),
                            ),
                            pw.SizedBox(height: 4),
                            tableTitle,
                            pw.SizedBox(height: 2),
                            pw.Table(
                              border: pw.TableBorder.all(
                                color: PdfColor.fromHex('#64748B'),
                                width: 0.8,
                              ),
                              children: tableWidgets,
                            ),
                          ],
                        ),
                      ],
                    ),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [serialChip, dateChip],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        nameLine,
                        parentsLine,
                        dobLine,
                        classLine,
                        evalLine,
                        wishLine,
                      ],
                    ),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [leftSign, sealCircle, rightSign],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return doc.save();
  }

  static Future<void> printOrShare(TestimonialRecord record) async {
    final bytes = await buildPdfBytes(record);
    final dir = await getTemporaryDirectory();
    final safeName = record.studentName
        .trim()
        .replaceAll(RegExp(r'[^\w\u0980-\u09ff]+'), '_');
    final file = File(
      '${dir.path}/Prottoyon_${safeName.isEmpty ? 'Student' : safeName}.pdf',
    );
    await file.writeAsBytes(bytes, flush: true);

    final result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done) {
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: 'Prottoyon_${safeName.isEmpty ? 'Student' : safeName}.pdf',
      );
    }
  }
}
