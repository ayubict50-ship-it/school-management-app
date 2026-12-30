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
    ui.Color? borderColor,
    double borderWidth = 1.0,
    double borderRadius = 0,
    double hPad = 8,
    double vPad = 4,
    double? fixedHeight,
    double lineHeight = 1.35,
    double scale = 4.0,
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
      final fillPaint = ui.Paint()
        ..color = bgColor
        ..style = ui.PaintingStyle.fill;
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
        ..color = const ui.Color(0xFF1E293B)
        ..strokeWidth = 1.0;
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

    const double innerW = 790.0;

    final govHeader = await _paintBoxText(
      'গণপ্রজাতন্ত্রী বাংলাদেশ সরকার - প্রাথমিক শিক্ষা অধিদপ্তর',
      width: 390,
      fontSize: 15.0,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF1E293B),
      lineHeight: 1.3,
      vPad: 8,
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
      final isMatch = !isHeader &&
          record.attainmentLevel.trim() == scoreRows[i].$2.trim();
      tableWidgets.add(
        pw.TableRow(
          children: [
            await _paintBoxText(
              scoreRows[i].$1,
              width: 78,
              fontSize: isHeader ? 10.5 : 10.0,
              isBold: true,
              align: ui.TextAlign.center,
              textColor: const ui.Color(0xFF0F172A),
              bgColor: isMatch
                  ? const ui.Color(0xFFFEF08A)
                  : (isHeader
                      ? const ui.Color(0xFFE2E8F0)
                      : const ui.Color(0xFFFFFDF5)),
              vPad: 3,
              hPad: 4,
              lineHeight: 1.15,
            ),
            await _paintBoxText(
              scoreRows[i].$2,
              width: 138,
              fontSize: isHeader ? 10.5 : 10.0,
              isBold: isHeader || isMatch,
              align: ui.TextAlign.center,
              textColor: const ui.Color(0xFF0F172A),
              bgColor: isMatch
                  ? const ui.Color(0xFFFEF08A)
                  : (isHeader
                      ? const ui.Color(0xFFE2E8F0)
                      : const ui.Color(0xFFFFFDF5)),
              vPad: 3,
              hPad: 4,
              lineHeight: 1.15,
            ),
          ],
        ),
      );
    }

    final serialLine = await _paintBoxText(
      'সিরিয়াল নং- ${record.serialNo}',
      width: 260,
      fontSize: 13,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 2,
      hPad: 2,
    );

    final schoolLine = await _paintBoxText(
      'বিদ্যালয়ের নাম:  ${record.schoolName}',
      width: innerW,
      fontSize: 15,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 4,
      hPad: 2,
      drawBottomLine: true,
    );

    final upazilaDistrictLine = await _paintBoxText(
      'উপজেলা: ${record.upazila}          জেলা: ${record.district}।',
      width: 520,
      fontSize: 13.5,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 3,
      hPad: 2,
    );

    final titleBox = await _paintBoxText(
      'প্রত্যয়ন পত্র',
      width: 230,
      fontSize: 22,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF0F172A),
      bgColor: const ui.Color(0xFFFFFDF5),
      borderColor: const ui.Color(0xFF0F172A),
      borderWidth: 2.0,
      borderRadius: 12,
      vPad: 4,
    );

    final dateLine = await _paintBoxText(
      'তারিখ: ${record.issueDate}',
      width: 250,
      fontSize: 14,
      isBold: true,
      align: ui.TextAlign.right,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 3,
      hPad: 2,
      drawBottomLine: true,
    );

    final nameLine = await _paintBoxText(
      'প্রত্যয়ন করা যাচ্ছে যে:  ${record.studentName}',
      width: innerW,
      fontSize: 15,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 5,
      hPad: 2,
      drawBottomLine: true,
    );

    final parentsLine = await _paintBoxText(
      'পিতা: ${record.fatherName}          মাতা: ${record.motherName}',
      width: innerW,
      fontSize: 14.5,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 5,
      hPad: 2,
      drawBottomLine: true,
    );

    final dobWordsPart = record.dateOfBirthWords.trim().isEmpty
        ? ''
        : ' (কথায়) ${record.dateOfBirthWords.trim()}';

    final dobLine = await _paintBoxText(
      'জন্ম তারিখ: ${record.dateOfBirthDigits} খ্রি.$dobWordsPart',
      width: innerW,
      fontSize: 14.5,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 5,
      hPad: 2,
      drawBottomLine: true,
    );

    final classLine = await _paintBoxText(
      'রোল: ${record.roll}   সে এই বিদ্যালয়ে ${record.academicYear} ইং শিক্ষাবর্ষে ${record.className} শ্রেণিতে অধ্যয়ন করেছে। তার ${record.className} শ্রেণির',
      width: innerW,
      fontSize: 14.5,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 5,
      hPad: 2,
      drawBottomLine: true,
    );

    final evalLine = await _paintBoxText(
      'প্রান্তিক মূল্যায়ন ${record.academicYear} এ অবস্থানগত মান:  ${record.attainmentLevel}',
      width: innerW,
      fontSize: 14.5,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 5,
      hPad: 2,
      drawBottomLine: true,
    );

    final wishLine = await _paintBoxText(
      'আমি তার উজ্জ্বল ভবিষ্যৎ ও সর্বাঙ্গীন মঙ্গল কামনা করছি।',
      width: innerW,
      fontSize: 14.5,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 4,
      hPad: 2,
    );

    final leftSign = await _paintBoxText(
      'স্বাক্ষর: ${record.showSealAndSignature ? '____________' : '...............'}\n'
      'শ্রেণি শিক্ষকের নাম: ${record.classTeacherName.isEmpty ? '..........................' : record.classTeacherName}\n'
      'মোবাইল: ${record.classTeacherPhone.isEmpty ? '..........................' : record.classTeacherPhone}',
      width: 280,
      fontSize: 13,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 4,
      hPad: 2,
      lineHeight: 1.45,
    );

    final rightSign = await _paintBoxText(
      'স্বাক্ষর: ${record.showSealAndSignature ? '____________' : '...............'}\n'
      'প্রধান শিক্ষকের নাম: ${record.headTeacherName.isEmpty ? '..........................' : record.headTeacherName}\n'
      'মোবাইল: ${record.headTeacherPhone.isEmpty ? '..........................' : record.headTeacherPhone}',
      width: 290,
      fontSize: 13,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      vPad: 4,
      hPad: 2,
      lineHeight: 1.45,
    );

    final sealCircle = await _paintBoxText(
      'Estd-1989\nসিল',
      width: 112,
      fontSize: 11.5,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF0F172A),
      bgColor: const ui.Color(0xFFFFFDF5),
      borderColor: const ui.Color(0xFF0F172A),
      borderWidth: 2.0,
      borderRadius: 56,
      fixedHeight: 82,
      vPad: 4,
    );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(10),
        build: (_) => pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(
              color: PdfColor.fromHex('#D4AF37'),
              width: 8,
            ),
          ),
          padding: const pw.EdgeInsets.all(12),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Container(
                    width: 82,
                    height: 82,
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      border: pw.Border.all(
                        color: PdfColor.fromHex('#0F172A'),
                        width: 1.5,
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
                  pw.SizedBox(width: 8),
                  pw.Container(
                    width: 74,
                    height: 74,
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      border: pw.Border.all(
                        color: PdfColor.fromHex('#0F172A'),
                        width: 1.2,
                      ),
                    ),
                    child: pw.ClipOval(
                      child: govLogoBytes.isNotEmpty
                          ? pw.Image(
                              pw.MemoryImage(govLogoBytes),
                              fit: pw.BoxFit.cover,
                            )
                          : pw.Center(
                              child: pw.Text(
                                'GOV',
                                style: pw.TextStyle(
                                  fontSize: 12,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                            ),
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(child: govHeader),
                  pw.SizedBox(width: 10),
                  pw.Table(
                    border: pw.TableBorder.all(
                      color: PdfColors.grey800,
                      width: 1.0,
                    ),
                    children: tableWidgets,
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  serialLine,
                  schoolLine,
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          upazilaDistrictLine,
                          pw.SizedBox(height: 6),
                          titleBox,
                        ],
                      ),
                      dateLine,
                    ],
                  ),
                ],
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
