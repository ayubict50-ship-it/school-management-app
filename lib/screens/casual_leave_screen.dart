import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class CasualLeaveRecord {
  final String id;
  final String userUid;
  final String schoolDocId;
  final String schoolName;
  final String teacherName;
  final String designation;
  final String startDateIso;
  final String endDateIso;
  final String startDateStr;
  final String endDateStr;
  final int totalDays;
  final String reason;
  final String approverTitle;
  final String sealColorKey;
  final String createdAtStr;

  const CasualLeaveRecord({
    required this.id,
    required this.userUid,
    required this.schoolDocId,
    required this.schoolName,
    required this.teacherName,
    required this.designation,
    required this.startDateIso,
    required this.endDateIso,
    required this.startDateStr,
    required this.endDateStr,
    required this.totalDays,
    required this.reason,
    required this.approverTitle,
    required this.sealColorKey,
    required this.createdAtStr,
  });

  factory CasualLeaveRecord.fromDoc(DocumentSnapshot doc) {
    final d = (doc.data() as Map<String, dynamic>?) ?? {};
    return CasualLeaveRecord(
      id: doc.id,
      userUid: (d['userUid'] ?? '').toString(),
      schoolDocId: (d['schoolDocId'] ?? '').toString(),
      schoolName: (d['schoolName'] ?? '').toString(),
      teacherName: (d['teacherName'] ?? '').toString(),
      designation: (d['designation'] ?? 'সহকারী শিক্ষক').toString(),
      startDateIso: (d['startDateIso'] ?? '').toString(),
      endDateIso: (d['endDateIso'] ?? '').toString(),
      startDateStr: (d['startDateStr'] ?? '').toString(),
      endDateStr: (d['endDateStr'] ?? '').toString(),
      totalDays: (d['totalDays'] is int)
          ? d['totalDays'] as int
          : int.tryParse('${d['totalDays'] ?? 1}') ?? 1,
      reason: (d['reason'] ?? '').toString(),
      approverTitle: (d['approverTitle'] ?? 'প্রধান শিক্ষক').toString(),
      sealColorKey: (d['sealColorKey'] ?? 'teal').toString(),
      createdAtStr: (d['createdAtStr'] ?? '').toString(),
    );
  }
}

class CasualLeaveScreen extends StatefulWidget {
  final String? schoolDocId;
  final String? initialSchoolName;

  const CasualLeaveScreen({
    super.key,
    this.schoolDocId,
    this.initialSchoolName,
  });

  @override
  State<CasualLeaveScreen> createState() => _CasualLeaveScreenState();
}

