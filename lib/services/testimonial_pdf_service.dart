import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/testimonial_record.dart';

class TestimonialPdfService {
  static const String _logoPath = 'assets/images/school_logo.png';
  static const String _fontPath = 'assets/fonts/SolaimanLipi.ttf';

  static Future<Uint8List> buildPdfBytes(TestimonialRecord record) async {
    final doc = pw.Document();

    pw.Font? banglaFont;
    try {
      final fontData = await rootBundle.load(_fontPath);
      banglaFont = pw.Font.ttf(fontData);
    } catch (_) {
      banglaFont = null;
    }

    pw.MemoryImage? logoImage;
    try {
      final logoBytes = await rootBundle.load(_logoPath);
      logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());
    } catch (_) {
      logoImage = null;
    }

    final baseStyle = pw.TextStyle(
      font: banglaFont,
      fontSize: 11.5,
      color: PdfColors.black,
    );

    final boldStyle = pw.TextStyle(
      font: banglaFont,
      fontSize: 12,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.black,
    );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(14),
        build: (context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#F6D365'),
              border: pw.Border.all(
                color: PdfColor.fromHex('#9C6B14'),
                width: 2.2,
              ),
            ),
            child: pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#FFFDF5'),
                border: pw.Border.all(
                  color: PdfColor.fromHex('#B68422'),
                  width: 1.2,
                ),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(logoImage, baseStyle, boldStyle),
                  pw.SizedBox(height: 10),
                  _buildMetaRow(record, baseStyle, boldStyle),
                  pw.SizedBox(height: 8),
                  _buildBadge(boldStyle),
                  pw.SizedBox(height: 14),
                  _buildBodyParagraphs(record, baseStyle, boldStyle),
                  pw.Spacer(),
                  _buildFooter(record, baseStyle, boldStyle),
                ],
              ),
            ),
          );
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _buildHeader(
    pw.MemoryImage? logoImage,
    pw.TextStyle baseStyle,
    pw.TextStyle boldStyle,
  ) {
    final scaleRows = const [
      ['০-৩৯', 'সহায়তা প্রয়োজন'],
      ['৪০-৫৯', 'সন্তোষজনক'],
      ['৬০-৭৯', 'উত্তম'],
      ['৮০-১০০', 'অতি উত্তম'],
    ];

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          width: 74,
          height: 74,
          decoration: pw.BoxDecoration(
            shape: pw.BoxShape.circle,
            color: PdfColor.fromHex('#09223A'),
            border: pw.Border.all(
              color: PdfColor.fromHex('#B68422'),
              width: 2,
            ),
          ),
          alignment: pw.Alignment.center,
          child: logoImage != null
              ? pw.ClipOval(
                  child: pw.Image(logoImage, fit: pw.BoxFit.cover),
                )
              : pw.Text(
                  'JNGPS',
                  style: boldStyle.copyWith(
                    color: PdfColor.fromHex('#F6D365'),
                    fontSize: 12,
                  ),
                ),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: pw.Column(
            children: [
              pw.Text(
                'গণপ্রজাতন্ত্রী বাংলাদেশ সরকার',
                style: boldStyle.copyWith(fontSize: 15),
                textAlign: pw.TextAlign.center,
              ),
              pw.Text(
                'প্রাথমিক ও গণশিক্ষা মন্ত্রণালয়',
                style: boldStyle.copyWith(fontSize: 13.5),
                textAlign: pw.TextAlign.center,
              ),
              pw.Text(
                'প্রাথমিক শিক্ষা অধিদপ্তর',
                style: boldStyle.copyWith(
                  fontSize: 18,
                  color: PdfColor.fromHex('#8A5A00'),
                ),
                textAlign: pw.TextAlign.center,
              ),
            ],
          ),
        ),
        pw.SizedBox(width: 10),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey700, width: 0.7),
          columnWidths: {
            0: const pw.FixedColumnWidth(46),
            1: const pw.FixedColumnWidth(84),
          },
          children: [
            pw.TableRow(
              decoration: pw.BoxDecoration(color: PdfColor.fromHex('#EFE3B8')),
              children: [
                _cell('নম্বর', boldStyle.copyWith(fontSize: 9.5)),
                _cell('শিখনের অর্জিতমাত্রা', boldStyle.copyWith(fontSize: 9.5)),
              ],
            ),
            ...scaleRows.map(
              (r) => pw.TableRow(
                children: [
                  _cell(r[0], baseStyle.copyWith(fontSize: 9.2)),
                  _cell(r[1], baseStyle.copyWith(fontSize: 9.2)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _cell(String text, pw.TextStyle style) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: pw.Text(text, style: style, textAlign: pw.TextAlign.center),
    );
  }

  static pw.Widget _buildMetaRow(
    TestimonialRecord record,
    pw.TextStyle baseStyle,
    pw.TextStyle boldStyle,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('সিরিয়াল নং- ${record.serialNo}', style: boldStyle),
            pw.Text('তারিখ: ${record.issueDate}', style: boldStyle),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          children: [
            pw.Text('বিদ্যালয়ের নাম: ', style: boldStyle),
            pw.Expanded(
              child: pw.Container(
                padding: const pw.EdgeInsets.only(bottom: 1),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(width: 0.9)),
                ),
                child: pw.Text(record.schoolName, style: boldStyle),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          children: [
            pw.Text('উপজেলা: ${record.upazila}', style: baseStyle),
            pw.SizedBox(width: 48),
            pw.Text('জেলা: ${record.district}।', style: baseStyle),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildBadge(pw.TextStyle boldStyle) {
    return pw.Center(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 26, vertical: 5),
        decoration: pw.BoxDecoration(
          color: PdfColor.fromHex('#FFF3C4'),
          borderRadius: pw.BorderRadius.circular(14),
          border: pw.Border.all(
            color: PdfColor.fromHex('#8A5A00'),
            width: 1.5,
          ),
        ),
        child: pw.Text(
          'প্রত্যয়ন পত্র',
          style: boldStyle.copyWith(
            fontSize: 16,
            color: PdfColor.fromHex('#6E3E00'),
          ),
        ),
      ),
    );
  }

  static pw.Widget _buildBodyParagraphs(
    TestimonialRecord record,
    pw.TextStyle baseStyle,
    pw.TextStyle boldStyle,
  ) {
    final dobWords = record.dateOfBirthWords.trim().isEmpty
        ? '........................................'
        : record.dateOfBirthWords.trim();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _lineWithField('প্রত্যয়ন করা যাচ্ছে যে: ', record.studentName, boldStyle),
        pw.SizedBox(height: 9),
        pw.Row(
          children: [
            pw.Expanded(child: _lineWithField('পিতা: ', record.fatherName, baseStyle)),
            pw.SizedBox(width: 16),
            pw.Expanded(child: _lineWithField('মাতা: ', record.motherName, baseStyle)),
          ],
        ),
        pw.SizedBox(height: 9),
        pw.Row(
          children: [
            pw.Text(
              'জন্ম তারিখ: ${record.dateOfBirthDigits} খ্রি. (কথায়) ',
              style: baseStyle,
            ),
            pw.Expanded(
              child: pw.Container(
                decoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(width: 0.8)),
                ),
                child: pw.Text(dobWords, style: boldStyle),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 9),
        pw.Text(
          'রোল: ${record.roll}    সে এই বিদ্যালয়ে ${record.academicYear} ইং শিক্ষাবর্ষে ${record.className} শ্রেণিতে অধ্যয়ন করেছে। তার ${record.className} শ্রেণির',
          style: baseStyle,
        ),
        pw.SizedBox(height: 9),
        _lineWithField(
          'প্রান্তিক মূল্যায়ন ${record.academicYear} এ অবস্থানগত মান: ',
          record.attainmentLevel,
          boldStyle,
        ),
        pw.SizedBox(height: 10),
        pw.Text(record.closingLine, style: baseStyle),
      ],
    );
  }

  static pw.Widget _lineWithField(
    String label,
    String value,
    pw.TextStyle valueStyle,
  ) {
    return pw.Row(
      children: [
        pw.Text(label, style: valueStyle.copyWith(fontWeight: pw.FontWeight.normal)),
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 1),
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(width: 0.8)),
            ),
            child: pw.Text(value, style: valueStyle),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildFooter(
    TestimonialRecord record,
    pw.TextStyle baseStyle,
    pw.TextStyle boldStyle,
  ) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                record.showSealAndSignature ? 'স্বাক্ষর: [সই সংযুক্ত]' : 'স্বাক্ষর: ....................',
                style: baseStyle,
              ),
              pw.SizedBox(height: 4),
              pw.Text('শ্রেণি শিক্ষকের নাম: ${record.classTeacherName}', style: boldStyle),
              pw.Text('মোবাইল: ${record.classTeacherPhone}', style: baseStyle),
            ],
          ),
        ),
        pw.Container(
          width: 82,
          height: 82,
          decoration: pw.BoxDecoration(
            shape: pw.BoxShape.circle,
            border: pw.Border.all(
              color: record.showSealAndSignature
                  ? PdfColor.fromHex('#1B4F72')
                  : PdfColors.grey400,
              width: 1.5,
            ),
          ),
          alignment: pw.Alignment.center,
          child: pw.Text(
            record.showSealAndSignature ? 'স্কুল সিল\n(সংযুক্ত)' : 'সিলের স্থান',
            textAlign: pw.TextAlign.center,
            style: baseStyle.copyWith(
              fontSize: 9.5,
              color: record.showSealAndSignature
                  ? PdfColor.fromHex('#1B4F72')
                  : PdfColors.grey600,
            ),
          ),
        ),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                record.showSealAndSignature ? 'স্বাক্ষর ও সিল সংযুক্ত' : 'স্বাক্ষর: ....................',
                style: baseStyle,
              ),
              pw.SizedBox(height: 4),
              pw.Text('প্রধান শিক্ষকের নাম: ${record.headTeacherName}', style: boldStyle),
              pw.Text('মোবাইল: ${record.headTeacherPhone}', style: baseStyle),
            ],
          ),
        ),
      ],
    );
  }

  static Future<void> printOrShare(TestimonialRecord record) async {
    final bytes = await buildPdfBytes(record);
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: 'prottoyon_${record.studentName.replaceAll(' ', '_')}.pdf',
    );
  }
}
