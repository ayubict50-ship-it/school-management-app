import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

const List<String> kAdmissionReligionSubjects = [
  'ইসলাম ও নৈতিক শিক্ষা',
  'হিন্দু ধর্ম ও নৈতিক শিক্ষা',
  'বৌদ্ধ ধর্ম ও নৈতিক শিক্ষা',
  'খ্রিস্ট ধর্ম ও নৈতিক শিক্ষা',
];

const List<String> kAdmissionClasses = [
  'প্রাক-প্রাথমিক',
  'প্রথম শ্রেণি',
  'দ্বিতীয় শ্রেণি',
  'তৃতীয় শ্রেণি',
  'চতুর্থ শ্রেণি',
  'পঞ্চম শ্রেণি',
];

class AdmissionFormScreen extends StatefulWidget {
  final String schoolDocId;
  final String schoolName;
  final String examName;
  final String initialClass;

  const AdmissionFormScreen({
    super.key,
    required this.schoolDocId,
    required this.schoolName,
    required this.examName,
    required this.initialClass,
  });

  @override
  State<AdmissionFormScreen> createState() => _AdmissionFormScreenState();
}

class _AdmissionFormScreenState extends State<AdmissionFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late String _selectedClass;
  String _selectedGender = 'ছেলে';
  String _selectedReligion = kAdmissionReligionSubjects.first;

  final _rollCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _nameEnglishCtrl = TextEditingController();
  final _birthRegCtrl = TextEditingController();
  final _dobCtrl = TextEditingController();
  final _fatherCtrl = TextEditingController();
  final _fatherNidCtrl = TextEditingController();
  final _motherCtrl = TextEditingController();
  final _motherNidCtrl = TextEditingController();
  final _motherBkashNagadCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _prevSchoolCtrl = TextEditingController();

  bool _isSaving = false;
  bool _isGeneratingSlip = false;

  bool get _isJunior =>
      _selectedClass == 'প্রাক-প্রাথমিক' ||
      _selectedClass == 'প্রথম শ্রেণি' ||
      _selectedClass == 'দ্বিতীয় শ্রেণি';

  @override
  void initState() {
    super.initState();
    _selectedClass = kAdmissionClasses.contains(widget.initialClass)
        ? widget.initialClass
        : kAdmissionClasses.first;
  }

  @override
  void dispose() {
    _rollCtrl.dispose();
    _nameCtrl.dispose();
    _nameEnglishCtrl.dispose();
    _birthRegCtrl.dispose();
    _dobCtrl.dispose();
    _fatherCtrl.dispose();
    _fatherNidCtrl.dispose();
    _motherCtrl.dispose();
    _motherNidCtrl.dispose();
    _motherBkashNagadCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _prevSchoolCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = DateTime(now.year - 6, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2005),
      lastDate: now,
    );
    if (picked != null) {
      final d = picked.day.toString().padLeft(2, '0');
      final m = picked.month.toString().padLeft(2, '0');
      _dobCtrl.text = '$d/$m/${picked.year}';
    }
  }

  Future<void> _saveAdmission({bool openPdfAfterSave = false}) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final studentsCol = FirebaseFirestore.instance
          .collection('schools')
          .doc(widget.schoolDocId)
          .collection('classes')
          .doc(_selectedClass)
          .collection('students');

      final dataMap = {
        'roll': _rollCtrl.text.trim(),
        'name': _nameCtrl.text.trim(),
        'nameEnglish': _nameEnglishCtrl.text.trim().toUpperCase(),
        'birthRegNo': _birthRegCtrl.text.trim(),
        'dateOfBirth': _dobCtrl.text.trim(),
        'fatherName': _fatherCtrl.text.trim(),
        'fatherNid': _fatherNidCtrl.text.trim(),
        'motherName': _motherCtrl.text.trim(),
        'motherNid': _motherNidCtrl.text.trim(),
        'motherBkashNagad': _motherBkashNagadCtrl.text.trim(),
        'gender': _selectedGender,
        'phone': _phoneCtrl.text.trim(),
        'religionSubject': _selectedReligion,
        'previousSchool': _prevSchoolCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'bangla': 0,
        'english': 0,
        'math': 0,
        'science': 0,
        'bgs': 0,
        'religionMarks': 0,
        'arts': 0,
        'combinedPrimaryMarks': 0,
        'totalMarks': 0,
        'failCount': 0,
        'admittedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await studentsCol.add(dataMap);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_nameCtrl.text.trim()}-এর ভর্তি সফলভাবে সংরক্ষিত হয়েছে ($_selectedClass)',
          ),
        ),
      );

      if (openPdfAfterSave) {
        await _downloadAdmissionSlipPdf();
      }

      _clearForm();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ভর্তি সংরক্ষণে সমস্যা হয়েছে: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _clearForm() {
    _rollCtrl.clear();
    _nameCtrl.clear();
    _nameEnglishCtrl.clear();
    _birthRegCtrl.clear();
    _dobCtrl.clear();
    _fatherCtrl.clear();
    _fatherNidCtrl.clear();
    _motherCtrl.clear();
    _motherNidCtrl.clear();
    _motherBkashNagadCtrl.clear();
    _phoneCtrl.clear();
    _addressCtrl.clear();
    _prevSchoolCtrl.clear();
    setState(() {
      _selectedGender = 'ছেলে';
      _selectedReligion = kAdmissionReligionSubjects.first;
    });
  }

  Future<pw.Widget> _paintFieldBox(
    String text, {
    required double width,
    double fontSize = 10.5,
    bool isBold = false,
    ui.TextAlign align = ui.TextAlign.left,
    ui.Color textColor = const ui.Color(0xFF0F172A),
    ui.Color? bgColor,
    ui.Color? borderColor,
    double borderRadius = 4,
    double hPad = 8,
    double vPad = 6,
  }) async {
    final safeText = text.trim().isEmpty ? '—' : text;
    const double scale = 3.5;
    final double innerWidth = (width - (hPad * 2)).clamp(10.0, 2400.0);

    final paragraph = (ui.ParagraphBuilder(
      ui.ParagraphStyle(
        textAlign: align,
        fontSize: fontSize,
        fontWeight: isBold ? ui.FontWeight.bold : ui.FontWeight.normal,
      ),
    )
          ..pushStyle(
            ui.TextStyle(
              color: textColor,
              fontSize: fontSize,
              fontWeight: isBold ? ui.FontWeight.bold : ui.FontWeight.normal,
            ),
          )
          ..addText(safeText))
        .build()
      ..layout(ui.ParagraphConstraints(width: innerWidth));

    final double height =
        (paragraph.height < fontSize + 4 ? fontSize + 4 : paragraph.height) +
            (vPad * 2);

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.scale(scale, scale);

    final rect = ui.Rect.fromLTWH(0, 0, width, height);
    if (bgColor != null) {
      final p = ui.Paint()..color = bgColor;
      if (borderRadius > 0) {
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(rect, ui.Radius.circular(borderRadius)),
          p,
        );
      } else {
        canvas.drawRect(rect, p);
      }
    }
    if (borderColor != null) {
      final p = ui.Paint()
        ..color = borderColor
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.0;
      if (borderRadius > 0) {
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            rect.deflate(0.5),
            ui.Radius.circular((borderRadius - 0.5).clamp(0.0, 50.0)),
          ),
          p,
        );
      } else {
        canvas.drawRect(rect.deflate(0.5), p);
      }
    }

    canvas.drawParagraph(paragraph, ui.Offset(hPad, vPad));

    final picture = recorder.endRecording();
    final img = await picture.toImage(
      (width * scale).ceil().clamp(1, 4500),
      (height * scale).ceil().clamp(1, 4500),
    );
    final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
    img.dispose();
    picture.dispose();

    return pw.Image(
      pw.MemoryImage(bytes),
      width: width,
      height: height,
      fit: pw.BoxFit.contain,
    );
  }

  Future<void> _downloadAdmissionSlipPdf() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ভর্তি ফর্মের PDF তৈরি করতে শিক্ষার্থীর নাম লিখুন।'),
        ),
      );
      return;
    }

    setState(() => _isGeneratingSlip = true);
    try {
      final doc = pw.Document();
      const double w = 520;

      final banner = await _paintFieldBox(
        widget.schoolName,
        width: w,
        fontSize: 16.5,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF042F2E),
        bgColor: const ui.Color(0xFFCCFBF1),
        borderColor: const ui.Color(0xFF0F766E),
        borderRadius: 6,
      );
      final subHeader = await _paintFieldBox(
        'কালিগঞ্জ, গাজীপুর  |  স্থাপিত: ১৯৮৯',
        width: w,
        fontSize: 10.0,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF0F4C5C),
        bgColor: const ui.Color(0xFFF0FDFA),
        borderColor: const ui.Color(0xFF5EEAD4),
        borderRadius: 5,
        vPad: 3.5,
      );
      final title = await _paintFieldBox(
        'শিক্ষার্থী ভর্তি ফর্ম ও তথ্য বিবরণী — $_selectedClass',
        width: w,
        fontSize: 11.5,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF78350F),
        bgColor: const ui.Color(0xFFFEF3C7),
        borderColor: const ui.Color(0xFFF59E0B),
        borderRadius: 5,
      );

      final rowsData = [
        ['শিক্ষার্থীর পূর্ণ নাম', _nameCtrl.text.trim()],
        ['শিক্ষার্থীর নাম (ইংরেজিতে)', _nameEnglishCtrl.text.trim().toUpperCase()],
        ['জন্ম নিবন্ধন নম্বর', _birthRegCtrl.text.trim()],
        ['জন্ম তারিখ', _dobCtrl.text.trim()],
        ['লিঙ্গ', _selectedGender],
        ['যে শ্রেণিতে ভর্তি হতে ইচ্ছুক', _selectedClass],
        if (_rollCtrl.text.trim().isNotEmpty) ['রোল নম্বর', _rollCtrl.text.trim()],
        ['পিতার নাম', _fatherCtrl.text.trim()],
        ['পিতার এনআইডি নম্বর', _fatherNidCtrl.text.trim()],
        ['মাতার নাম', _motherCtrl.text.trim()],
        ['মাতার এনআইডি নম্বর', _motherNidCtrl.text.trim()],
        ['মাতার বিকাশ / নগদ নম্বর', _motherBkashNagadCtrl.text.trim()],
        ['অভিভাবকের মোবাইল নম্বর', _phoneCtrl.text.trim()],
        if (!_isJunior) ['ধর্মীয় বিষয়', _selectedReligion],
        if (_prevSchoolCtrl.text.trim().isNotEmpty)
          ['পূর্ববর্তী বিদ্যালয় (যদি থাকে)', _prevSchoolCtrl.text.trim()],
        ['বর্তমান ঠিকানা', _addressCtrl.text.trim()],
      ];

      final tableRows = <pw.TableRow>[];
      for (int i = 0; i < rowsData.length; i++) {
        final bg = i % 2 == 0
            ? const ui.Color(0xFFFFFFFF)
            : const ui.Color(0xFFF8FAFC);
        tableRows.add(
          pw.TableRow(
            children: [
              await _paintFieldBox(
                rowsData[i][0],
                width: 195,
                fontSize: 9.6,
                isBold: true,
                textColor: const ui.Color(0xFF0F4C5C),
                bgColor: const ui.Color(0xFFF0FDFA),
                vPad: 4.5,
              ),
              await _paintFieldBox(
                rowsData[i][1],
                width: w - 195,
                fontSize: 9.6,
                isBold: i == 0 || i == 1 || i == 2 || i == 8 || i == 10,
                textColor: const ui.Color(0xFF0F172A),
                bgColor: bg,
                vPad: 4.5,
              ),
            ],
          ),
        );
      }

      final sigLeft = await _paintFieldBox(
        'অভিভাবকের স্বাক্ষর',
        width: 160,
        fontSize: 9.5,
        isBold: true,
        align: ui.TextAlign.center,
        bgColor: const ui.Color(0xFFF8FAFC),
        borderColor: const ui.Color(0xFF94A3B8),
      );
      final sigRight = await _paintFieldBox(
        'প্রধান শিক্ষকের স্বাক্ষর',
        width: 160,
        fontSize: 9.5,
        isBold: true,
        align: ui.TextAlign.center,
        bgColor: const ui.Color(0xFFF8FAFC),
        borderColor: const ui.Color(0xFF94A3B8),
      );

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(22),
          build: (context) => pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.teal800, width: 1.5),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            padding: const pw.EdgeInsets.all(10),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                banner,
                pw.SizedBox(height: 4),
                subHeader,
                pw.SizedBox(height: 5),
                title,
                pw.SizedBox(height: 7),
                pw.Table(
                  border:
                      pw.TableBorder.all(color: PdfColors.teal700, width: 0.7),
                  columnWidths: {
                    0: const pw.FixedColumnWidth(195),
                    1: const pw.FixedColumnWidth(w - 195),
                  },
                  children: tableRows,
                ),
                pw.Spacer(),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [sigLeft, sigRight],
                ),
              ],
            ),
          ),
        ),
      );

      final Uint8List bytes = await doc.save();
      final Directory dir = Platform.isAndroid
          ? (await getExternalStorageDirectory() ??
              await getApplicationDocumentsDirectory())
          : await getApplicationDocumentsDirectory();

      final safeName =
          _nameCtrl.text.trim().replaceAll(RegExp(r'[^\w\u0980-\u09ff]+'), '_');
      final file = File('${dir.path}/Admission_${safeName}.pdf');
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      await OpenFilex.open(file.path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ভর্তি ফর্ম PDF তৈরিতে সমস্যা হয়েছে: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGeneratingSlip = false);
      }
    }
  }

  Future<void> _downloadBlankFieldFormPdf() async {
    setState(() => _isGeneratingSlip = true);
    try {
      final doc = pw.Document();
      const double w = 524;
      const double photoW = 88;
      const double labelW = 200;
      const double valueW = w - labelW;

      final topStrip = await _paintFieldBox(
        'প্রাথমিক বিদ্যালয় শিক্ষার্থী ভর্তি কার্যক্রম — অফিশিয়াল আবেদন ফর্ম',
        width: w,
        fontSize: 8.2,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFFFEF3C7),
        bgColor: const ui.Color(0xFF064E3B),
        borderRadius: 4,
        vPad: 3.0,
      );

      final schoolTitle = await _paintFieldBox(
        widget.schoolName,
        width: w,
        fontSize: 16.5,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF042F2E),
        bgColor: const ui.Color(0xFFCCFBF1),
        borderColor: const ui.Color(0xFF0F766E),
        borderRadius: 6,
        vPad: 5.5,
      );

      final locationAndEstBox = await _paintFieldBox(
        'কালিগঞ্জ, গাজীপুর  |  স্থাপিত: ১৯৮৯',
        width: w,
        fontSize: 10.0,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF0F4C5C),
        bgColor: const ui.Color(0xFFF0FDFA),
        borderColor: const ui.Color(0xFF2DD4BF),
        borderRadius: 5,
        vPad: 3.5,
      );

      final title = await _paintFieldBox(
        'নতুন শিক্ষার্থী ভর্তি আবেদন ফর্ম',
        width: w,
        fontSize: 12.0,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF78350F),
        bgColor: const ui.Color(0xFFFEF3C7),
        borderColor: const ui.Color(0xFFF59E0B),
        borderRadius: 5,
        vPad: 4.5,
      );

      final photoBox = await _paintFieldBox(
        'শিক্ষার্থীর ছবি\n(পাসপোর্ট সাইজ)',
        width: photoW,
        fontSize: 8.0,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF0F4C5C),
        bgColor: const ui.Color(0xFFF0FDFA),
        borderColor: const ui.Color(0xFF0F766E),
        borderRadius: 5,
        hPad: 4,
        vPad: 11,
      );

      final blankRows = [
        'শিক্ষার্থীর পূর্ণ নাম',
        'শিক্ষার্থীর নাম (ইংরেজিতে)',
        'জন্ম নিবন্ধন নম্বর',
        'জন্ম তারিখ',
        'লিঙ্গ (ছেলে / মেয়ে)',
        'যে শ্রেণিতে ভর্তি হতে ইচ্ছুক',
        'পিতার নাম',
        'পিতার এনআইডি নম্বর',
        'মাতার নাম',
        'মাতার এনআইডি নম্বর',
        'মাতার বিকাশ / নগদ নম্বর',
        'অভিভাবকের মোবাইল নম্বর',
        'ধর্মীয় বিষয়',
        'পূর্ববর্তী বিদ্যালয় (যদি থাকে)',
        'বর্তমান ঠিকানা',
      ];

      final tableRows = <pw.TableRow>[];
      for (int i = 0; i < blankRows.length; i++) {
        final isHighlightedRow = blankRows[i] == 'যে শ্রেণিতে ভর্তি হতে ইচ্ছুক';
        final rowValueBg = isHighlightedRow
            ? const ui.Color(0xFFFFFBEB)
            : (i % 2 == 0
                ? const ui.Color(0xFFFFFFFF)
                : const ui.Color(0xFFF8FAFC));

        tableRows.add(
          pw.TableRow(
            children: [
              await _paintFieldBox(
                blankRows[i],
                width: labelW,
                fontSize: 9.4,
                isBold: true,
                textColor: isHighlightedRow
                    ? const ui.Color(0xFF78350F)
                    : const ui.Color(0xFF0F4C5C),
                bgColor: isHighlightedRow
                    ? const ui.Color(0xFFFEF3C7)
                    : const ui.Color(0xFFE6FFFA),
                vPad: 4.2,
              ),
              await _paintFieldBox(
                '',
                width: valueW,
                fontSize: 9.4,
                textColor: const ui.Color(0xFF0F172A),
                bgColor: rowValueBg,
                vPad: 4.2,
              ),
            ],
          ),
        );
      }

      final noteBox = await _paintFieldBox(
        'বিশেষ দ্রষ্টব্য: অনুগ্রহ করে স্পষ্ট অক্ষরে তথ্য লিখে ফর্মটি পূরণ করুন এবং নির্ধারিত সময়ের মধ্যে বিদ্যালয়ে জমা দিন অথবা ভর্তি কার্যক্রমের সাথে যুক্ত শিক্ষকের কাছে হস্তান্তর করুন।',
        width: w - photoW - 8,
        fontSize: 8.7,
        isBold: true,
        textColor: const ui.Color(0xFF1E293B),
        bgColor: const ui.Color(0xFFF8FAFC),
        borderColor: const ui.Color(0xFF94A3B8),
        borderRadius: 5,
        vPad: 5.5,
      );

      final sigGuardian = await _paintFieldBox(
        'অভিভাবকের স্বাক্ষর ও তারিখ',
        width: 185,
        fontSize: 9.5,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF0F4C5C),
        bgColor: const ui.Color(0xFFF0FDFA),
        borderColor: const ui.Color(0xFF0F766E),
        borderRadius: 5,
        vPad: 5.5,
      );

      final sigOffice = await _paintFieldBox(
        'গ্রহণকারীর / প্রধান শিক্ষকের স্বাক্ষর',
        width: 205,
        fontSize: 9.5,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF0F4C5C),
        bgColor: const ui.Color(0xFFF0FDFA),
        borderColor: const ui.Color(0xFF0F766E),
        borderRadius: 5,
        vPad: 5.5,
      );

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(20),
          build: (context) => pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.teal800, width: 1.6),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            padding: const pw.EdgeInsets.all(10),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                topStrip,
                pw.SizedBox(height: 4),
                schoolTitle,
                pw.SizedBox(height: 4),
                locationAndEstBox,
                pw.SizedBox(height: 5),
                title,
                pw.SizedBox(height: 7),
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    noteBox,
                    photoBox,
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Table(
                  border:
                      pw.TableBorder.all(color: PdfColors.teal700, width: 0.75),
                  columnWidths: {
                    0: const pw.FixedColumnWidth(labelW),
                    1: const pw.FixedColumnWidth(valueW),
                  },
                  children: tableRows,
                ),
                pw.Spacer(),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [sigGuardian, sigOffice],
                ),
              ],
            ),
          ),
        ),
      );

      final Uint8List bytes = await doc.save();
      final Directory dir = Platform.isAndroid
          ? (await getExternalStorageDirectory() ??
              await getApplicationDocumentsDirectory())
          : await getApplicationDocumentsDirectory();

      final file = File('${dir.path}/Field_Admission_Form.pdf');
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      await OpenFilex.open(file.path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ফিল্ড ফর্ম PDF তৈরিতে সমস্যা হয়েছে: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGeneratingSlip = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('নতুন শিক্ষার্থী ভর্তি ফর্ম', style: TextStyle(fontSize: 17)),
            Text(widget.schoolName, style: const TextStyle(fontSize: 12)),
          ],
        ),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: _isGeneratingSlip
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.picture_as_pdf),
            tooltip: 'ভর্তি ফর্ম PDF',
            onPressed: _isGeneratingSlip ? null : _downloadAdmissionSlipPdf,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              color: Colors.teal.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'ভর্তি শ্রেণি:',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    DropdownButton<String>(
                      value: _selectedClass,
                      items: kAdmissionClasses
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedClass = val);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'শিক্ষার্থীর পূর্ণ নাম',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'শিক্ষার্থীর নাম লিখুন'
                  : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _nameEnglishCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'শিক্ষার্থীর নাম (ইংরেজিতে)',
                hintText: 'e.g. MD. AYUB HOSSAIN',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _birthRegCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'শিক্ষার্থীর জন্ম নিবন্ধন নম্বর',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _dobCtrl,
                    readOnly: true,
                    onTap: _pickDate,
                    decoration: const InputDecoration(
                      labelText: 'জন্ম তারিখ',
                      suffixIcon: Icon(Icons.calendar_today),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedGender,
                    decoration: const InputDecoration(
                      labelText: 'লিঙ্গ',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'ছেলে', child: Text('ছেলে')),
                      DropdownMenuItem(value: 'মেয়ে', child: Text('মেয়ে')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedGender = val);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _rollCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'রোল নম্বর (প্রযোজ্য ক্ষেত্রে)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _fatherCtrl,
              decoration: const InputDecoration(
                labelText: 'পিতার নাম',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'পিতার নাম লিখুন' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _fatherNidCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'পিতার এনআইডি নম্বর',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _motherCtrl,
              decoration: const InputDecoration(
                labelText: 'মাতার নাম',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'মাতার নাম লিখুন' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _motherNidCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'মাতার এনআইডি নম্বর',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _motherBkashNagadCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'মাতার বিকাশ / নগদ নম্বর',
                prefixIcon: Icon(Icons.account_balance_wallet),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'অভিভাবকের মোবাইল নম্বর',
                border: OutlineInputBorder(),
              ),
            ),
            if (!_isJunior) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ধর্মীয় বিষয় নির্বাচন:',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      ...kAdmissionReligionSubjects.map(
                        (subj) => RadioListTile<String>(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title:
                              Text(subj, style: const TextStyle(fontSize: 13.5)),
                          value: subj,
                          groupValue: _selectedReligion,
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedReligion = val);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            TextFormField(
              controller: _prevSchoolCtrl,
              decoration: const InputDecoration(
                labelText: 'পূর্ববর্তী বিদ্যালয় (যদি থাকে)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _addressCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'বর্তমান ঠিকানা',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: _isSaving ? null : () => _saveAdmission(),
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),
                label: const Text(
                  'ভর্তি সম্পন্ন ও সেভ করুন',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: _isSaving
                    ? null
                    : () => _saveAdmission(openPdfAfterSave: true),
                icon: const Icon(Icons.download),
                label: const Text(
                  'সেভ ও ভর্তি ফর্ম PDF ডাউনলোড',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 46,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.teal.shade800,
                  side: BorderSide(color: Colors.teal.shade700, width: 1.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: _isGeneratingSlip ? null : _downloadBlankFieldFormPdf,
                icon: const Icon(Icons.description),
                label: const Text(
                  'ফিল্ডে বিতরণের খালি ফর্ম (PDF)',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
