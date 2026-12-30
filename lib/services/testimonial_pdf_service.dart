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
    double fontSize = 11.0,
    bool isBold = false,
    ui.TextAlign align = ui.TextAlign.center,
    ui.Color textColor = const ui.Color(0xFF0F172A),
    ui.Color? bgColor,
    ui.Color? gradientEndColor,
    ui.Color? borderColor,
    double borderWidth = 1.0,
    double borderRadius = 0,
    double hPad = 10,
    double vPad = 6,
    double? fixedHeight,
    double lineHeight = 1.38,
    double scale = 4.0,
  }) async {
    final safeText = text.trim().isEmpty ? ' ' : text;
    final double innerWidth = (width - (hPad * 2)).clamp(12.0, 3600.0);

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
    final logoBytes = await _loadLogoBytes();

    const double innerW = 794.0;

    final govTopBar = await _paintBoxText(
      'গণপ্রজাতন্ত্রী বাংলাদেশ সরকার  •  প্রাথমিক শিক্ষা সনদ',
      width: innerW,
      fontSize: 10.5,
      isBold: true,
      textColor: const ui.Color(0xFFFEF3C7),
      bgColor: const ui.Color(0xFF0B2545),
      gradientEndColor: const ui.Color(0xFF134074),
      borderColor: const ui.Color(0xFFD4AF37),
      borderWidth: 1.2,
      borderRadius: 4,
      vPad: 4.5,
    );

    final schoolTitle = await _paintBoxText(
      record.schoolName,
      width: innerW - 220,
      fontSize: 23,
      isBold: true,
      textColor: const ui.Color(0xFF0B2545),
      vPad: 3,
      hPad: 6,
      lineHeight: 1.2,
    );

    final schoolMeta = await _paintBoxText(
      'উপজেলা: ${record.upazila}  |  জেলা: ${record.district}',
      width: innerW - 220,
      fontSize: 12,
      isBold: true,
      textColor: const ui.Color(0xFF7C2D12),
      vPad: 2,
      hPad: 6,
    );

    final certBadge = await _paintBoxText(
      '✦  প্রত্যয়ন পত্র  ✦',
      width: 310,
      fontSize: 20,
      isBold: true,
      textColor: const ui.Color(0xFFFEF9C3),
      bgColor: const ui.Color(0xFF0F4C5C),
      gradientEndColor: const ui.Color(0xFF0B2545),
      borderColor: const ui.Color(0xFFD4AF37),
      borderWidth: 2.0,
      borderRadius: 24,
      vPad: 5,
    );

    final serialBox = await _paintBoxText(
      'স্মারক / ক্রমিক নং: ${record.serialNo}',
      width: 245,
      fontSize: 10.5,
      isBold: true,
      align: ui.TextAlign.left,
      textColor: const ui.Color(0xFF0F172A),
      bgColor: const ui.Color(0xFFFEFCE8),
      borderColor: const ui.Color(0xFFB45309),
      borderRadius: 4,
      vPad: 4,
    );

    final yearBox = await _paintBoxText(
      'শিক্ষাবর্ষ: ${record.academicYear}  |  শ্রেণি: ${record.className}',
      width: 295,
      fontSize: 10.5,
      isBold: true,
      textColor: const ui.Color(0xFF0B2545),
      bgColor: const ui.Color(0xFFF0F9FF),
      borderColor: const ui.Color(0xFF0F4C5C),
      borderRadius: 4,
      vPad: 4,
    );

    final dateBox = await _paintBoxText(
      'তারিখ: ${record.issueDate}',
      width: 225,
      fontSize: 10.5,
      isBold: true,
      align: ui.TextAlign.right,
      textColor: const ui.Color(0xFF0F172A),
      bgColor: const ui.Color(0xFFFEFCE8),
      borderColor: const ui.Color(0xFFB45309),
      borderRadius: 4,
      vPad: 4,
    );

    final dobWordsText = record.dateOfBirthWords.trim().isEmpty
        ? ''
        : ' (${record.dateOfBirthWords.trim()})';

    final citationText =
        'এই মর্মে প্রত্যয়ন করা যাচ্ছে যে, "${record.studentName}" '
        '(রোল নং: ${record.roll}), পিতা: ${record.fatherName} এবং মাতা: '
        '${record.motherName}, জন্ম তারিখ: ${record.dateOfBirthDigits}$dobWordsText, '
        'অত্র বিদ্যালয়ের ${record.className} শ্রেণির একজন নিয়মিত শিক্ষার্থী ছিলেন। '
        '${record.academicYear} শিক্ষাবর্ষে অধ্যয়নকালে তাঁর চরিত্র, শৃঙ্খলা, '
        'নিয়মিত উপস্থিতি ও সামগ্রিক অবস্থানগত মান ছিল "${record.attainmentLevel}"।\n'
        'আমি তাঁর সর্বাঙ্গীণ সুস্বাস্থ্য, উজ্জ্বল ভবিষ্যৎ ও উত্তরোত্তর সাফল্য কামনা করি।';

    final citationPanel = await _paintBoxText(
      citationText,
      width: 580,
      fontSize: 15.0,
      isBold: false,
      align: ui.TextAlign.left,
      textColor: const ui.Color(0xFF1E293B),
      bgColor: const ui.Color(0xFFFFFEF9),
      borderColor: const ui.Color(0xFFD4AF37),
      borderWidth: 1.4,
      borderRadius: 8,
      hPad: 18,
      vPad: 16,
      lineHeight: 1.62,
      scale: 4.2,
    );

    final evalHeader = await _paintBoxText(
      'মূল্যায়ন',
      width: 180,
      fontSize: 10.5,
      isBold: true,
      textColor: const ui.Color(0xFFFEF9C3),
      bgColor: const ui.Color(0xFF0B2545),
      borderRadius: 4,
      vPad: 3.5,
    );

    const allLevels = [
      'অতি উত্তম',
      'উত্তম',
      'সন্তোষজনক',
      'সহায়তা প্রয়োজন',
    ];
    final evalItems = <pw.Widget>[];
    for (final lvl in allLevels) {
      final isSelected = record.attainmentLevel == lvl;
      evalItems.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 3.5),
          child: await _paintBoxText(
            isSelected ? '★ $lvl' : '◇ $lvl',
            width: 180,
            fontSize: 9.5,
            isBold: isSelected,
            align: ui.TextAlign.left,
            textColor: isSelected
                ? const ui.Color(0xFF064E3B)
                : const ui.Color(0xFF334155),
            bgColor: isSelected
                ? const ui.Color(0xFFDCFCE7)
                : const ui.Color(0xFFF8FAFC),
            borderColor: isSelected
                ? const ui.Color(0xFF047857)
                : const ui.Color(0xFFCBD5E1),
            borderWidth: isSelected ? 1.3 : 0.8,
            borderRadius: 4,
            hPad: 6,
            vPad: 2.5,
            lineHeight: 1.2,
          ),
        ),
      );
    }

    final evalNote = await _paintBoxText(
      'মান: ${record.attainmentLevel}',
      width: 180,
      fontSize: 9.2,
      isBold: true,
      textColor: const ui.Color(0xFF78350F),
      bgColor: const ui.Color(0xFFFEF3C7),
      borderRadius: 4,
      hPad: 6,
      vPad: 2.5,
      lineHeight: 1.2,
    );

    final leftSignLabel = record.showSealAndSignature
        ? 'শ্রেণি শিক্ষকের স্বাক্ষর, সিল ও সই\n${record.classTeacherName}'
            '${record.classTeacherPhone.isEmpty ? '' : '\nমোবাইল: ${record.classTeacherPhone}'}'
        : '\n....................................................\nশ্রেণি শিক্ষকের স্বাক্ষর, সিল ও সই';

    final rightSignLabel = record.showSealAndSignature
        ? 'প্রধান শিক্ষকের স্বাক্ষর, সিল ও সই\n${record.headTeacherName}'
            '${record.headTeacherPhone.isEmpty ? '' : '\nমোবাইল: ${record.headTeacherPhone}'}'
        : '\n....................................................\nপ্রধান শিক্ষকের স্বাক্ষর, সিল ও সই';

    final leftSign = await _paintBoxText(
      leftSignLabel,
      width: 315,
      fontSize: 11,
      isBold: true,
      textColor: const ui.Color(0xFF0F172A),
      bgColor: const ui.Color(0xFFF8FAFC),
      borderColor: const ui.Color(0xFF0F4C5C),
      borderRadius: 6,
      fixedHeight: 82,
      vPad: 6,
    );

    final sealBadge = await _paintBoxText(
      'অফিসিয়াল\nসিলমোহর',
      width: 96,
      fontSize: 10,
      isBold: true,
      textColor: const ui.Color(0xFF78350F),
      bgColor: const ui.Color(0xFFFFFBEB),
      borderColor: const ui.Color(0xFFD4AF37),
      borderWidth: 1.5,
      borderRadius: 48,
      fixedHeight: 64,
      vPad: 4,
    );

    final rightSign = await _paintBoxText(
      rightSignLabel,
      width: 315,
      fontSize: 11,
      isBold: true,
      textColor: const ui.Color(0xFF0B2545),
      bgColor: const ui.Color(0xFFFEFCE8),
      borderColor: const ui.Color(0xFFD4AF37),
      borderRadius: 6,
      fixedHeight: 82,
      vPad: 6,
    );

    final footerNote = await _paintBoxText(
      'ডিজিটাল সনদ জেনারেটর  •  ${record.schoolName}, ${record.upazila}, ${record.district}',
      width: innerW,
      fontSize: 9.5,
      isBold: true,
      textColor: const ui.Color(0xFF475569),
      vPad: 2,
    );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(12),
        build: (_) => pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColor.fromHex('#0B2545'), width: 4),
            borderRadius: pw.BorderRadius.circular(10),
          ),
          padding: const pw.EdgeInsets.all(5),
          child: pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(
                color: PdfColor.fromHex('#D4AF37'),
                width: 2.2,
              ),
              borderRadius: pw.BorderRadius.circular(7),
            ),
            padding: const pw.EdgeInsets.all(10),
            child: pw.Stack(
              children: [
                if (logoBytes.isNotEmpty)
                  pw.Positioned.fill(
                    child: pw.Center(
                      child: pw.Opacity(
                        opacity: 0.07,
                        child: pw.ClipOval(
                          child: pw.Image(
                            pw.MemoryImage(logoBytes),
                            width: 270,
                            height: 270,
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
                    pw.Column(
                      children: [
                        govTopBar,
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
                                  schoolTitle,
                                  schoolMeta,
                                  pw.SizedBox(height: 5),
                                  certBadge,
                                ],
                              ),
                            ),
                            pw.Container(
                              width: 96,
                              height: 96,
                              decoration: pw.BoxDecoration(
                                shape: pw.BoxShape.circle,
                                border: pw.Border.all(
                                  color: PdfColor.fromHex('#D4AF37'),
                                  width: 2.0,
                                ),
                              ),
                              child: pw.Center(
                                child: pw.Text(
                                  'JNGPS\nESTD',
                                  textAlign: pw.TextAlign.center,
                                  style: pw.TextStyle(
                                    fontSize: 12,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColor.fromHex('#0B2545'),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 9),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [serialBox, yearBox, dateBox],
                        ),
                        pw.SizedBox(height: 12),
                        pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Expanded(child: citationPanel),
                            pw.SizedBox(width: 12),
                            pw.Container(
                              width: 194,
                              padding: const pw.EdgeInsets.all(5),
                              decoration: pw.BoxDecoration(
                                color: PdfColor.fromHex('#FFFFFF'),
                                border: pw.Border.all(
                                  color: PdfColor.fromHex('#0B2545'),
                                  width: 1.2,
                                ),
                                borderRadius: pw.BorderRadius.circular(7),
                              ),
                              child: pw.Column(
                                children: [
                                  evalHeader,
                                  pw.SizedBox(height: 5),
                                  ...evalItems,
                                  evalNote,
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    pw.Column(
                      children: [
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: pw.CrossAxisAlignment.end,
                          children: [leftSign, sealBadge, rightSign],
                        ),
                        pw.SizedBox(height: 5),
                        footerNote,
                      ],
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
