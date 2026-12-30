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
    double lineHeight = 1.35,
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
        ..strokeWidth = 0.85;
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

    const double innerW = 786.0;

    final govBanner = await _paintBoxText(
      'গণপ্রজাতন্ত্রী বাংলাদেশ সরকার - প্রাথমিক শিক্ষা অধিদপ্তর',
      width: 470,
      fontSize: 13.5,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFFFEF3C7),
      bgColor: const ui.Color(0xFF0B2545),
      gradientEndColor: const ui.Color(0xFF134074),
      borderColor: const ui.Color(0xFFD4AF37),
      borderWidth: 1.4,
      borderRadius: 6,
      vPad: 5,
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
              width: 72,
              fontSize: isHeader ? 10.0 : 9.5,
              isBold: true,
              align: ui.TextAlign.center,
              textColor: isHeader
                  ? const ui.Color(0xFFFEF3C7)
                  : const ui.Color(0xFF0F172A),
              bgColor: isHeader
                  ? const ui.Color(0xFF0B2545)
                  : (isMatch
                      ? const ui.Color(0xFFFEF08A)
                      : const ui.Color(0xFFFFFDF7)),
              vPad: 2.8,
              hPad: 3,
              lineHeight: 1.15,
            ),
            await _paintBoxText(
              scoreRows[i].$2,
              width: 128,
              fontSize: isHeader ? 10.0 : 9.5,
              isBold: isHeader || isMatch,
              align: ui.TextAlign.center,
              textColor: isHeader
                  ? const ui.Color(0xFFFEF3C7)
                  : const ui.Color(0xFF0F172A),
              bgColor: isHeader
                  ? const ui.Color(0xFF0B2545)
                  : (isMatch
                      ? const ui.Color(0xFFFEF08A)
                      : const ui.Color(0xFFFFFDF7)),
              vPad: 2.8,
              hPad: 3,
              lineHeight: 1.15,
            ),
          ],
        ),
      );
    }

    final schoolNameLine = await _paintBoxText(
      record.schoolName,
      width: 470,
      fontSize: 21,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF0B2545),
      vPad: 2,
      lineHeight: 1.18,
    );

    final schoolAddrLine = await _paintBoxText(
      'উপজেলা: ${record.upazila}  |  জেলা: ${record.district}',
      width: 470,
      fontSize: 12,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF7C2D12),
      vPad: 1.5,
    );

    final titlePill = await _paintBoxText(
      '✦  প্রত্যয়ন পত্র  ✦',
      width: 245,
      fontSize: 19,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFFFEF9C3),
      bgColor: const ui.Color(0xFF0F4C5C),
      gradientEndColor: const ui.Color(0xFF0B2545),
      borderColor: const ui.Color(0xFFD4AF37),
      borderWidth: 1.8,
      borderRadius: 20,
      vPad: 4,
    );

    final serialChip = await _paintBoxText(
      'সিরিয়াল নং- ${record.serialNo}',
      width: 230,
      fontSize: 11.5,
      isBold: true,
      textColor: const ui.Color(0xFF0B2545),
      bgColor: const ui.Color(0xFFF8FAFC),
      borderColor: const ui.Color(0xFFD4AF37),
      borderRadius: 5,
      vPad: 3.5,
    );

    final dateChip = await _paintBoxText(
      'তারিখ: ${record.issueDate}',
      width: 220,
      fontSize: 11.5,
      isBold: true,
      align: ui.TextAlign.right,
      textColor: const ui.Color(0xFF0B2545),
      bgColor: const ui.Color(0xFFF8FAFC),
      borderColor: const ui.Color(0xFFD4AF37),
      borderRadius: 5,
      vPad: 3.5,
    );

    final nameLine = await _paintBoxText(
      'প্রত্যয়ন করা যাচ্ছে যে:  ${record.studentName}',
      width: innerW - 24,
      fontSize: 15,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 5,
      hPad: 4,
      drawBottomLine: true,
    );

    final parentsLine = await _paintBoxText(
      'পিতা: ${record.fatherName}          মাতা: ${record.motherName}',
      width: innerW - 24,
      fontSize: 14.5,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 5,
      hPad: 4,
      drawBottomLine: true,
    );

    final dobWordsPart = record.dateOfBirthWords.trim().isEmpty
        ? ''
        : ' (কথায়) ${record.dateOfBirthWords.trim()}';

    final dobLine = await _paintBoxText(
      'জন্ম তারিখ: ${record.dateOfBirthDigits} খ্রি.$dobWordsPart',
      width: innerW - 24,
      fontSize: 14.5,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 5,
      hPad: 4,
      drawBottomLine: true,
    );

    final classLine = await _paintBoxText(
      'রোল: ${record.roll}   সে এই বিদ্যালয়ে ${record.academicYear} ইং শিক্ষাবর্ষে ${record.className} শ্রেণিতে অধ্যয়ন করেছে। তার ${record.className} শ্রেণির',
      width: innerW - 24,
      fontSize: 14.2,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 5,
      hPad: 4,
      drawBottomLine: true,
    );

    final evalLine = await _paintBoxText(
      'প্রান্তিক মূল্যায়ন ${record.academicYear} এ অবস্থানগত মান:  ${record.attainmentLevel}',
      width: innerW - 24,
      fontSize: 14.5,
      isBold: true,
      textColor: const ui.Color(0xFF064E3B),
      vPad: 5,
      hPad: 4,
      drawBottomLine: true,
    );

    final wishLine = await _paintBoxText(
      'আমি তার উজ্জ্বল ভবিষ্যৎ ও সর্বাঙ্গীন মঙ্গল কামনা করছি।',
      width: innerW - 24,
      fontSize: 14.2,
      isBold: true,
      textColor: const ui.Color(0xFF1E293B),
      vPad: 4,
      hPad: 4,
    );

    final leftSign = await _paintBoxText(
      'স্বাক্ষর: ${record.showSealAndSignature ? '____________' : '...............'}\n'
      'শ্রেণি শিক্ষকের নাম: ${record.classTeacherName.isEmpty ? '..........................' : record.classTeacherName}\n'
      'মোবাইল: ${record.classTeacherPhone.isEmpty ? '..........................' : record.classTeacherPhone}',
      width: 285,
      fontSize: 12.2,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      bgColor: const ui.Color(0xFFF8FAFC),
      borderColor: const ui.Color(0xFF0F4C5C),
      borderRadius: 6,
      fixedHeight: 84,
      vPad: 6,
      lineHeight: 1.4,
    );

    final sealCircle = await _paintBoxText(
      'Estd-1989\nসিলমোহর',
      width: 112,
      fontSize: 11,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF78350F),
      bgColor: const ui.Color(0xFFFFFBEB),
      borderColor: const ui.Color(0xFFD4AF37),
      borderWidth: 1.8,
      borderRadius: 56,
      fixedHeight: 74,
      vPad: 4,
    );

    final rightSign = await _paintBoxText(
      'স্বাক্ষর: ${record.showSealAndSignature ? '____________' : '...............'}\n'
      'প্রধান শিক্ষকের নাম: ${record.headTeacherName.isEmpty ? '..........................' : record.headTeacherName}\n'
      'মোবাইল: ${record.headTeacherPhone.isEmpty ? '..........................' : record.headTeacherPhone}',
      width: 295,
      fontSize: 12.2,
      isBold: true,
      textColor: const ui.Color(0xFF0B2545),
      bgColor: const ui.Color(0xFFFEFCE8),
      borderColor: const ui.Color(0xFFD4AF37),
      borderRadius: 6,
      fixedHeight: 84,
      vPad: 6,
      lineHeight: 1.4,
    );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(10),
        build: (_) => pw.Container(
          decoration: pw.BoxDecoration(
            color: PdfColor.fromHex('#FFFDF8'),
            border: pw.Border.all(
              color: PdfColor.fromHex('#0B2545'),
              width: 4.5,
            ),
            borderRadius: pw.BorderRadius.circular(10),
          ),
          padding: const pw.EdgeInsets.all(4),
          child: pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(
                color: PdfColor.fromHex('#D4AF37'),
                width: 2.2,
              ),
              borderRadius: pw.BorderRadius.circular(7),
            ),
            padding: const pw.EdgeInsets.all(12),
            child: pw.Stack(
              children: [
                if (logoBytes.isNotEmpty)
                  pw.Positioned.fill(
                    child: pw.Center(
                      child: pw.Opacity(
                        opacity: 0.06,
                        child: pw.ClipOval(
                          child: pw.Image(
                            pw.MemoryImage(logoBytes),
                            width: 260,
                            height: 260,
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
                        pw.Container(
                          width: 92,
                          height: 92,
                          decoration: pw.BoxDecoration(
                            shape: pw.BoxShape.circle,
                            border: pw.Border.all(
                              color: PdfColor.fromHex('#D4AF37'),
                              width: 2.5,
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
                        pw.Expanded(
                          child: pw.Column(
                            children: [
                              govBanner,
                              pw.SizedBox(height: 5),
                              schoolNameLine,
                              schoolAddrLine,
                              pw.SizedBox(height: 5),
                              titlePill,
                            ],
                          ),
                        ),
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.end,
                          children: [
                            pw.Container(
                              width: 82,
                              height: 82,
                              decoration: pw.BoxDecoration(
                                shape: pw.BoxShape.circle,
                                border: pw.Border.all(
                                  color: PdfColor.fromHex('#0F4C5C'),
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
                            pw.SizedBox(height: 6),
                            pw.Table(
                              border: pw.TableBorder.all(
                                color: PdfColor.fromHex('#0B2545'),
                                width: 0.9,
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
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: pw.BoxDecoration(
                        color: PdfColor.fromHex('#FFFFFF'),
                        border: pw.Border.all(
                          color: PdfColor.fromHex('#D4AF37'),
                          width: 1.2,
                        ),
                        borderRadius: pw.BorderRadius.circular(8),
                      ),
                      child: pw.Column(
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
