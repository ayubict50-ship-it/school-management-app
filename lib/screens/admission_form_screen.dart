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
  final _fatherEnglishCtrl = TextEditingController();
  final _fatherNidCtrl = TextEditingController();
  final _motherCtrl = TextEditingController();
  final _motherEnglishCtrl = TextEditingController();
  final _motherNidCtrl = TextEditingController();
  final _motherBkashNagadCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _prevSchoolCtrl = TextEditingController();
  final _verifierTeacherCtrl = TextEditingController();

  bool _isSaving = false;
  bool _isGeneratingSlip = false;

  static const _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  String _toBn(String input) {
    return input.replaceAllMapped(
      RegExp(r'\d'),
      (m) => _bnDigits[int.parse(m.group(0)!)],
    );
  }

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
    _fatherEnglishCtrl.dispose();
    _fatherNidCtrl.dispose();
    _motherCtrl.dispose();
    _motherEnglishCtrl.dispose();
    _motherNidCtrl.dispose();
    _motherBkashNagadCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _prevSchoolCtrl.dispose();
    _verifierTeacherCtrl.dispose();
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
        'fatherNameEnglish': _fatherEnglishCtrl.text.trim().toUpperCase(),
        'fatherNid': _fatherNidCtrl.text.trim(),
        'motherName': _motherCtrl.text.trim(),
        'motherNameEnglish': _motherEnglishCtrl.text.trim().toUpperCase(),
        'motherNid': _motherNidCtrl.text.trim(),
        'motherBkashNagad': _motherBkashNagadCtrl.text.trim(),
        'gender': _selectedGender,
        'phone': _phoneCtrl.text.trim(),
        'religionSubject': _selectedReligion,
        'previousSchool': _prevSchoolCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'verifierTeacher': _verifierTeacherCtrl.text.trim(),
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
    _fatherEnglishCtrl.clear();
    _fatherNidCtrl.clear();
    _motherCtrl.clear();
    _motherEnglishCtrl.clear();
    _motherNidCtrl.clear();
    _motherBkashNagadCtrl.clear();
    _phoneCtrl.clear();
    _addressCtrl.clear();
    _prevSchoolCtrl.clear();
    _verifierTeacherCtrl.clear();
    setState(() {
      _selectedGender = 'ছেলে';
      _selectedReligion = kAdmissionReligionSubjects.first;
    });
  }

  Future<pw.Widget> _paintFieldBox(
    String text, {
    required double width,
    double fontSize = 10.0,
    bool isBold = false,
    ui.TextAlign align = ui.TextAlign.left,
    ui.Color textColor = const ui.Color(0xFF0F172A),
    ui.Color? bgColor,
    ui.Color? borderColor,
    double borderWidth = 1.0,
    double borderRadius = 4,
    double hPad = 8,
    double vPad = 5,
    double? fixedHeight,
    bool drawBottomGuide = false,
  }) async {
    final safeText = text.trim().isEmpty ? ' ' : text;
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

    final double minH =
        (paragraph.height < fontSize + 4 ? fontSize + 4 : paragraph.height) +
            (vPad * 2);
    final double height = fixedHeight ?? minH;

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

    if (drawBottomGuide) {
      final guidePaint = ui.Paint()
        ..color = const ui.Color(0xFFCBD5E1)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 0.8;
      canvas.drawLine(
        ui.Offset(hPad, height - 4.5),
        ui.Offset(width - hPad, height - 4.5),
        guidePaint,
      );
    }

    if (borderColor != null && borderWidth > 0) {
      final p = ui.Paint()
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
          p,
        );
      } else {
        canvas.drawRect(rect.deflate(inset), p);
      }
    }

    final dy = fixedHeight != null
        ? ((fixedHeight - paragraph.height) / 2).clamp(0.0, fixedHeight)
        : vPad;
    canvas.drawParagraph(paragraph, ui.Offset(hPad, dy));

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

  Future<pw.Widget> _buildAttachmentBox(double totalWidth) async {
    return _paintFieldBox(
      'সংযুক্তি (প্রয়োজনীয় কাগজপত্র):  ১. শিক্ষার্থীর অনলাইন জন্ম নিবন্ধন সনদের ফটোকপি   ২. পিতা ও মাতার এনআইডি (NID)-এর ফটোকপি   ৩. পূর্ববর্তী বিদ্যালয়ের ছাড়পত্র / প্রত্যয়নপত্র (প্রযোজ্য ক্ষেত্রে)।',
      width: totalWidth,
      fontSize: 7.9,
      isBold: true,
      textColor: const ui.Color(0xFF0F4C5C),
      bgColor: const ui.Color(0xFFF0FDFA),
      borderColor: const ui.Color(0xFF2DD4BF),
      borderRadius: 5,
      hPad: 8,
      vPad: 4.5,
    );
  }

  Future<pw.Widget> _buildSignatureRow({
    required double totalWidth,
    required String verifierName,
  }) async {
    const double gap = 8.0;
    final double boxW = (totalWidth - (gap * 2)) / 3;

    final sigGuardian = await _paintFieldBox(
      'অভিভাবকের স্বাক্ষর ও তারিখ',
      width: boxW,
      fontSize: 8.8,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF042F2E),
      bgColor: const ui.Color(0xFFF0FDFA),
      borderColor: const ui.Color(0xFF0F766E),
      borderRadius: 6,
      vPad: 8,
      fixedHeight: 50,
    );

    final verifierDisplay = verifierName.trim().isEmpty
        ? 'যাচাইকারী শিক্ষকের নাম ও স্বাক্ষর'
        : 'যাচাইকারী শিক্ষক\n${verifierName.trim()}';
    final sigVerifier = await _paintFieldBox(
      verifierDisplay,
      width: boxW,
      fontSize: 8.6,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF78350F),
      bgColor: const ui.Color(0xFFFFFBEB),
      borderColor: const ui.Color(0xFFD97706),
      borderRadius: 6,
      vPad: 7,
      fixedHeight: 50,
    );

    final sigHead = await _paintFieldBox(
      'প্রধান শিক্ষকের স্বাক্ষর ও সিল',
      width: boxW,
      fontSize: 8.8,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF1E1B4B),
      bgColor: const ui.Color(0xFFEEF2FF),
      borderColor: const ui.Color(0xFF4338CA),
      borderRadius: 6,
      vPad: 8,
      fixedHeight: 50,
    );

    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [sigGuardian, sigVerifier, sigHead],
    );
  }

  Future<pw.Table> _buildStyledFormTable({
    required double totalWidth,
    required List<_FormRowSpec> specs,
    required bool isBlankForm,
  }) async {
    const double badgeW = 34;
    const double labelW = 166;
    final double valueW = totalWidth - badgeW - labelW;

    final rows = <pw.TableRow>[];
    int dataIndex = 0;

    for (final spec in specs) {
      if (spec.isSectionHeader) {
        rows.add(
          pw.TableRow(
            children: [
              await _paintFieldBox(
                spec.sectionTitle,
                width: totalWidth,
                fontSize: 9.2,
                isBold: true,
                textColor: const ui.Color(0xFFFFFFFF),
                bgColor: spec.accentColor,
                hPad: 10,
                vPad: 3.4,
              ),
              pw.Container(),
              pw.Container(),
            ],
          ),
        );
        continue;
      }

      dataIndex++;
      final serialBn = _toBn(dataIndex.toString().padLeft(2, '0'));
      final isClassHighlight = spec.isHighlight;

      final badgeBg =
          isClassHighlight ? const ui.Color(0xFFD97706) : spec.accentColor;
      final labelBg =
          isClassHighlight ? const ui.Color(0xFFFEF3C7) : spec.softBg;
      final valueBg = isClassHighlight
          ? const ui.Color(0xFFFFFBEB)
          : (dataIndex % 2 == 0
              ? const ui.Color(0xFFF8FAFC)
              : const ui.Color(0xFFFFFFFF));

      rows.add(
        pw.TableRow(
          children: [
            await _paintFieldBox(
              serialBn,
              width: badgeW,
              fontSize: 8.6,
              isBold: true,
              align: ui.TextAlign.center,
              textColor: const ui.Color(0xFFFFFFFF),
              bgColor: badgeBg,
              hPad: 2,
              vPad: 3.5,
            ),
            await _paintFieldBox(
              spec.label,
              width: labelW,
              fontSize: 8.9,
              isBold: true,
              textColor: isClassHighlight
                  ? const ui.Color(0xFF78350F)
                  : const ui.Color(0xFF0F172A),
              bgColor: labelBg,
              hPad: 7,
              vPad: 3.5,
            ),
            await _paintFieldBox(
              isBlankForm ? '' : (spec.value.isEmpty ? '—' : spec.value),
              width: valueW,
              fontSize: 9.0,
              isBold: spec.boldValue || isClassHighlight,
              textColor: isClassHighlight
                  ? const ui.Color(0xFF78350F)
                  : const ui.Color(0xFF0F172A),
              bgColor: valueBg,
              hPad: 8,
              vPad: 3.5,
              drawBottomGuide: isBlankForm,
            ),
          ],
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.teal700, width: 0.7),
      columnWidths: {
        0: const pw.FixedColumnWidth(badgeW),
        1: const pw.FixedColumnWidth(labelW),
        2: pw.FixedColumnWidth(valueW),
      },
      children: rows,
    );
  }

  List<_FormRowSpec> _buildSpecs({required bool isBlankForm}) {
    const teal = ui.Color(0xFF0F766E);
    const tealSoft = ui.Color(0xFFE6FFFA);
    const indigo = ui.Color(0xFF1D4ED8);
    const indigoSoft = ui.Color(0xFFEFF6FF);
    const emerald = ui.Color(0xFF047857);
    const emeraldSoft = ui.Color(0xFFECFDF5);
    const slate = ui.Color(0xFF0F4C5C);
    const slateSoft = ui.Color(0xFFF1F5F9);

    return [
      _FormRowSpec.section('ক. শিক্ষার্থীর ব্যক্তিগত তথ্য', teal),
      _FormRowSpec.row(
        label: 'শিক্ষার্থীর পূর্ণ নাম',
        value: _nameCtrl.text.trim(),
        accentColor: teal,
        softBg: tealSoft,
        boldValue: true,
      ),
      _FormRowSpec.row(
        label: 'শিক্ষার্থীর নাম (ইংরেজিতে)',
        value: _nameEnglishCtrl.text.trim().toUpperCase(),
        accentColor: teal,
        softBg: tealSoft,
        boldValue: true,
      ),
      _FormRowSpec.row(
        label: 'জন্ম নিবন্ধন নম্বর',
        value: _toBn(_birthRegCtrl.text.trim()),
        accentColor: teal,
        softBg: tealSoft,
      ),
      _FormRowSpec.row(
        label: 'জন্ম তারিখ',
        value: _toBn(_dobCtrl.text.trim()),
        accentColor: teal,
        softBg: tealSoft,
      ),
      _FormRowSpec.row(
        label: 'লিঙ্গ (ছেলে / মেয়ে)',
        value: _selectedGender,
        accentColor: teal,
        softBg: tealSoft,
      ),
      _FormRowSpec.row(
        label: 'যে শ্রেণিতে ভর্তি হতে ইচ্ছুক',
        value: _selectedClass,
        accentColor: const ui.Color(0xFFB45309),
        softBg: const ui.Color(0xFFFEF3C7),
        isHighlight: true,
      ),
      if (!isBlankForm && _rollCtrl.text.trim().isNotEmpty)
        _FormRowSpec.row(
          label: 'রোল নম্বর',
          value: _toBn(_rollCtrl.text.trim()),
          accentColor: teal,
          softBg: tealSoft,
        ),
      _FormRowSpec.section('খ. পিতার তথ্য', indigo),
      _FormRowSpec.row(
        label: 'পিতার নাম (বাংলায়)',
        value: _fatherCtrl.text.trim(),
        accentColor: indigo,
        softBg: indigoSoft,
      ),
      _FormRowSpec.row(
        label: 'পিতার নাম (ইংরেজিতে)',
        value: _fatherEnglishCtrl.text.trim().toUpperCase(),
        accentColor: indigo,
        softBg: indigoSoft,
        boldValue: true,
      ),
      _FormRowSpec.row(
        label: 'পিতার এনআইডি নম্বর',
        value: _toBn(_fatherNidCtrl.text.trim()),
        accentColor: indigo,
        softBg: indigoSoft,
      ),
      _FormRowSpec.section('গ. মাতার তথ্য', emerald),
      _FormRowSpec.row(
        label: 'মাতার নাম (বাংলায়)',
        value: _motherCtrl.text.trim(),
        accentColor: emerald,
        softBg: emeraldSoft,
      ),
      _FormRowSpec.row(
        label: 'মাতার নাম (ইংরেজিতে)',
        value: _motherEnglishCtrl.text.trim().toUpperCase(),
        accentColor: emerald,
        softBg: emeraldSoft,
        boldValue: true,
      ),
      _FormRowSpec.row(
        label: 'মাতার এনআইডি নম্বর',
        value: _toBn(_motherNidCtrl.text.trim()),
        accentColor: emerald,
        softBg: emeraldSoft,
      ),
      _FormRowSpec.row(
        label: 'মাতার বিকাশ / নগদ নম্বর',
        value: _toBn(_motherBkashNagadCtrl.text.trim()),
        accentColor: emerald,
        softBg: emeraldSoft,
      ),
      _FormRowSpec.section('ঘ. যোগাযোগ ও অন্যান্য তথ্য', slate),
      _FormRowSpec.row(
        label: 'অভিভাবকের মোবাইল নম্বর',
        value: _toBn(_phoneCtrl.text.trim()),
        accentColor: slate,
        softBg: slateSoft,
      ),
      _FormRowSpec.row(
        label: 'ধর্মীয় বিষয়',
        value: _isJunior ? '—' : _selectedReligion,
        accentColor: slate,
        softBg: slateSoft,
      ),
      if (isBlankForm || _prevSchoolCtrl.text.trim().isNotEmpty)
        _FormRowSpec.row(
          label: 'পূর্ববর্তী বিদ্যালয় (যদি থাকে)',
          value: _prevSchoolCtrl.text.trim(),
          accentColor: slate,
          softBg: slateSoft,
        ),
      _FormRowSpec.row(
        label: 'বর্তমান ঠিকানা',
        value: _addressCtrl.text.trim(),
        accentColor: slate,
        softBg: slateSoft,
      ),
    ];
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
      const double w = 524;

      final topStrip = await _paintFieldBox(
        'প্রাথমিক বিদ্যালয় শিক্ষার্থী ভর্তি কার্যক্রম — অফিশিয়াল আবেদন ফর্ম',
        width: w,
        fontSize: 8.4,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFFFEF3C7),
        bgColor: const ui.Color(0xFF064E3B),
        borderColor: const ui.Color(0xFFD97706),
        borderRadius: 5,
        vPad: 3.0,
      );

      final banner = await _paintFieldBox(
        widget.schoolName,
        width: w,
        fontSize: 16.0,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF042F2E),
        bgColor: const ui.Color(0xFFCCFBF1),
        borderColor: const ui.Color(0xFF0F766E),
        borderWidth: 1.3,
        borderRadius: 6,
        vPad: 4.5,
      );

      final subHeader = await _paintFieldBox(
        'কালিগঞ্জ, গাজীপুর  |  স্থাপিত: ১৯৮৯',
        width: w,
        fontSize: 9.5,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF0F4C5C),
        bgColor: const ui.Color(0xFFF0FDFA),
        borderColor: const ui.Color(0xFF2DD4BF),
        borderRadius: 5,
        vPad: 2.8,
      );

      final title = await _paintFieldBox(
        'শিক্ষার্থী ভর্তি ফর্ম ও তথ্য বিবরণী — $_selectedClass',
        width: w,
        fontSize: 11.0,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF78350F),
        bgColor: const ui.Color(0xFFFEF3C7),
        borderColor: const ui.Color(0xFFD97706),
        borderRadius: 5,
        vPad: 3.6,
      );

      final table = await _buildStyledFormTable(
        totalWidth: w,
        specs: _buildSpecs(isBlankForm: false),
        isBlankForm: false,
      );

      final attachmentBox = await _buildAttachmentBox(w);

      final signatureRow = await _buildSignatureRow(
        totalWidth: w,
        verifierName: _verifierTeacherCtrl.text,
      );

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(16),
          build: (context) => pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.teal900, width: 1.8),
              borderRadius: pw.BorderRadius.circular(10),
              color: PdfColors.white,
            ),
            padding: const pw.EdgeInsets.all(8),
            child: pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.amber700, width: 0.7),
                borderRadius: pw.BorderRadius.circular(7),
              ),
              padding: const pw.EdgeInsets.all(8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  topStrip,
                  pw.SizedBox(height: 3.5),
                  banner,
                  pw.SizedBox(height: 3),
                  subHeader,
                  pw.SizedBox(height: 4),
                  title,
                  pw.SizedBox(height: 6),
                  table,
                  pw.SizedBox(height: 6),
                  attachmentBox,
                  pw.Spacer(),
                  signatureRow,
                ],
              ),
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
      final file = File('${dir.path}/Admission_$safeName.pdf');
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
      const double photoW = 86;

      final topStrip = await _paintFieldBox(
        'প্রাথমিক বিদ্যালয় শিক্ষার্থী ভর্তি কার্যক্রম — অফিশিয়াল আবেদন ফর্ম',
        width: w,
        fontSize: 8.4,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFFFEF3C7),
        bgColor: const ui.Color(0xFF064E3B),
        borderColor: const ui.Color(0xFFD97706),
        borderRadius: 5,
        vPad: 3.0,
      );

      final schoolTitle = await _paintFieldBox(
        widget.schoolName,
        width: w,
        fontSize: 16.0,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF042F2E),
        bgColor: const ui.Color(0xFFCCFBF1),
        borderColor: const ui.Color(0xFF0F766E),
        borderWidth: 1.3,
        borderRadius: 6,
        vPad: 4.5,
      );

      final locationAndEstBox = await _paintFieldBox(
        'কালিগঞ্জ, গাজীপুর  |  স্থাপিত: ১৯৮৯',
        width: w,
        fontSize: 9.5,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF0F4C5C),
        bgColor: const ui.Color(0xFFF0FDFA),
        borderColor: const ui.Color(0xFF2DD4BF),
        borderRadius: 5,
        vPad: 2.8,
      );

      final title = await _paintFieldBox(
        'নতুন শিক্ষার্থী ভর্তি আবেদন ফর্ম',
        width: w,
        fontSize: 11.4,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF78350F),
        bgColor: const ui.Color(0xFFFEF3C7),
        borderColor: const ui.Color(0xFFD97706),
        borderRadius: 5,
        vPad: 3.6,
      );

      final photoBox = await _paintFieldBox(
        'শিক্ষার্থীর ছবি\n(পাসপোর্ট সাইজ)',
        width: photoW,
        fontSize: 7.8,
        isBold: true,
        align: ui.TextAlign.center,
        textColor: const ui.Color(0xFF0F4C5C),
        bgColor: const ui.Color(0xFFF0FDFA),
        borderColor: const ui.Color(0xFF0F766E),
        borderRadius: 5,
        hPad: 4,
        vPad: 9,
      );

      final noteBox = await _paintFieldBox(
        'বিশেষ দ্রষ্টব্য: অনুগ্রহ করে স্পষ্ট অক্ষরে তথ্য লিখে ফর্মটি পূরণ করুন এবং নির্ধারিত সময়ের মধ্যে বিদ্যালয়ে জমা দিন অথবা ভর্তি কার্যক্রমের সাথে যুক্ত শিক্ষকের কাছে হস্তান্তর করুন।',
        width: w - photoW - 8,
        fontSize: 8.3,
        isBold: true,
        textColor: const ui.Color(0xFF1E293B),
        bgColor: const ui.Color(0xFFF8FAFC),
        borderColor: const ui.Color(0xFF94A3B8),
        borderRadius: 5,
        vPad: 4.5,
      );

      final table = await _buildStyledFormTable(
        totalWidth: w,
        specs: _buildSpecs(isBlankForm: true),
        isBlankForm: true,
      );

      final attachmentBox = await _buildAttachmentBox(w);

      final signatureRow = await _buildSignatureRow(
        totalWidth: w,
        verifierName: _verifierTeacherCtrl.text,
      );

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(16),
          build: (context) => pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.teal900, width: 1.8),
              borderRadius: pw.BorderRadius.circular(10),
              color: PdfColors.white,
            ),
            padding: const pw.EdgeInsets.all(8),
            child: pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.amber700, width: 0.7),
                borderRadius: pw.BorderRadius.circular(7),
              ),
              padding: const pw.EdgeInsets.all(8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  topStrip,
                  pw.SizedBox(height: 3.5),
                  schoolTitle,
                  pw.SizedBox(height: 3),
                  locationAndEstBox,
                  pw.SizedBox(height: 4),
                  title,
                  pw.SizedBox(height: 5),
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [noteBox, photoBox],
                  ),
                  pw.SizedBox(height: 5),
                  table,
                  pw.SizedBox(height: 5),
                  attachmentBox,
                  pw.Spacer(),
                  signatureRow,
                ],
              ),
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

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 1.5,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.teal.shade100),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: Colors.teal.shade800, size: 20),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.teal.shade900,
                  ),
                ),
              ],
            ),
            const Divider(height: 16),
            ...children,
          ],
        ),
      ),
    );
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
        backgroundColor: const Color(0xFF0F4C5C),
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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.teal.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
            const SizedBox(height: 12),
            _sectionCard(
              title: 'শিক্ষার্থীর তথ্য',
              icon: Icons.child_care,
              children: [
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
              ],
            ),
            _sectionCard(
              title: 'পিতা ও মাতার তথ্য',
              icon: Icons.family_restroom,
              children: [
                TextFormField(
                  controller: _fatherCtrl,
                  decoration: const InputDecoration(
                    labelText: 'পিতার নাম (বাংলায়)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'পিতার নাম লিখুন'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _fatherEnglishCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'পিতার নাম (ইংরেজিতে)',
                    hintText: 'e.g. MD. ABDUR RAHMAN',
                    border: OutlineInputBorder(),
                  ),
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
                const SizedBox(height: 12),
                TextFormField(
                  controller: _motherCtrl,
                  decoration: const InputDecoration(
                    labelText: 'মাতার নাম (বাংলায়)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'মাতার নাম লিখুন'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _motherEnglishCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'মাতার নাম (ইংরেজিতে)',
                    hintText: 'e.g. MOST. FATEMA BEGUM',
                    border: OutlineInputBorder(),
                  ),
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
              ],
            ),
            _sectionCard(
              title: 'অন্যান্য ও যাচাইকারী তথ্য',
              icon: Icons.verified_user,
              children: [
                if (!_isJunior) ...[
                  const Text(
                    'ধর্মীয় বিষয় নির্বাচন:',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  ...kAdmissionReligionSubjects.map(
                    (subj) => RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(subj, style: const TextStyle(fontSize: 13.5)),
                      value: subj,
                      groupValue: _selectedReligion,
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedReligion = val);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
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
                const SizedBox(height: 10),
                TextFormField(
                  controller: _verifierTeacherCtrl,
                  decoration: const InputDecoration(
                    labelText: 'যাচাইকারী শিক্ষকের নাম (PDF-এর মাঝে থাকবে)',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F4C5C),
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
            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }
}

class _FormRowSpec {
  final bool isSectionHeader;
  final String sectionTitle;
  final String label;
  final String value;
  final ui.Color accentColor;
  final ui.Color softBg;
  final bool isHighlight;
  final bool boldValue;

  const _FormRowSpec._({
    required this.isSectionHeader,
    this.sectionTitle = '',
    this.label = '',
    this.value = '',
    required this.accentColor,
    this.softBg = const ui.Color(0xFFFFFFFF),
    this.isHighlight = false,
    this.boldValue = false,
  });

  factory _FormRowSpec.section(String title, ui.Color accentColor) {
    return _FormRowSpec._(
      isSectionHeader: true,
      sectionTitle: title,
      accentColor: accentColor,
    );
  }

  factory _FormRowSpec.row({
    required String label,
    required String value,
    required ui.Color accentColor,
    required ui.Color softBg,
    bool isHighlight = false,
    bool boldValue = false,
  }) {
    return _FormRowSpec._(
      isSectionHeader: false,
      label: label,
      value: value,
      accentColor: accentColor,
      softBg: softBg,
      isHighlight: isHighlight,
      boldValue: boldValue,
    );
  }
}