class _CasualLeaveScreenState extends State<CasualLeaveScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _schoolNameController;
  final TextEditingController _teacherNameController = TextEditingController();
  final TextEditingController _designationController = TextEditingController(
    text: 'সহকারী শিক্ষক',
  );
  final TextEditingController _reasonController = TextEditingController(
    text: 'ব্যক্তিগত ও জরুরি প্রয়োজনে',
  );
  final TextEditingController _approverTitleController = TextEditingController(
    text: 'প্রধান শিক্ষক',
  );

  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  String _sealColorKey = 'teal';
  bool _isGeneratingPdf = false;
  bool _isSaving = false;

  List<CasualLeaveRecord> _latestRecords = [];

  static const _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  String _toBn(String input) {
    return input.replaceAllMapped(
      RegExp(r'\d'),
      (m) => _bnDigits[int.parse(m.group(0)!)],
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    return _toBn('$day/$month/$year');
  }

  String _toIsoDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  DateTime? _parseIsoDate(String iso) {
    final parts = iso.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  int get _totalDays {
    final start = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final end = DateTime(_endDate.year, _endDate.month, _endDate.day);
    final diff = end.difference(start).inDays + 1;
    return diff > 0 ? diff : 1;
  }

  CollectionReference get _recordsCol {
    final schoolId = (widget.schoolDocId ?? '').trim();
    if (schoolId.isNotEmpty) {
      return FirebaseFirestore.instance
          .collection('schools')
          .doc(schoolId)
          .collection('casual_leave_records');
    }
    return FirebaseFirestore.instance.collection('casual_leave_records');
  }

  @override
  void initState() {
    super.initState();
    final initialSchool = (widget.initialSchoolName ?? '').trim();
    _schoolNameController = TextEditingController(
      text: initialSchool.isNotEmpty
          ? initialSchool
          : 'জামালপুর নগরপাড়া সরকারি প্রাথমিক বিদ্যালয়',
    );
  }

  Color _getSealColor() {
    switch (_sealColorKey) {
      case 'green':
        return const Color(0xFF1B4332);
      case 'red':
        return const Color(0xFF7F1D1D);
      default:
        return const Color(0xFF0F4C5C);
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initialDate = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate.isBefore(_startDate)) _endDate = _startDate;
        } else {
          _endDate = picked;
          if (_endDate.isBefore(_startDate)) _startDate = _endDate;
        }
      });
    }
  }

  Future<void> _saveLeaveRecord() async {
    if (!_formKey.currentState!.validate()) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('রেকর্ড সেভ করতে লগইন থাকা প্রয়োজন।')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final teacher = _teacherNameController.text.trim();
      final approver = _approverTitleController.text.trim().isEmpty
          ? 'প্রধান শিক্ষক'
          : _approverTitleController.text.trim();
      await _recordsCol.add({
        'userUid': user.uid,
        'schoolDocId': (widget.schoolDocId ?? '').trim(),
        'schoolName': _schoolNameController.text.trim(),
        'teacherName': teacher,
        'designation': _designationController.text.trim(),
        'startDateIso': _toIsoDate(_startDate),
        'endDateIso': _toIsoDate(_endDate),
        'startDateStr': _formatDate(_startDate),
        'endDateStr': _formatDate(_endDate),
        'totalDays': _totalDays,
        'reason': _reasonController.text.trim(),
        'approverTitle': approver,
        'sealColorKey': _sealColorKey,
        'createdAtStr': _formatDate(DateTime.now()),
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$teacher-এর ছুটির রেকর্ড ফায়ারস্টোরে সেভ হয়েছে।'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('সেভ করতে সমস্যা হয়েছে: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _loadRecordToForm(CasualLeaveRecord record) {
    setState(() {
      _schoolNameController.text = record.schoolName;
      _teacherNameController.text = record.teacherName;
      _designationController.text = record.designation;
      _reasonController.text = record.reason;
      _approverTitleController.text = record.approverTitle.trim().isEmpty
          ? 'প্রধান শিক্ষক'
          : record.approverTitle;
      _sealColorKey = record.sealColorKey;
      final s = _parseIsoDate(record.startDateIso);
      final e = _parseIsoDate(record.endDateIso);
      if (s != null) _startDate = s;
      if (e != null) _endDate = e;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('রেকর্ডের তথ্য আবেদনপত্রে লোড করা হয়েছে।')),
    );
  }

  Future<void> _deleteRecord(String id) async {
    try {
      await _recordsCol.doc(id).delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('রেকর্ড মুছে ফেলা হয়েছে।')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ডিলিট করতে সমস্যা হয়েছে: $e')),
      );
    }
  }

  Future<pw.Widget> _paintBoxText(
    String text, {
    required double width,
    double fontSize = 10.0,
    bool isBold = false,
    ui.TextAlign align = ui.TextAlign.left,
    ui.Color textColor = const ui.Color(0xFF0F172A),
    ui.Color? bgColor,
    ui.Color? borderColor,
    double borderWidth = 1.0,
    double borderRadius = 0,
    double hPad = 6,
    double vPad = 4,
    double? fixedHeight,
  }) async {
    final safeText = text.trim().isEmpty ? ' ' : text;
    const double scale = 3.5;
    final double innerWidth = (width - (hPad * 2)).clamp(10.0, 2400.0);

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
    final paragraph = builder.build();
    paragraph.layout(ui.ParagraphConstraints(width: innerWidth));

    final minTextHeight = fontSize + 4;
    final textHeight =
        paragraph.height < minTextHeight ? minTextHeight : paragraph.height;
    final totalHeight = fixedHeight ?? (textHeight + (vPad * 2));

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.scale(scale, scale);
    final rect = ui.Rect.fromLTWH(0, 0, width, totalHeight);

    if (bgColor != null) {
      final fillPaint = ui.Paint()
        ..style = ui.PaintingStyle.fill
        ..color = bgColor;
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

    final dy = fixedHeight != null
        ? ((fixedHeight - paragraph.height) / 2).clamp(0.0, fixedHeight)
        : vPad;
    canvas.drawParagraph(paragraph, ui.Offset(hPad, dy));

    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (width * scale).ceil().clamp(1, 4500),
      (totalHeight * scale).ceil().clamp(1, 4500),
    );
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();

    return pw.Image(
      pw.MemoryImage(byteData!.buffer.asUint8List()),
      width: width,
      height: totalHeight,
      fit: pw.BoxFit.contain,
    );
  }

  Future<Uint8List> _buildLeavePdfBytes(
    List<CasualLeaveRecord> allRecords,
  ) async {
    final doc = pw.Document();
    final schoolName = _schoolNameController.text.trim();
    final teacherName = _teacherNameController.text.trim().isEmpty
        ? 'নাম উল্লেখ নেই'
        : _teacherNameController.text.trim();
    final designation = _designationController.text.trim();
    final reason = _reasonController.text.trim();
    final approverTitle = _approverTitleController.text.trim().isEmpty
        ? 'প্রধান শিক্ষক'
        : _approverTitleController.text.trim();
    final sealUiColor = _getSealColor();
    final startStr = _formatDate(_startDate);
    final endStr = _formatDate(_endDate);
    final daysBn = _toBn('$_totalDays');
    final todayBn = _formatDate(DateTime.now());

    final teacherHistory = allRecords
        .where((r) => r.teacherName.trim() == teacherName.trim())
        .toList()
        .reversed
        .toList();

    final int previousLeaveDays =
        teacherHistory.fold<int>(0, (sum, r) => sum + r.totalDays);
    final int currentLeaveDays = _totalDays;
    final int cumulativeLeaveDays = previousLeaveDays + currentLeaveDays;
    const int annualQuota = 20;
    final int remainingLeaveDays = annualQuota - cumulativeLeaveDays;

    final headerBox = await _paintBoxText(
      '$schoolName\nনৈমিত্তিক ছুটির আবেদনপত্র ও ব্যক্তিগত ছুটির খতিয়ান',
      width: 545,
      fontSize: 12.5,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF042F2E),
      bgColor: const ui.Color(0xFFF0FDFA),
      borderColor: const ui.Color(0xFF0F766E),
      borderRadius: 6,
      vPad: 6,
    );

    final addresseeBox = await _paintBoxText(
      'তারিখ: $todayBn\n\nবরাবর,\n$approverTitle\n$schoolName\n\nবিষয়: $daysBn দিনের নৈমিত্তিক ছুটির জন্য আবেদন।',
      width: 545,
      fontSize: 10.0,
      vPad: 3,
    );

    final bodyBox = await _paintBoxText(
      'মহোদয়,\nসবিনয় নিবেদন এই যে, আমি নিম্নস্বাক্ষরকারী $teacherName, $designation হিসেবে অত্র বিদ্যালয়ে কর্মরত আছি। $reason আমি আগামী $startStr থেকে $endStr তারিখ পর্যন্ত মোট $daysBn দিন নৈমিত্তিক ছুটিতে থাকতে ইচ্ছুক।\n\nঅতএব, উক্ত $daysBn দিনের নৈমিত্তিক ছুটি মঞ্জুর করে বাধিত করবেন।',
      width: 545,
      fontSize: 10.0,
      vPad: 5,
    );

    final applicantSigBox = await _paintBoxText(
      'আবেদনকারীর স্বাক্ষর\n\nনাম: $teacherName\nপদবি: $designation',
      width: 245,
      fontSize: 9.0,
      borderColor: const ui.Color(0xFF94A3B8),
      borderRadius: 5,
      vPad: 5,
    );

    final sealBox = await _paintBoxText(
      'অনুমোদনকারীর স্বাক্ষর ও সিল\n\n$approverTitle\n$schoolName',
      width: 245,
      fontSize: 9.0,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: sealUiColor,
      bgColor: const ui.Color(0xFFF8FAFC),
      borderColor: sealUiColor,
      borderWidth: 1.5,
      borderRadius: 6,
      vPad: 5,
    );

    final teacherProfileLeft = await _paintBoxText(
      'শিক্ষকের ব্যক্তিগত রেকর্ড\n\nনাম: $teacherName\nপদবি: $designation\nপ্রতিষ্ঠান: $schoolName',
      width: 210,
      fontSize: 9.0,
      isBold: true,
      align: ui.TextAlign.left,
      bgColor: const ui.Color(0xFFF8FAFC),
      borderColor: const ui.Color(0xFF0F766E),
      borderRadius: 5,
      vPad: 6,
    );

    final summaryRight = await _paintBoxText(
      'নৈমিত্তিক ছুটির সারাংশ (বার্ষিক কোটা: ${_toBn('$annualQuota')} দিন)\n'
      '• পূর্ববর্তী ভোগকৃত ছুটি: ${_toBn('$previousLeaveDays')} দিন\n'
      '• বর্তমান আবেদনকৃত ছুটি: ${_toBn('$currentLeaveDays')} দিন\n'
      '• মোট ভোগকৃত ছুটি (কিউমুলেটিভ): ${_toBn('$cumulativeLeaveDays')} দিন\n'
      '• অবশিষ্ট ছুটি: ${_toBn('$remainingLeaveDays')} দিন',
      width: 325,
      fontSize: 9.0,
      isBold: true,
      align: ui.TextAlign.left,
      bgColor: const ui.Color(0xFFECFDF5),
      borderColor: const ui.Color(0xFF0F766E),
      borderRadius: 5,
      vPad: 6,
    );

    const tableHeaders = [
      'ক্রমিক',
      'তারিখ / মেয়াদ',
      'কারণ',
      'পূর্বের ছুটি',
      'বর্তমান ছুটি',
      'মোট ছুটি',
    ];
    const colWidths = [42.0, 128.0, 159.0, 72.0, 72.0, 72.0];

    final headerWidgets = <pw.Widget>[];
    for (int i = 0; i < tableHeaders.length; i++) {
      headerWidgets.add(
        await _paintBoxText(
          tableHeaders[i],
          width: colWidths[i],
          fontSize: 8.5,
          isBold: true,
          align: ui.TextAlign.center,
          textColor: const ui.Color(0xFFFFFFFF),
          bgColor: const ui.Color(0xFF0F4C5C),
          vPad: 4,
        ),
      );
    }

    final tableRows = <pw.TableRow>[pw.TableRow(children: headerWidgets)];
    int runningTotal = 0;
    int serial = 1;

    for (final rec in teacherHistory) {
      final prev = runningTotal;
      runningTotal += rec.totalDays;
      final rowVals = [
        _toBn('$serial'),
        '${_toBn(rec.startDateStr)} - ${_toBn(rec.endDateStr)}',
        rec.reason,
        _toBn('$prev দিন'),
        _toBn('${rec.totalDays} দিন'),
        _toBn('$runningTotal দিন'),
      ];
      final cells = <pw.Widget>[];
      for (int c = 0; c < rowVals.length; c++) {
        cells.add(
          await _paintBoxText(
            rowVals[c],
            width: colWidths[c],
            fontSize: 8.2,
            isBold: c == 5,
            align: c == 2 ? ui.TextAlign.left : ui.TextAlign.center,
            bgColor: serial % 2 == 0
                ? const ui.Color(0xFFF0FDFA)
                : const ui.Color(0xFFFFFFFF),
            vPad: 3.5,
          ),
        );
      }
      tableRows.add(pw.TableRow(children: cells));
      serial++;
    }

    final finalPrev = runningTotal;
    final finalTotal = finalPrev + currentLeaveDays;
    final currentVals = [
      _toBn('$serial'),
      '$startStr - $endStr (চলতি)',
      reason,
      _toBn('$finalPrev দিন'),
      _toBn('$currentLeaveDays দিন'),
      _toBn('$finalTotal দিন'),
    ];
    final currentCells = <pw.Widget>[];
    for (int c = 0; c < currentVals.length; c++) {
      currentCells.add(
        await _paintBoxText(
          currentVals[c],
          width: colWidths[c],
          fontSize: 8.2,
          isBold: true,
          align: c == 2 ? ui.TextAlign.left : ui.TextAlign.center,
          textColor: const ui.Color(0xFF064E3B),
          bgColor: const ui.Color(0xFFFEF3C7),
          vPad: 3.5,
        ),
      );
    }
    tableRows.add(pw.TableRow(children: currentCells));

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(18),
        build: (context) => [
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.teal800, width: 1.2),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            padding: const pw.EdgeInsets.all(12),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                headerBox,
                pw.SizedBox(height: 10),
                addresseeBox,
                pw.SizedBox(height: 8),
                bodyBox,
                pw.SizedBox(height: 20),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [applicantSigBox, sealBox],
                ),
                pw.SizedBox(height: 16),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [teacherProfileLeft, summaryRight],
                ),
                pw.SizedBox(height: 8),
                pw.Table(
                  border: pw.TableBorder.all(
                    color: PdfColors.teal700,
                    width: 0.7,
                  ),
                  columnWidths: {
                    for (int i = 0; i < colWidths.length; i++)
                      i: pw.FixedColumnWidth(colWidths[i]),
                  },
                  children: tableRows,
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  Future<void> _downloadAndOpenLeavePdf() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isGeneratingPdf = true);
    try {
      final bytes = await _buildLeavePdfBytes(_latestRecords);
      final dir = Platform.isAndroid
          ? (await getExternalStorageDirectory() ??
              await getApplicationDocumentsDirectory())
          : await getApplicationDocumentsDirectory();

      final cleanName = _teacherNameController.text
          .trim()
          .replaceAll(RegExp(r'[^\w\u0980-\u09ff]+'), '_');
      final fileName =
          'Casual_Leave_${cleanName.isEmpty ? "Teacher" : cleanName}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF তৈরি হয়েছে: $fileName')),
      );
      await OpenFilex.open(file.path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF তৈরিতে সমস্যা হয়েছে: $e')),
      );
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  Widget _buildCumulativeRecordSection(List<CasualLeaveRecord> allRecords) {
    final typedName = _teacherNameController.text.trim();
    final targetName = typedName.isNotEmpty
        ? typedName
        : (allRecords.isNotEmpty ? allRecords.first.teacherName.trim() : '');

    if (targetName.isEmpty) {
      return const SizedBox.shrink();
    }

    final teacherHistory = allRecords
        .where((r) => r.teacherName.trim() == targetName)
        .toList()
        .reversed
        .toList();

    final int previousDays =
        teacherHistory.fold<int>(0, (sum, r) => sum + r.totalDays);
    final int currentDays = _totalDays;
    final int cumulativeDays = previousDays + currentDays;
    const int annualQuota = 20;
    final int remainingDays = annualQuota - cumulativeDays;

    final schoolName = _schoolNameController.text.trim();
    final designation = _designationController.text.trim();
    final startStr = _formatDate(_startDate);
    final endStr = _formatDate(_endDate);
    final reason = _reasonController.text.trim();

    int runningTotal = 0;
    final rows = <DataRow>[];

    for (int i = 0; i < teacherHistory.length; i++) {
      final rec = teacherHistory[i];
      final prev = runningTotal;
      runningTotal += rec.totalDays;
      rows.add(
        DataRow(
          color: WidgetStateProperty.all(
            i % 2 == 1 ? const Color(0xFFF0FDFA) : Colors.white,
          ),
          cells: [
            DataCell(Text(_toBn('${i + 1}'))),
            DataCell(
              Text('${_toBn(rec.startDateStr)} - ${_toBn(rec.endDateStr)}'),
            ),
            DataCell(Text(rec.reason)),
            DataCell(Text(_toBn('$prev দিন'))),
            DataCell(Text(_toBn('${rec.totalDays} দিন'))),
            DataCell(
              Text(
                _toBn('$runningTotal দিন'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
    }

    final currentRowTotal = runningTotal + currentDays;
    rows.add(
      DataRow(
        color: WidgetStateProperty.all(const Color(0xFFFEF3C7)),
        cells: [
          DataCell(
            Text(
              _toBn('${teacherHistory.length + 1}'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          DataCell(
            Text(
              '$startStr - $endStr (চলতি)',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          DataCell(
            Text(
              reason,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          DataCell(
            Text(
              _toBn('$runningTotal দিন'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          DataCell(
            Text(
              _toBn('$currentDays দিন'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          DataCell(
            Text(
              _toBn('$currentRowTotal দিন'),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF064E3B),
              ),
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        const Text(
          'ব্যক্তিগত ছুটির খতিয়ান (কিউমুলেটিভ)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF0F766E), width: 1.2),
            borderRadius: BorderRadius.circular(10),
            color: Colors.white,
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 520;
                  final leftCard = Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      border: Border.all(color: const Color(0xFF0F766E)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'শিক্ষকের ব্যক্তিগত রেকর্ড',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Color(0xFF042F2E),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text('নাম: $targetName'),
                        Text('পদবি: $designation'),
                        Text('প্রতিষ্ঠান: $schoolName'),
                      ],
                    ),
                  );
                  final rightCard = Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      border: Border.all(color: const Color(0xFF0F766E)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'নৈমিত্তিক ছুটির সারাংশ (বার্ষিক কোটা: ${_toBn('$annualQuota')} দিন)',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Color(0xFF064E3B),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '• পূর্ববর্তী ভোগকৃত ছুটি: ${_toBn('$previousDays')} দিন',
                        ),
                        Text(
                          '• বর্তমান আবেদনকৃত ছুটি: ${_toBn('$currentDays')} দিন',
                        ),
                        Text(
                          '• মোট ভোগকৃত ছুটি (কিউমুলেটিভ): ${_toBn('$cumulativeDays')} দিন',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '• অবশিষ্ট ছুটি: ${_toBn('$remainingDays')} দিন',
                        ),
                      ],
                    ),
                  );

                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: leftCard),
                        const SizedBox(width: 10),
                        Expanded(child: rightCard),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      leftCard,
                      const SizedBox(height: 8),
                      rightCard,
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(
                    const Color(0xFF0F4C5C),
                  ),
                  headingTextStyle: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                  border: TableBorder.all(color: const Color(0xFF0F766E)),
                  columns: const [
                    DataColumn(label: Text('ক্রমিক')),
                    DataColumn(label: Text('তারিখ / মেয়াদ')),
                    DataColumn(label: Text('কারণ')),
                    DataColumn(label: Text('পূর্বের ছুটি')),
                    DataColumn(label: Text('বর্তমান ছুটি')),
                    DataColumn(label: Text('মোট ছুটি')),
                  ],
                  rows: rows,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _schoolNameController.dispose();
    _teacherNameController.dispose();
    _designationController.dispose();
    _reasonController.dispose();
    _approverTitleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sealColor = _getSealColor();
    final schoolName = _schoolNameController.text.trim();
    final teacherName = _teacherNameController.text.trim();
    final designation = _designationController.text.trim();
    final reason = _reasonController.text.trim();
    final approverTitle = _approverTitleController.text.trim().isEmpty
        ? 'প্রধান শিক্ষক'
        : _approverTitleController.text.trim();
    final startStr = _formatDate(_startDate);
    final endStr = _formatDate(_endDate);
    final daysBn = _toBn('$_totalDays');
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('নৈমিত্তিক ছুটি ও সিল'),
        backgroundColor: const Color(0xFF0F4C5C),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: _isGeneratingPdf
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.picture_as_pdf),
            tooltip: 'PDF ডাউনলোড',
            onPressed: _isGeneratingPdf ? null : _downloadAndOpenLeavePdf,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _schoolNameController,
                decoration: const InputDecoration(
                  labelText: 'প্রতিষ্ঠানের নাম',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'প্রতিষ্ঠানের নাম দিন' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _teacherNameController,
                decoration: const InputDecoration(
                  labelText: 'শিক্ষকের নাম',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'শিক্ষকের নাম দিন' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _designationController,
                decoration: const InputDecoration(
                  labelText: 'পদবি',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(isStart: true),
                      icon: const Icon(Icons.calendar_today),
                      label: Text('শুরু: $startStr'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(isStart: false),
                      icon: const Icon(Icons.event),
                      label: Text('শেষ: $endStr'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'মোট ছুটির দিন: $daysBn দিন',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reasonController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'ছুটির কারণ',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _approverTitleController,
                decoration: const InputDecoration(
                  labelText: 'সিলের পদবি / অনুমোদনকারী',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _sealColorKey,
                decoration: const InputDecoration(
                  labelText: 'সিলের রঙ',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'teal', child: Text('নীলচে সবুজ')),
                  DropdownMenuItem(value: 'green', child: Text('গাঢ় সবুজ')),
                  DropdownMenuItem(value: 'red', child: Text('গাঢ় লাল')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _sealColorKey = val);
                },
              ),
              const SizedBox(height: 20),
              const Text(
                'অফিশিয়াল নৈমিত্তিক ছুটির আবেদনপত্র',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Text(
                          schoolName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Center(
                        child: Text(
                          'নৈমিত্তিক ছুটির আবেদনপত্র',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text('তারিখ: ${_formatDate(DateTime.now())}'),
                      const SizedBox(height: 8),
                      const Text('বরাবর,'),
                      Text(
                        approverTitle,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(schoolName),
                      const SizedBox(height: 10),
                      Text(
                        'বিষয়: $daysBn দিনের নৈমিত্তিক ছুটির জন্য আবেদন।',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'মহোদয়,\nসবিনয় নিবেদন এই যে, আমি নিম্নস্বাক্ষরকারী ${teacherName.isEmpty ? "............................" : teacherName}, $designation হিসেবে অত্র বিদ্যালয়ে কর্মরত আছি। $reason আমি আগামী $startStr থেকে $endStr তারিখ পর্যন্ত মোট $daysBn দিন নৈমিত্তিক ছুটিতে থাকতে ইচ্ছুক।\n\nঅতএব, উক্ত $daysBn দিনের নৈমিত্তিক ছুটি মঞ্জুর করে বাধিত করবেন।',
                        style: const TextStyle(height: 1.45),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 120,
                                height: 1,
                                color: Colors.black54,
                              ),
                              const SizedBox(height: 4),
                              const Text('আবেদনকারীর স্বাক্ষর'),
                            ],
                          ),
                          Container(
                            width: 155,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: sealColor, width: 1.8),
                              borderRadius: BorderRadius.circular(8),
                              color: sealColor.withValues(alpha: 0.05),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'স্বাক্ষর ও সিল',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: sealColor,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Divider(
                                  height: 1,
                                  color: sealColor.withValues(alpha: 0.6),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  approverTitle,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: sealColor,
                                  ),
                                ),
                                Text(
                                  schoolName,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: sealColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveLeaveRecord,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.bookmark_add),
                label: const Text('ছুটির রেকর্ডে সংরক্ষণ করুন'),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                  foregroundColor: Colors.white,
                ),
                onPressed: _isGeneratingPdf ? null : _downloadAndOpenLeavePdf,
                icon: _isGeneratingPdf
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download),
                label: const Text('আবেদনপত্র ডাউনলোড (PDF)'),
              ),
              const SizedBox(height: 22),
              StreamBuilder(
                stream: _recordsCol
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text('রেকর্ড লোড সমস্যা: ${snapshot.error}');
                  }
                  final docs = snapshot.data?.docs ?? [];
                  final records = docs
                      .map((d) => CasualLeaveRecord.fromDoc(d as DocumentSnapshot))
                      .where((r) =>
                          currentUid == null ||
                          r.userUid.isEmpty ||
                          r.userUid == currentUid)
                      .toList();
                  _latestRecords = records;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'ছুটির রেকর্ড (${_toBn('${records.length}')}টি)',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (records.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(14),
                            child: Text(
                              'এখনো কোনো ছুটির রেকর্ড সেভ করা হয়নি।',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        )
                      else
                        ...records.map(
                          (rec) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              onTap: () => _loadRecordToForm(rec),
                              title: Text(
                                '${rec.teacherName} (${_toBn('${rec.totalDays}')} দিন)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                'মেয়াদ: ${_toBn(rec.startDateStr)} - ${_toBn(rec.endDateStr)}\nকারণ: ${rec.reason} | সেভ: ${_toBn(rec.createdAtStr)}',
                              ),
                              isThreeLine: true,
                              trailing: IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _deleteRecord(rec.id),
                              ),
                            ),
                          ),
                        ),
                      _buildCumulativeRecordSection(records),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
