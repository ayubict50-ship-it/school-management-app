import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class CasualLeaveRecord {
  final String id;
  final String schoolName;
  final String teacherName;
  final String designation;
  final String startDateStr;
  final String endDateStr;
  final int totalDays;
  final String reason;
  final String approverTitle;
  final String sealColorKey;
  final String createdAtStr;

  const CasualLeaveRecord({
    required this.id,
    required this.schoolName,
    required this.teacherName,
    required this.designation,
    required this.startDateStr,
    required this.endDateStr,
    required this.totalDays,
    required this.reason,
    required this.approverTitle,
    required this.sealColorKey,
    required this.createdAtStr,
  });
}

class CasualLeaveScreen extends StatefulWidget {
  const CasualLeaveScreen({super.key});

  @override
  State<CasualLeaveScreen> createState() => _CasualLeaveScreenState();
}

class _CasualLeaveScreenState extends State<CasualLeaveScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _schoolNameController = TextEditingController(
    text: 'জামালপুর নগরপাড়া সরকারি প্রাথমিক বিদ্যালয়',
  );
  final TextEditingController _teacherNameController = TextEditingController();
  final TextEditingController _designationController = TextEditingController(
    text: 'সহকারী শিক্ষক',
  );
  final TextEditingController _reasonController = TextEditingController(
    text: 'ব্যক্তিগত ও জরুরি প্রয়োজনে',
  );
  final TextEditingController _approverTitleController = TextEditingController(
    text: 'প্রধান শিক্ষক / দায়িত্বপ্রাপ্ত কর্মকর্তা',
  );

  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  String _sealColorKey = 'teal';
  bool _isGeneratingPdf = false;

  final List<CasualLeaveRecord> _leaveRecords = [];

  int get _totalDays {
    final start = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final end = DateTime(_endDate.year, _endDate.month, _endDate.day);
    final diff = end.difference(start).inDays + 1;
    return diff > 0 ? diff : 1;
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    return '$day/$month/$year';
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
          if (_endDate.isBefore(_startDate)) {
            _endDate = _startDate;
          }
        } else {
          _endDate = picked;
          if (_endDate.isBefore(_startDate)) {
            _startDate = _endDate;
          }
        }
      });
    }
  }

  void _saveLeaveRecord() {
    if (!_formKey.currentState!.validate()) return;

    final teacher = _teacherNameController.text.trim();
    final record = CasualLeaveRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      schoolName: _schoolNameController.text.trim(),
      teacherName: teacher,
      designation: _designationController.text.trim(),
      startDateStr: _formatDate(_startDate),
      endDateStr: _formatDate(_endDate),
      totalDays: _totalDays,
      reason: _reasonController.text.trim(),
      approverTitle: _approverTitleController.text.trim(),
      sealColorKey: _sealColorKey,
      createdAtStr: _formatDate(DateTime.now()),
    );

    setState(() {
      _leaveRecords.insert(0, record);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$teacher-এর নৈমিত্তিক ছুটির রেকর্ড সংরক্ষিত হয়েছে।')),
    );
  }

  void _loadRecordToForm(CasualLeaveRecord record) {
    setState(() {
      _schoolNameController.text = record.schoolName;
      _teacherNameController.text = record.teacherName;
      _designationController.text = record.designation;
      _reasonController.text = record.reason;
      _approverTitleController.text = record.approverTitle;
      _sealColorKey = record.sealColorKey;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('রেকর্ডের তথ্য আবেদনপত্রে লোড করা হয়েছে।')),
    );
  }

  void _deleteRecord(String id) {
    setState(() {
      _leaveRecords.removeWhere((item) => item.id == id);
    });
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

    final double minTextHeight = fontSize + 4;
    final double textHeight =
        paragraph.height < minTextHeight ? minTextHeight : paragraph.height;
    final double totalHeight = fixedHeight ?? (textHeight + (vPad * 2));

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

    final double dy = fixedHeight != null
        ? ((fixedHeight - paragraph.height) / 2).clamp(0.0, fixedHeight)
        : vPad;

    canvas.drawParagraph(paragraph, ui.Offset(hPad, dy));

    final picture = recorder.endRecording();
    final int imgW = (width * scale).ceil().clamp(1, 4500);
    final int imgH = (totalHeight * scale).ceil().clamp(1, 4500);

    final ui.Image image = await picture.toImage(imgW, imgH);
    final ByteData? byteData =
        await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();

    return pw.Image(
      pw.MemoryImage(byteData!.buffer.asUint8List()),
      width: width,
      height: totalHeight,
      fit: pw.BoxFit.contain,
    );
  }

  Future<Uint8List> _buildLeavePdfBytes() async {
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

    final headerBox = await _paintBoxText(
      '$schoolName\nনৈমিত্তিক ছুটির আবেদনপত্র',
      width: 530,
      fontSize: 13.0,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: const ui.Color(0xFF042F2E),
      bgColor: const ui.Color(0xFFF0FDFA),
      borderColor: const ui.Color(0xFF0F766E),
      borderRadius: 6,
      vPad: 7,
    );

    final addresseeBox = await _paintBoxText(
      'তারিখ: ${_formatDate(DateTime.now())}\n\nবরাবর,\n$approverTitle\n$schoolName\n\nবিষয়: $_totalDays দিনের নৈমিত্তিক ছুটির জন্য আবেদন।',
      width: 530,
      fontSize: 10.5,
      isBold: false,
      align: ui.TextAlign.left,
      vPad: 4,
    );

    final bodyBox = await _paintBoxText(
      'মহোদয়,\nসবিনয় নিবেদন এই যে, আমি নিম্নস্বাক্ষরকারী $teacherName, $designation হিসেবে অত্র বিদ্যালয়ে কর্মরত আছি। $reason আমি আগামী $startStr থেকে $endStr তারিখ পর্যন্ত মোট $_totalDays দিন নৈমিত্তিক ছুটিতে থাকতে ইচ্ছুক।\n\nঅতএব, উক্ত $_totalDays দিনের নৈমিত্তিক ছুটি মঞ্জুর করে বাধিত করবেন।',
      width: 530,
      fontSize: 10.5,
      isBold: false,
      align: ui.TextAlign.left,
      vPad: 6,
    );

    final applicantSigBox = await _paintBoxText(
      'আবেদনকারীর স্বাক্ষর\n\nনাম: $teacherName\nপদবি: $designation',
      width: 230,
      fontSize: 9.5,
      isBold: false,
      align: ui.TextAlign.left,
      borderColor: const ui.Color(0xFF94A3B8),
      borderRadius: 5,
      vPad: 6,
    );

    final sealBox = await _paintBoxText(
      'অনুমোদনকারীর স্বাক্ষর ও সিল\n\n$approverTitle\n$schoolName',
      width: 230,
      fontSize: 9.5,
      isBold: true,
      align: ui.TextAlign.center,
      textColor: sealUiColor,
      bgColor: const ui.Color(0xFFF8FAFC),
      borderColor: sealUiColor,
      borderWidth: 1.5,
      borderRadius: 6,
      vPad: 6,
    );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.teal800, width: 1.2),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          padding: const pw.EdgeInsets.all(14),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              headerBox,
              pw.SizedBox(height: 12),
              addresseeBox,
              pw.SizedBox(height: 10),
              bodyBox,
              pw.SizedBox(height: 28),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [applicantSigBox, sealBox],
              ),
            ],
          ),
        ),
      ),
    );

    return doc.save();
  }

  Future<void> _downloadAndOpenLeavePdf() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isGeneratingPdf = true);
    try {
      final bytes = await _buildLeavePdfBytes();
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
      if (mounted) {
        setState(() => _isGeneratingPdf = false);
      }
    }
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
    final approverTitle = _approverTitleController.text.trim();
    final startStr = _formatDate(_startDate);
    final endStr = _formatDate(_endDate);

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
                  hintText: 'যেমন: মোঃ আইয়ুব হোসেন ভূইয়া',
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
                'মোট ছুটির দিন: $_totalDays দিন',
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
                  if (val != null) {
                    setState(() => _sealColorKey = val);
                  }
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
                        approverTitle.isEmpty ? 'প্রধান শিক্ষক' : approverTitle,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(schoolName),
                      const SizedBox(height: 10),
                      Text(
                        'বিষয়: $_totalDays দিনের নৈমিত্তিক ছুটির জন্য আবেদন।',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'মহোদয়,\nসবিনয় নিবেদন এই যে, আমি নিম্নস্বাক্ষরকারী ${teacherName.isEmpty ? "............................" : teacherName}, $designation হিসেবে অত্র বিদ্যালয়ে কর্মরত আছি। $reason আমি আগামী $startStr থেকে $endStr তারিখ পর্যন্ত মোট $_totalDays দিন নৈমিত্তিক ছুটিতে থাকতে ইচ্ছুক।\n\nঅতএব, উক্ত $_totalDays দিনের নৈমিত্তিক ছুটি মঞ্জুর করে বাধিত করবেন।',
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
                                  approverTitle.isEmpty
                                      ? 'অনুমোদনকারী'
                                      : approverTitle,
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
                onPressed: _saveLeaveRecord,
                icon: const Icon(Icons.bookmark_add),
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
              Text(
                'ছুটির রেকর্ড (${_leaveRecords.length}টি)',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (_leaveRecords.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Text(
                      'এখনো কোনো ছুটির রেকর্ড সেভ করা হয়নি। ফর্ম পূরণ করে "ছুটির রেকর্ডে সংরক্ষণ করুন" চাপুন।',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                )
              else
                ..._leaveRecords.map(
                  (rec) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      onTap: () => _loadRecordToForm(rec),
                      title: Text(
                        '${rec.teacherName} (${rec.totalDays} দিন)',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'মেয়াদ: ${rec.startDateStr} - ${rec.endDateStr}\nকারণ: ${rec.reason} | সেভ: ${rec.createdAtStr}',
                      ),
                      isThreeLine: true,
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteRecord(rec.id),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
