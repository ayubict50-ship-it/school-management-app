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

  static Future<Uint8List> _loadLogoBytes() async {
    try {
      final data = await rootBundle.load(_logoPath);
      return data.buffer.asUint8List();
    } catch (_) {
      return Uint8List(0);
    }
  }

  static Future<pw.Widget> _paintBoxText(
    String text, {
    required double width,
    double fontSize = 10.5,
    bool isBold = false,
    ui.TextAlign align = ui.TextAlign.center,
    ui.Color textColor = const ui.Color(0xFF0F172A),
    ui.Color? bgColor,
    ui.Color? gradientEndColor,
    ui.Color? borderColor,
    double borderWidth = 1.0,
    double borderRadius = 0,
    double hPad = 8,
    double vPad = 5,
    double? fixedHeight,
    double scale = 3.5,
  }) async {
    final safeText = text.trim().isEmpty ? ' ' : text;
    final double innerWidth = (width - (hPad * 2)).clamp(10.0, 3200.0);

    final paragraphStyle = ui.ParagraphStyle(
      textAlign: align,
      fontSize: fontSize,
      fontWeight: isBold ? ui.FontWeight.bold : ui.FontWeight.normal,
      height: 1.35,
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

    final double minTextHeight = fontSize * 1.4;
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

    final picture = recorder.endRecording();
    final int imgW = (width * scale).ceil().clamp(1, 5000);
    final int imgH = (totalHeight * scale).ceil().clamp(1, 5000);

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
    final logoBytes = await _loadLogoBytes();

    const double pageW = 814.0; // A4 landscape inner width

    final topRibbon = await _paintBoxText(
      'গণপ্রজাতন্ত্রী বাংলাদেশ সরকার অনুমোদিত প্রাথমিক শিক্ষা সনদ',
      width: pageW,
      fontSize: 10.5,
      isBold: true,
      textColor: const ui.Color(0xFFFEF3C7),
      bgColor: const ui.Color(0xFF064E3B),
      gradientEndColor: const ui.Color(0xFF0F766E),
      borderRadius: 6,
      vPad: 5,
    );

    final schoolBanner = await _paintBoxText(
      record.schoolName,
      width: pageW - 120,
      fontSize: 22,
      isBold: true,
      textColor: const ui.Color(0xFF042F2E),
      bgColor: const ui.Color(0xFFF0FDFA),
      borderColor: const ui.Color(0xFF0F766E),
      borderWidth: 1.4,
      borderRadius: 8,
      vPad: 8,
    );

    final subHeader = await _paintBoxText(
      'উপজেলা: ${record.upazila}  |  জেলা: ${record.district}  |  প্রত্যয়ন পত্র',
      width: pageW - 120,
      fontSize: 12.5,
      isBold: true,
      textColor: const ui.Color(0xFF78350F),
      bgColor: const ui.Color(0xFFFEF3C7),
      borderColor: const ui.Color(0xFFD97706),
      borderWidth: 1.1,
      borderRadius: 6,
      vPad: 5,
    );

    final metaLeft = await _paintBoxText(
      'স্মারক / সিরিয়াল নং: ${record.serialNo}',
      width: 320,
      fontSize: 11,
      isBold: true,
      align: ui.TextAlign.left,
      textColor: const ui.Color(0xFF0F172A),
      bgColor: const ui.Color(0xFFF8FAFC),
      borderColor: const ui.Color(0xFFCBD5E1),
      borderRadius: 5,
      vPad: 5,
    );

    final metaRight = await _paintBoxText(
      'তারিখ: ${record.issueDate}',
      width: 240,
      fontSize: 11,
      isBold: true,
      align: ui.TextAlign.right,
      textColor: const ui.Color(0xFF0F172A),
      bgColor: const ui.Color(0xFFF8FAFC),
      borderColor: const ui.Color(0xFFCBD5E1),
      borderRadius: 5,
      vPad: 5,
    );

    final dobWordsPart = record.dateOfBirthWords.trim().isEmpty
        ? ''
        : ' (কথায়: ${record.dateOfBirthWords.trim()})';

    final bodyText =
        'এই মর্মে প্রত্যয়ন করা যাচ্ছে যে, ${record.studentName}, '
        'পিতা: ${record.fatherName}, মাতা: ${record.motherName}, '
        'জন্ম তারিখ: ${record.dateOfBirthDigits}$dobWordsPart, '
        'অত্র বিদ্যালয়ের ${record.className} শ্রেণির একজন নিয়মিত শিক্ষার্থী ছিল। '
        'তার রোল নম্বর ছিল ${record.roll} এবং শিক্ষাবর্ষ ${record.academicYear}। '
        'অধ্যয়নকালে তার আচরণ, শৃঙ্খলা ও সামগ্রিক অবস্থানগত মান ছিল "${record.attainmentLevel}"। '
        'আমি তার উজ্জ্বল ভবিষ্যৎ ও সার্বিক সাফল্য কামনা করি।';

    final bodyBox = await _paintBoxText(
      bodyText,
      width: pageW - 220,
      fontSize: 14.5,
      isBold: false,
      align: ui.TextAlign.left,
      textColor: const ui.Color(0xFF0F172A),
      bgColor: const ui.Color(0xFFFFFDF7),
      borderColor: const ui.Color(0xFFD97706),
      borderWidth: 1.0,
      borderRadius: 8,
      hPad: 16,
      vPad: 14,
      scale: 4.0,
    );

    final criteriaTitle = await _paintBoxText(
      'মূল্যায়ন মাত্রা',
      width: 196,
      fontSize: 11.5,
      isBold: true,
      textColor: const ui.Color(0xFFFFFFFF),
      bgColor: const ui.Color(0xFF0F4C5C),
      borderRadius: 6,
      vPad: 5,
    );

    final levels = [
      'সহায়তা প্রয়োজন',
      'সন্তোষজনক',
      'উত্তম',
      'অতি উত্তম',
    ];
    final criteriaRows = <pw.Widget>[];
    for (final lvl in levels) {
      final selected = record.attainmentLevel == lvl;
      criteriaRows.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 6),
          child: await _paintBoxText(
            selected ? '✓  $lvl' : '○  $lvl',
            width: 196,
            fontSize: 11,
            isBold: selected,
            align: ui.TextAlign.left,
            textColor: selected
                ? const ui.Color(0xFF064E3B)
                : const ui.Color(0xFF334155),
            bgColor: selected
                ? const ui.Color(0xFFD1FAE5)
                : const ui.Color(0xFFF8FAFC),
            borderColor: selected
                ? const ui.Color(0xFF059669)
                : const ui.Color(0xFFCBD5E1),
            borderWidth: selected ? 1.5 : 0.8,
            borderRadius: 5,
            vPad: 5,
          ),
        ),
      );
    }

    final teacherSigText = record.showSealAndSignature
        ? 'শ্রেণি শিক্ষকের স্বাক্ষর ও সিল\n${record.classTeacherName}'
            '${record.classTeacherPhone.isEmpty ? '' : '\nমোবাইল: ${record.classTeacherPhone}'}'
        : '........................................\nশ্রেণি শিক্ষকের স্বাক্ষর ও সিল';

    final headSigText = record.showSealAndSignature
        ? 'প্রধান শিক্ষকের স্বাক্ষর ও সিল\n${record.headTeacherName}'
            '${record.headTeacherPhone.isEmpty ? '' : '\nমোবাইল: ${record.headTeacherPhone}'}'
        : '........................................\nপ্রধান শিক্ষকের স্বাক্ষর ও সিল';

    final teacherSigBox = await _paintBoxText(
      teacherSigText,
      width: 260,
      fontSize: 11,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      bgColor: const ui.Color(0xFFF8FAFC),
      borderColor: const ui.Color(0xFF0F766E),
      borderRadius: 6,
      vPad: 7,
    );

    final headSigBox = await _paintBoxText(
      headSigText,
      width: 260,
      fontSize: 11,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      bgColor: const ui.Color(0xFFFFFBEB),
      borderColor: const ui.Color(0xFFD97706),
      borderRadius: 6,
      vPad: 7,
    );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(14),
        build: (_) => pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.amber700, width: 3),
            borderRadius: pw.BorderRadius.circular(10),
          ),
          padding: const pw.EdgeInsets.all(10),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                children: [
                  topRibbon,
                  pw.SizedBox(height: 8),
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Container(
                        width: 96,
                        height: 96,
                        decoration: pw.BoxDecoration(
                          shape: pw.BoxShape.circle,
                          border: pw.Border.all(
                            color: PdfColors.amber700,
                            width: 2,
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
                      pw.SizedBox(width: 14),
                      pw.Expanded(
                        child: pw.Column(
                          children: [
                            schoolBanner,
                            pw.SizedBox(height: 6),
                            subHeader,
                          ],
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 10),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [metaLeft, metaRight],
                  ),
                  pw.SizedBox(height: 14),
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Expanded(child: bodyBox),
                      pw.SizedBox(width: 14),
                      pw.Container(
                        width: 206,
                        padding: const pw.EdgeInsets.all(5),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(
                            color: PdfColors.teal700,
                            width: 1.2,
                          ),
                          borderRadius: pw.BorderRadius.circular(8),
                        ),
                        child: pw.Column(
                          children: [
                            criteriaTitle,
                            pw.SizedBox(height: 8),
                            ...criteriaRows,
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [teacherSigBox, headSigBox],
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
