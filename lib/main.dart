import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'screens/admission_form_screen.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const UniversalSchoolApp());
}

class UniversalSchoolApp extends StatelessWidget {
  const UniversalSchoolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'স্কুল ডাটা ও রেজাল্ট ম্যানেজমেন্ট',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        useMaterial3: true,
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasData && snapshot.data != null) {
            return SchoolHomePage(user: snapshot.data!);
          }
          return const LoginScreen();
        },
      ),
    );
  }
}

const List<String> kReligionSubjects = [
  'ইসলাম ও নৈতিক শিক্ষা',
  'হিন্দু ধর্ম ও নৈতিক শিক্ষা',
  'বৌদ্ধ ধর্ম ও নৈতিক শিক্ষা',
  'খ্রিস্ট ধর্ম ও নৈতিক শিক্ষা',
];

const String kCombinedPrimarySubjectLabel =
    'চারু ও কারুকলা, ধর্ম ও নৈতিক শিক্ষা ও পরিবেশ পরিচিতি';

bool isJuniorPrimaryClass(String className) {
  return className == 'প্রথম শ্রেণি' || className == 'দ্বিতীয় শ্রেণি';
}

class StudentRecord {
  final String id;
  String roll;
  String name;
  String birthRegNo;
  String dateOfBirth;
  String gender;
  String fatherName;
  String fatherNid;
  String motherName;
  String motherNid;
  String motherBkashNagad;
  String phone;
  String previousSchool;
  String address;
  String religionSubject;
  int bangla;
  int english;
  int math;
  int science;
  int bgs;
  int religionMarks;
  int arts;
  int combinedPrimaryMarks;

  StudentRecord({
    required this.id,
    required this.roll,
    required this.name,
    required this.birthRegNo,
    required this.dateOfBirth,
    required this.gender,
    required this.fatherName,
    required this.fatherNid,
    required this.motherName,
    required this.motherNid,
    required this.motherBkashNagad,
    required this.phone,
    required this.previousSchool,
    required this.address,
    required this.religionSubject,
    required this.bangla,
    required this.english,
    required this.math,
    required this.science,
    required this.bgs,
    required this.religionMarks,
    required this.arts,
    required this.combinedPrimaryMarks,
  });

  int totalMarksForClass(String className) {
    if (isJuniorPrimaryClass(className)) {
      return bangla + english + math + combinedPrimaryMarks;
    }
    return bangla + english + math + science + bgs + religionMarks + arts;
  }

  int failCountForClass(String className) {
    int count = 0;
    if (isJuniorPrimaryClass(className)) {
      if (bangla < 35) count++;
      if (english < 35) count++;
      if (math < 35) count++;
      if (combinedPrimaryMarks < 35) count++;
      return count;
    }
    if (bangla < 35) count++;
    if (english < 35) count++;
    if (math < 35) count++;
    if (science < 35) count++;
    if (bgs < 35) count++;
    if (religionMarks < 35) count++;
    if (arts < 35) count++;
    return count;
  }

  static int _toInt(dynamic val) {
    if (val is int) return val;
    return int.tryParse('${val ?? 0}') ?? 0;
  }

  factory StudentRecord.fromDoc(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};
    final rel = (data['religionSubject'] ?? kReligionSubjects.first).toString();
    final fallbackCombined = _toInt(data['arts']) +
        _toInt(data['religionMarks']) +
        _toInt(data['bgs']);
    final combinedVal = data.containsKey('combinedPrimaryMarks')
        ? _toInt(data['combinedPrimaryMarks'])
        : fallbackCombined;

    return StudentRecord(
      id: doc.id,
      roll: (data['roll'] ?? '').toString(),
      name: (data['name'] ?? '').toString(),
      birthRegNo: (data['birthRegNo'] ?? '').toString(),
      dateOfBirth: (data['dateOfBirth'] ?? '').toString(),
      gender: (data['gender'] ?? 'ছেলে').toString(),
      fatherName: (data['fatherName'] ?? '').toString(),
      fatherNid: (data['fatherNid'] ?? '').toString(),
      motherName: (data['motherName'] ?? '').toString(),
      motherNid: (data['motherNid'] ?? '').toString(),
      motherBkashNagad: (data['motherBkashNagad'] ?? '').toString(),
      phone: (data['phone'] ?? '').toString(),
      previousSchool: (data['previousSchool'] ?? '').toString(),
      address: (data['address'] ?? '').toString(),
      religionSubject:
          kReligionSubjects.contains(rel) ? rel : kReligionSubjects.first,
      bangla: _toInt(data['bangla']),
      english: _toInt(data['english']),
      math: _toInt(data['math']),
      science: _toInt(data['science']),
      bgs: _toInt(data['bgs']),
      religionMarks: _toInt(data['religionMarks']),
      arts: _toInt(data['arts']),
      combinedPrimaryMarks: combinedVal,
    );
  }
}

class SchoolHomePage extends StatefulWidget {
  final User user;
  const SchoolHomePage({super.key, required this.user});

  @override
  State<SchoolHomePage> createState() => _SchoolHomePageState();
}

class _SchoolHomePageState extends State<SchoolHomePage> {
  int _selectedIndex = 0;
  bool _isLoadingSchool = true;
  bool _isGeneratingPdf = false;
  String? _schoolDocId;
  String _schoolName = '';
  String _examName = 'বার্ষিক পরীক্ষা - ২০২৬';
  String _selectedClass = 'পঞ্চম শ্রেণি';
  List<StudentRecord> _latestStudents = [];

  final List<String> _classes = [
    'প্রথম শ্রেণি',
    'দ্বিতীয় শ্রেণি',
    'তৃতীয় শ্রেণি',
    'চতুর্থ শ্রেণি',
    'পঞ্চম শ্রেণি',
  ];

  String _buildDocIdFromName(String name) {
    final cleaned = name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\u0980-\u09ff]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? 'default_school' : cleaned;
  }

  CollectionReference? get _studentsCollection {
    if (_schoolDocId == null || _schoolDocId!.isEmpty) return null;
    return FirebaseFirestore.instance
        .collection('schools')
        .doc(_schoolDocId)
        .collection('classes')
        .doc(_selectedClass)
        .collection('students');
  }

  DocumentReference get _userProfileDoc {
    return FirebaseFirestore.instance.collection('users').doc(widget.user.uid);
  }

  @override
  void initState() {
    super.initState();
    _loadUserSchool();
  }

  Future<void> _loadUserSchool() async {
    setState(() => _isLoadingSchool = true);
    try {
      final userSnap = await _userProfileDoc.get();
      String? resolvedDocId;
      String? resolvedSchoolName;

      if (userSnap.exists && userSnap.data() != null) {
        final userData = userSnap.data()! as Map<String, dynamic>;
        final rawDocId = (userData['schoolDocId'] ?? userData['schoolId'] ?? '')
            .toString()
            .trim();
        final rawName = (userData['schoolName'] ?? '').toString().trim();

        if (rawDocId.isNotEmpty) {
          resolvedDocId = rawDocId;
        } else if (rawName.isNotEmpty) {
          resolvedDocId = _buildDocIdFromName(rawName);
        }
        if (rawName.isNotEmpty) {
          resolvedSchoolName = rawName;
        }
      }

      if (resolvedDocId != null && resolvedDocId.isNotEmpty) {
        final schoolSnap = await FirebaseFirestore.instance
            .collection('schools')
            .doc(resolvedDocId)
            .get();

        String finalSchoolName = resolvedSchoolName ?? resolvedDocId;
        String finalExamName = _examName;

        if (schoolSnap.exists && schoolSnap.data() != null) {
          final schoolData = schoolSnap.data()! as Map<String, dynamic>;
          final docSchoolName =
              (schoolData['schoolName'] ?? '').toString().trim();
          final docExamName = (schoolData['examName'] ?? '').toString().trim();
          if (docSchoolName.isNotEmpty) finalSchoolName = docSchoolName;
          if (docExamName.isNotEmpty) finalExamName = docExamName;
        }

        if (!mounted) return;
        setState(() {
          _schoolDocId = resolvedDocId;
          _schoolName = finalSchoolName;
          _examName = finalExamName;
          _isLoadingSchool = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _schoolDocId = null;
          _schoolName = '';
          _isLoadingSchool = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingSchool = false);
    }
  }

  Future<void> _saveSchoolAndLinkUser({
    required String schoolName,
    required String examName,
    String? existingDocId,
  }) async {
    final docId = (existingDocId != null && existingDocId.trim().isNotEmpty)
        ? existingDocId.trim()
        : _buildDocIdFromName(schoolName);

    await FirebaseFirestore.instance.collection('schools').doc(docId).set({
      'schoolName': schoolName,
      'examName': examName,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _userProfileDoc.set({
      'email': widget.user.email ?? '',
      'schoolDocId': docId,
      'schoolName': schoolName,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (!mounted) return;
    setState(() {
      _schoolDocId = docId;
      _schoolName = schoolName;
      _examName = examName;
    });
  }

  /// সুপার ডিজাইন বক্স পেইন্টিং হেল্পার: গ্রেডিয়েন্ট/সলিড কালার, বর্ডার ও হাই-রেজোলিউশন PDF বক্স আঁকে
  Future<pw.Widget> _paintBoxText(
    String text, {
    required double width,
    double fontSize = 9.5,
    bool isBold = false,
    ui.TextAlign align = ui.TextAlign.center,
    ui.Color textColor = const ui.Color(0xFF0F172A),
    ui.Color? bgColor,
    ui.Color? gradientEndColor,
    ui.Color? borderColor,
    double borderWidth = 1.0,
    double borderRadius = 0,
    double hPad = 5,
    double vPad = 3.5,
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
      final Paint fillPaint = ui.Paint()..style = ui.PaintingStyle.fill;
      if (gradientEndColor != null) {
        fillPaint.shader = ui.Gradient.linear(
          ui.Offset(0, 0),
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
    final int imgW = (width * scale).ceil().clamp(1, 4500);
    final int imgH = (totalHeight * scale).ceil().clamp(1, 4500);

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

  String _formatTodayBangla() {
    final now = DateTime.now();
    final d = now.day.toString().padLeft(2, '0');
    final m = now.month.toString().padLeft(2, '0');
    return '$d/$m/${now.year}';
  }

  Future<Uint8List> _buildPdfBytes() async {
    final isResultTab = _selectedIndex == 1;
    final isJunior = isJuniorPrimaryClass(_selectedClass);
    final doc = pw.Document();
    final dateStr = _formatTodayBangla();

    if (!isResultTab) {
      final list = _sortByRoll(_latestStudents);
      final totalCount = list.length;
      final maleCount = list.where((s) => s.gender == 'ছেলে').length;
      final femaleCount = list.where((s) => s.gender == 'মেয়ে').length;

      final headers = [
        'রোল',
        'শিক্ষার্থীর নাম',
        'পিতার নাম',
        'মাতার নাম',
        'লিঙ্গ',
        'মোবাইল',
      ];
      const colWidths = [38.0, 134.0, 122.0, 122.0, 48.0, 81.0];

      final topRibbon = await _paintBoxText(
        'গণপ্রজাতন্ত্রী বাংলাদেশ সরকার অনুমোদিত প্রাথমিক শিক্ষা তথ্য বিবরণী',
        width: 545,
        fontSize: 8.5,
        isBold: true,
        textColor: const ui.Color(0xFFFEF3C7),
        bgColor: const ui.Color(0xFF064E3B),
        gradientEndColor: const ui.Color(0xFF0F766E),
        borderRadius: 4,
        vPad: 3,
      );

      final schoolBanner = await _paintBoxText(
        _schoolName,
        width: 545,
        fontSize: 17.5,
        isBold: true,
        textColor: const ui.Color(0xFF042F2E),
        bgColor: const ui.Color(0xFFCCFBF1),
        gradientEndColor: const ui.Color(0xFFE0F2FE),
        borderColor: const ui.Color(0xFF0F766E),
        borderWidth: 1.5,
        borderRadius: 7,
        vPad: 7,
      );

      final subTitleBadge = await _paintBoxText(
        'শিক্ষার্থী তালিকা — $_selectedClass  |  $_examName',
        width: 545,
        fontSize: 11.0,
        isBold: true,
        textColor: const ui.Color(0xFF78350F),
        bgColor: const ui.Color(0xFFFEF3C7),
        borderColor: const ui.Color(0xFFF59E0B),
        borderWidth: 1.0,
        borderRadius: 5,
        vPad: 4,
      );

      final card1 = await _paintBoxText(
        'মোট শিক্ষার্থী: $totalCount জন',
        width: 175,
        fontSize: 9.5,
        isBold: true,
        textColor: const ui.Color(0xFF064E3B),
        bgColor: const ui.Color(0xFFECFDF5),
        borderColor: const ui.Color(0xFF34D399),
        borderWidth: 1.2,
        borderRadius: 6,
        vPad: 5,
      );
      final card2 = await _paintBoxText(
        'ছেলে শিক্ষার্থী: $maleCount জন',
        width: 175,
        fontSize: 9.5,
        isBold: true,
        textColor: const ui.Color(0xFF1E3A8A),
        bgColor: const ui.Color(0xFFEFF6FF),
        borderColor: const ui.Color(0xFF60A5FA),
        borderWidth: 1.2,
        borderRadius: 6,
        vPad: 5,
      );
      final card3 = await _paintBoxText(
        'মেয়ে শিক্ষার্থী: $femaleCount জন',
        width: 175,
        fontSize: 9.5,
        isBold: true,
        textColor: const ui.Color(0xFF831843),
        bgColor: const ui.Color(0xFFFDF2F8),
        borderColor: const ui.Color(0xFFF472B6),
        borderWidth: 1.2,
        borderRadius: 6,
        vPad: 5,
      );

      final headerWidgets = <pw.Widget>[];
      for (int i = 0; i < headers.length; i++) {
        headerWidgets.add(
          await _paintBoxText(
            headers[i],
            width: colWidths[i],
            fontSize: 9.5,
            isBold: true,
            textColor: const ui.Color(0xFFFFFFFF),
            bgColor: const ui.Color(0xFF0F4C5C),
            gradientEndColor: const ui.Color(0xFF0F766E),
            vPad: 5.5,
          ),
        );
      }

      final bodyRows = <pw.TableRow>[];
      for (int rIdx = 0; rIdx < list.length; rIdx++) {
        final s = list[rIdx];
        final rowBg = rIdx % 2 == 1
            ? const ui.Color(0xFFF0FDFA)
            : const ui.Color(0xFFFFFFFF);
        final isFemale = s.gender == 'মেয়ে';

        final values = [
          s.roll,
          s.name,
          s.fatherName,
          s.motherName,
          s.gender,
          s.phone,
        ];
        final cells = <pw.Widget>[];
        for (int c = 0; c < values.length; c++) {
          final isLeft = c == 1 || c == 2 || c == 3;
          ui.Color cellTextColor = const ui.Color(0xFF1E293B);
          ui.Color cellBg = rowBg;
          bool boldCell = c == 0 || c == 1;

          if (c == 0) {
            cellBg = const ui.Color(0xFFE6FFFA);
            cellTextColor = const ui.Color(0xFF0F766E);
          } else if (c == 4) {
            boldCell = true;
            if (isFemale) {
              cellBg = const ui.Color(0xFFFCE7F3);
              cellTextColor = const ui.Color(0xFF9D174D);
            } else {
              cellBg = const ui.Color(0xFFDBEAFE);
              cellTextColor = const ui.Color(0xFF1E40AF);
            }
          }

          cells.add(
            await _paintBoxText(
              values[c],
              width: colWidths[c],
              fontSize: 9.0,
              isBold: boldCell,
              align: isLeft ? ui.TextAlign.left : ui.TextAlign.center,
              textColor: cellTextColor,
              bgColor: cellBg,
              vPad: 4.5,
            ),
          );
        }
        bodyRows.add(pw.TableRow(children: cells));
      }

      final sigTeacher = await _paintBoxText(
        'শ্রেণি শিক্ষকের স্বাক্ষর ও সিল',
        width: 165,
        fontSize: 9.5,
        isBold: true,
        textColor: const ui.Color(0xFF0F172A),
        bgColor: const ui.Color(0xFFF8FAFC),
        borderColor: const ui.Color(0xFF94A3B8),
        borderRadius: 5,
        vPad: 5,
      );
      final sigHead = await _paintBoxText(
        'প্রধান শিক্ষকের স্বাক্ষর ও সিল',
        width: 165,
        fontSize: 9.5,
        isBold: true,
        textColor: const ui.Color(0xFF0F172A),
        bgColor: const ui.Color(0xFFF8FAFC),
        borderColor: const ui.Color(0xFF94A3B8),
        borderRadius: 5,
        vPad: 5,
      );
      final footerBar = await _paintBoxText(
        'অফিশিয়াল ডিজিটাল রিপোর্ট  •  প্রস্তুতির তারিখ: $dateStr',
        width: 545,
        fontSize: 8.5,
        isBold: true,
        align: ui.TextAlign.right,
        textColor: const ui.Color(0xFF475569),
        vPad: 2,
      );

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(16),
          build: (context) => [
            pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.teal800, width: 1.5),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              padding: const pw.EdgeInsets.all(10),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  topRibbon,
                  pw.SizedBox(height: 5),
                  schoolBanner,
                  pw.SizedBox(height: 5),
                  subTitleBadge,
                  pw.SizedBox(height: 7),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [card1, card2, card3],
                  ),
                  pw.SizedBox(height: 9),
                  pw.Table(
                    border: pw.TableBorder.all(
                        color: PdfColors.teal700, width: 0.75),
                    columnWidths: {
                      for (int i = 0; i < colWidths.length; i++)
                        i: pw.FixedColumnWidth(colWidths[i]),
                    },
                    children: [
                      pw.TableRow(children: headerWidgets),
                      ...bodyRows,
                    ],
                  ),
                  pw.SizedBox(height: 26),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [sigTeacher, sigHead],
                  ),
                  pw.SizedBox(height: 6),
                  footerBar,
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      final list = _sortMeritList(_latestStudents);
      final totalStudents = list.length;
      final passCount =
          list.where((s) => s.failCountForClass(_selectedClass) == 0).length;
      final failCountTotal = totalStudents - passCount;
      final passRate = totalStudents == 0
          ? '০%'
          : '${((passCount / totalStudents) * 100).toStringAsFixed(1)}%';

      final headers = isJunior
          ? const [
              'মেধা',
              'রোল',
              'শিক্ষার্থীর নাম',
              'বাংলা',
              'ইংরেজি',
              'প্রাথমিক গণিত',
              'চারু, ধর্ম ও পরিবেশ',
              'মোট',
              'অবস্থা',
            ]
          : const [
              'মেধা',
              'রোল',
              'শিক্ষার্থীর নাম',
              'বাংলা',
              'ইংরেজি',
              'গণিত',
              'বিজ্ঞান',
              'বাবিপ্র',
              'ধর্ম',
              'চারু',
              'মোট',
              'অবস্থা',
            ];

      final colWidths = isJunior
          ? [44.0, 40.0, 202.0, 58.0, 58.0, 76.0, 138.0, 62.0, 118.0]
          : [40.0, 38.0, 174.0, 50.0, 52.0, 50.0, 52.0, 52.0, 48.0, 48.0, 58.0, 118.0];

      final topRibbon = await _paintBoxText(
        'একাডেমিক ফলাফল ও মেধা ক্রমপত্র — প্রিন্ট ও সংরক্ষণ কপি',
        width: 794,
        fontSize: 8.5,
        isBold: true,
        textColor: const ui.Color(0xFFFEF3C7),
        bgColor: const ui.Color(0xFF064E3B),
        gradientEndColor: const ui.Color(0xFF0F766E),
        borderRadius: 4,
        vPad: 3,
      );

      final schoolBanner = await _paintBoxText(
        _schoolName,
        width: 794,
        fontSize: 18.0,
        isBold: true,
        textColor: const ui.Color(0xFF042F2E),
        bgColor: const ui.Color(0xFFCCFBF1),
        gradientEndColor: const ui.Color(0xFFE0F2FE),
        borderColor: const ui.Color(0xFF0F766E),
        borderWidth: 1.5,
        borderRadius: 7,
        vPad: 6.5,
      );

      final subTitleBadge = await _paintBoxText(
        'ফলাফল ও মেধাতালিকা — $_selectedClass  |  $_examName',
        width: 794,
        fontSize: 11.5,
        isBold: true,
        textColor: const ui.Color(0xFF78350F),
        bgColor: const ui.Color(0xFFFEF3C7),
        borderColor: const ui.Color(0xFFF59E0B),
        borderWidth: 1.0,
        borderRadius: 5,
        vPad: 4,
      );

      final sum1 = await _paintBoxText(
        'মোট পরীক্ষার্থী: $totalStudents জন',
        width: 192,
        fontSize: 9.5,
        isBold: true,
        textColor: const ui.Color(0xFF0F172A),
        bgColor: const ui.Color(0xFFF1F5F9),
        borderColor: const ui.Color(0xFF64748B),
        borderWidth: 1.2,
        borderRadius: 6,
        vPad: 4.5,
      );
      final sum2 = await _paintBoxText(
        'উত্তীর্ণ (পাস): $passCount জন',
        width: 192,
        fontSize: 9.5,
        isBold: true,
        textColor: const ui.Color(0xFF14532D),
        bgColor: const ui.Color(0xFFDCFCE7),
        borderColor: const ui.Color(0xFF22C55E),
        borderWidth: 1.2,
        borderRadius: 6,
        vPad: 4.5,
      );
      final sum3 = await _paintBoxText(
        'অনুত্তীর্ণ (ফেল): $failCountTotal জন',
        width: 192,
        fontSize: 9.5,
        isBold: true,
        textColor: const ui.Color(0xFF7F1D1D),
        bgColor: const ui.Color(0xFFFEE2E2),
        borderColor: const ui.Color(0xFFEF4444),
        borderWidth: 1.2,
        borderRadius: 6,
        vPad: 4.5,
      );
      final sum4 = await _paintBoxText(
        'পাসের হার: $passRate',
        width: 192,
        fontSize: 9.5,
        isBold: true,
        textColor: const ui.Color(0xFF312E81),
        bgColor: const ui.Color(0xFFEEF2FF),
        borderColor: const ui.Color(0xFF6366F1),
        borderWidth: 1.2,
        borderRadius: 6,
        vPad: 4.5,
      );

      final headerWidgets = <pw.Widget>[];
      for (int i = 0; i < headers.length; i++) {
        headerWidgets.add(
          await _paintBoxText(
            headers[i],
            width: colWidths[i],
            fontSize: 8.8,
            isBold: true,
            textColor: const ui.Color(0xFFFFFFFF),
            bgColor: const ui.Color(0xFF0F4C5C),
            gradientEndColor: const ui.Color(0xFF0F766E),
            vPad: 5,
          ),
        );
      }

      final bodyRows = <pw.TableRow>[];
      int passRankCounter = 0;
      for (int index = 0; index < list.length; index++) {
        final s = list[index];
        final fails = s.failCountForClass(_selectedClass);
        final total = s.totalMarksForClass(_selectedClass);
        final isPass = fails == 0;
        if (isPass) passRankCounter++;

        final statusText = isPass ? 'উত্তীর্ণ (পাস)' : '$fails বিষয়ে ফেল';

        final rawMarks = isJunior
            ? [
                s.bangla,
                s.english,
                s.math,
                s.combinedPrimaryMarks,
              ]
            : [
                s.bangla,
                s.english,
                s.math,
                s.science,
                s.bgs,
                s.religionMarks,
                s.arts,
              ];

        final values = isJunior
            ? [
                '${index + 1}',
                s.roll,
                s.name,
                '${s.bangla}',
                '${s.english}',
                '${s.math}',
                '${s.combinedPrimaryMarks}',
                '$total',
                statusText,
              ]
            : [
                '${index + 1}',
                s.roll,
                s.name,
                '${s.bangla}',
                '${s.english}',
                '${s.math}',
                '${s.science}',
                '${s.bgs}',
                '${s.religionMarks}',
                '${s.arts}',
                '$total',
                statusText,
              ];

        final rowBg = isPass
            ? (index % 2 == 1
                ? const ui.Color(0xFFF8FAFC)
                : const ui.Color(0xFFFFFFFF))
            : const ui.Color(0xFFFFF1F2);

        final cells = <pw.Widget>[];
        for (int c = 0; c < values.length; c++) {
          final isLeft = c == 2;
          final isMeritCol = c == 0;
          final isTotalCol = c == values.length - 2;
          final isStatusCol = c == values.length - 1;

          int? subjectMark;
          if (c >= 3 && c < 3 + rawMarks.length) {
            subjectMark = rawMarks[c - 3];
          }
          final isSubjectFail = subjectMark != null && subjectMark < 35;

          ui.Color cellBg = rowBg;
          ui.Color cellText = const ui.Color(0xFF0F172A);
          bool boldCell = isMeritCol || isTotalCol;

          if (isMeritCol && isPass) {
            if (passRankCounter == 1) {
              cellBg = const ui.Color(0xFFFEF08A);
              cellText = const ui.Color(0xFF854D0E);
              boldCell = true;
            } else if (passRankCounter == 2) {
              cellBg = const ui.Color(0xFFBAE6FD);
              cellText = const ui.Color(0xFF0369A1);
              boldCell = true;
            } else if (passRankCounter == 3) {
              cellBg = const ui.Color(0xFFDDD6FE);
              cellText = const ui.Color(0xFF5B21B6);
              boldCell = true;
            }
          }

          if (isSubjectFail) {
            cellBg = const ui.Color(0xFFFEE2E2);
            cellText = const ui.Color(0xFFB91C1C);
            boldCell = true;
          }

          if (isTotalCol) {
            boldCell = true;
            if (isPass) {
              cellBg = const ui.Color(0xFFF0FDF4);
              cellText = const ui.Color(0xFF166534);
            } else {
              cellBg = const ui.Color(0xFFFEE2E2);
              cellText = const ui.Color(0xFFB91C1C);
            }
          }

          if (isStatusCol) {
            boldCell = true;
            if (isPass) {
              cellBg = const ui.Color(0xFFBBF7D0);
              cellText = const ui.Color(0xFF14532D);
            } else {
              cellBg = const ui.Color(0xFFFECACA);
              cellText = const ui.Color(0xFF991B1B);
            }
          }

          cells.add(
            await _paintBoxText(
              values[c],
              width: colWidths[c],
              fontSize: 8.8,
              isBold: boldCell,
              align: isLeft ? ui.TextAlign.left : ui.TextAlign.center,
              textColor: cellText,
              bgColor: cellBg,
              vPad: 4.0,
            ),
          );
        }
        bodyRows.add(pw.TableRow(children: cells));
      }

      final sigTeacher = await _paintBoxText(
        'শ্রেণি শিক্ষকের স্বাক্ষর ও সিল',
        width: 185,
        fontSize: 9.5,
        isBold: true,
        textColor: const ui.Color(0xFF0F172A),
        bgColor: const ui.Color(0xFFF8FAFC),
        borderColor: const ui.Color(0xFF94A3B8),
        borderRadius: 5,
        vPad: 5,
      );
      final sigHead = await _paintBoxText(
        'প্রধান শিক্ষকের স্বাক্ষর ও সিল',
        width: 185,
        fontSize: 9.5,
        isBold: true,
        textColor: const ui.Color(0xFF0F172A),
        bgColor: const ui.Color(0xFFF8FAFC),
        borderColor: const ui.Color(0xFF94A3B8),
        borderRadius: 5,
        vPad: 5,
      );
      final footerBar = await _paintBoxText(
        'অফিশিয়াল ফলাফল বিবরণী  •  প্রস্তুতির তারিখ: $dateStr',
        width: 794,
        fontSize: 8.5,
        isBold: true,
        align: ui.TextAlign.right,
        textColor: const ui.Color(0xFF475569),
        vPad: 2,
      );

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(14),
          build: (context) => [
            pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.teal800, width: 1.5),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              padding: const pw.EdgeInsets.all(10),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  topRibbon,
                  pw.SizedBox(height: 5),
                  schoolBanner,
                  pw.SizedBox(height: 5),
                  subTitleBadge,
                  pw.SizedBox(height: 7),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [sum1, sum2, sum3, sum4],
                  ),
                  pw.SizedBox(height: 9),
                  pw.Table(
                    border: pw.TableBorder.all(
                        color: PdfColors.teal700, width: 0.75),
                    columnWidths: {
                      for (int i = 0; i < colWidths.length; i++)
                        i: pw.FixedColumnWidth(colWidths[i]),
                    },
                    children: [
                      pw.TableRow(children: headerWidgets),
                      ...bodyRows,
                    ],
                  ),
                  pw.SizedBox(height: 24),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [sigTeacher, sigHead],
                  ),
                  pw.SizedBox(height: 6),
                  footerBar,
                ],
              ),
            ),
          ],
        ),
      );
    }

    return doc.save();
  }

  Future<void> _downloadAndOpenPdf() async {
    if (_latestStudents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$_selectedClass-তে PDF তৈরির মতো কোনো ডাটা নেই।'),
        ),
      );
      return;
    }

    setState(() => _isGeneratingPdf = true);
    try {
      final bytes = await _buildPdfBytes();

      Directory? dir;
      if (Platform.isAndroid) {
        dir = await getExternalStorageDirectory() ??
            await getApplicationDocumentsDirectory();
      } else {
        dir = await getApplicationDocumentsDirectory();
      }

      final safeSchool =
          _schoolName.replaceAll(RegExp(r'[^\w\u0980-\u09ff]+'), '_');
      final safeClass =
          _selectedClass.replaceAll(RegExp(r'[^\w\u0980-\u09ff]+'), '_');
      final typeLabel = _selectedIndex == 1 ? 'Result' : 'Students';
      final fileName = '${safeSchool}_${safeClass}_$typeLabel.pdf';

      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF তৈরি হয়েছে: $fileName')),
      );

      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ফাইল ওপেন করা যায়নি: ${result.message}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF ডাউনলোডে সমস্যা হয়েছে: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGeneratingPdf = false);
      }
    }
  }

  List<StudentRecord> _sortByRoll(List<StudentRecord> list) {
    final sorted = List<StudentRecord>.from(list);
    sorted.sort((a, b) {
      final rollA = int.tryParse(a.roll) ?? 999999;
      final rollB = int.tryParse(b.roll) ?? 999999;
      return rollA.compareTo(rollB);
    });
    return sorted;
  }

  List<StudentRecord> _sortMeritList(List<StudentRecord> list) {
    final sorted = List<StudentRecord>.from(list);
    sorted.sort((a, b) {
      final failA = a.failCountForClass(_selectedClass);
      final failB = b.failCountForClass(_selectedClass);
      if (failA != failB) {
        return failA.compareTo(failB);
      }
      final totalA = a.totalMarksForClass(_selectedClass);
      final totalB = b.totalMarksForClass(_selectedClass);
      if (totalB != totalA) {
        return totalB.compareTo(totalA);
      }
      final rollA = int.tryParse(a.roll) ?? 999999;
      final rollB = int.tryParse(b.roll) ?? 999999;
      return rollA.compareTo(rollB);
    });
    return sorted;
  }

  Widget _buildMarkCell(int mark) {
    final bool isFail = mark < 35;
    return Text(
      '$mark',
      style: TextStyle(
        color: isFail ? Colors.red : Colors.black87,
        fontWeight: isFail ? FontWeight.bold : FontWeight.normal,
        fontSize: 15,
      ),
    );
  }

  void _openSchoolSettingsDialog() {
    final schoolCtrl = TextEditingController(text: _schoolName);
    final examCtrl = TextEditingController(text: _examName);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('স্কুল ও পরীক্ষার তথ্য সেট করুন'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: schoolCtrl,
              decoration: const InputDecoration(labelText: 'স্কুলের নাম'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: examCtrl,
              decoration: const InputDecoration(labelText: 'পরীক্ষার নাম ও সাল'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('বাতিল'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newSchool = schoolCtrl.text.trim();
              final newExam = examCtrl.text.trim().isEmpty
                  ? _examName
                  : examCtrl.text.trim();
              if (newSchool.isEmpty) return;

              await _saveSchoolAndLinkUser(
                schoolName: newSchool,
                examName: newExam,
                existingDocId: _schoolDocId,
              );
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('সংরক্ষণ ও লিংক করুন'),
          ),
        ],
      ),
    );
  }

  void _openStudentDataDialog({StudentRecord? existingStudent}) {
    final col = _studentsCollection;
    if (col == null) return;

    final isJunior = isJuniorPrimaryClass(_selectedClass);
    final rollCtrl = TextEditingController(text: existingStudent?.roll ?? '');
    final nameCtrl = TextEditingController(text: existingStudent?.name ?? '');
    final birthRegCtrl =
        TextEditingController(text: existingStudent?.birthRegNo ?? '');
    final dobCtrl =
        TextEditingController(text: existingStudent?.dateOfBirth ?? '');
    final fatherCtrl =
        TextEditingController(text: existingStudent?.fatherName ?? '');
    final fatherNidCtrl =
        TextEditingController(text: existingStudent?.fatherNid ?? '');
    final motherCtrl =
        TextEditingController(text: existingStudent?.motherName ?? '');
    final motherNidCtrl =
        TextEditingController(text: existingStudent?.motherNid ?? '');
    final motherBkashNagadCtrl =
        TextEditingController(text: existingStudent?.motherBkashNagad ?? '');
    final phoneCtrl = TextEditingController(text: existingStudent?.phone ?? '');
    final prevSchoolCtrl =
        TextEditingController(text: existingStudent?.previousSchool ?? '');
    final addressCtrl =
        TextEditingController(text: existingStudent?.address ?? '');
    String selectedGender = existingStudent?.gender ?? 'ছেলে';
    String selectedReligion =
        existingStudent?.religionSubject ?? kReligionSubjects.first;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existingStudent == null
              ? '$_selectedClass - শিক্ষার্থীর তথ্য যোগ'
              : 'শিক্ষার্থীর তথ্য সংশোধন'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _textField(rollCtrl, 'রোল নম্বর', isNumber: true),
                _textField(nameCtrl, 'শিক্ষার্থীর পূর্ণ নাম'),
                _textField(birthRegCtrl, 'শিক্ষার্থীর জন্ম নিবন্ধন নম্বর',
                    isNumber: true),
                _textField(dobCtrl, 'জন্ম তারিখ (dd/mm/yyyy)'),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedGender,
                  decoration: const InputDecoration(labelText: 'লিঙ্গ'),
                  items: const [
                    DropdownMenuItem(value: 'ছেলে', child: Text('ছেলে')),
                    DropdownMenuItem(value: 'মেয়ে', child: Text('মেয়ে')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedGender = val);
                    }
                  },
                ),
                _textField(fatherCtrl, 'পিতার নাম'),
                _textField(fatherNidCtrl, 'পিতার এনআইডি নম্বর', isNumber: true),
                _textField(motherCtrl, 'মাতার নাম'),
                _textField(motherNidCtrl, 'মাতার এনআইডি নম্বর', isNumber: true),
                _textField(motherBkashNagadCtrl, 'মাতার বিকাশ / নগদ নম্বর',
                    isNumber: true),
                _textField(phoneCtrl, 'অভিভাবকের মোবাইল নম্বর', isNumber: true),
                if (!isJunior) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'ধর্মীয় বিষয় নির্বাচন (একটি সিলেক্ট করলে বাকিগুলো অমিট হবে):',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  ...kReligionSubjects.map(
                    (subj) => CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(subj, style: const TextStyle(fontSize: 13)),
                      value: selectedReligion == subj,
                      onChanged: (checked) {
                        if (checked == true) {
                          setDialogState(() => selectedReligion = subj);
                        }
                      },
                    ),
                  ),
                ],
                _textField(prevSchoolCtrl, 'পূর্ববর্তী বিদ্যালয় (যদি থাকে)'),
                _textField(addressCtrl, 'বর্তমান ঠিকানা'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('বাতিল'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final b = existingStudent?.bangla ?? 0;
                final e = existingStudent?.english ?? 0;
                final m = existingStudent?.math ?? 0;
                final sc = existingStudent?.science ?? 0;
                final bg = existingStudent?.bgs ?? 0;
                final rm = existingStudent?.religionMarks ?? 0;
                final a = existingStudent?.arts ?? 0;
                final comb = existingStudent?.combinedPrimaryMarks ?? 0;

                final total = isJunior
                    ? (b + e + m + comb)
                    : (b + e + m + sc + bg + rm + a);

                int fails = 0;
                if (isJunior) {
                  if (b < 35) fails++;
                  if (e < 35) fails++;
                  if (m < 35) fails++;
                  if (comb < 35) fails++;
                } else {
                  if (b < 35) fails++;
                  if (e < 35) fails++;
                  if (m < 35) fails++;
                  if (sc < 35) fails++;
                  if (bg < 35) fails++;
                  if (rm < 35) fails++;
                  if (a < 35) fails++;
                }

                final dataMap = {
                  'roll': rollCtrl.text.trim(),
                  'name': nameCtrl.text.trim(),
                  'birthRegNo': birthRegCtrl.text.trim(),
                  'dateOfBirth': dobCtrl.text.trim(),
                  'gender': selectedGender,
                  'fatherName': fatherCtrl.text.trim(),
                  'fatherNid': fatherNidCtrl.text.trim(),
                  'motherName': motherCtrl.text.trim(),
                  'motherNid': motherNidCtrl.text.trim(),
                  'motherBkashNagad': motherBkashNagadCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                  'religionSubject': selectedReligion,
                  'previousSchool': prevSchoolCtrl.text.trim(),
                  'address': addressCtrl.text.trim(),
                  'bangla': b,
                  'english': e,
                  'math': m,
                  'science': sc,
                  'bgs': bg,
                  'religionMarks': rm,
                  'arts': a,
                  'combinedPrimaryMarks': comb,
                  'totalMarks': total,
                  'failCount': fails,
                  'updatedAt': FieldValue.serverTimestamp(),
                };
                if (existingStudent == null) {
                  await col.add(dataMap);
                } else {
                  await col.doc(existingStudent.id).update(dataMap);
                }
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('ফায়ারবেসে সেভ'),
            ),
          ],
        ),
      ),
    );
  }

  void _openMarksDialog(StudentRecord student) {
    final col = _studentsCollection;
    if (col == null) return;

    final isJunior = isJuniorPrimaryClass(_selectedClass);
    final banglaCtrl = TextEditingController(text: '${student.bangla}');
    final englishCtrl = TextEditingController(text: '${student.english}');
    final mathCtrl = TextEditingController(text: '${student.math}');
    final combinedCtrl =
        TextEditingController(text: '${student.combinedPrimaryMarks}');

    final scienceCtrl = TextEditingController(text: '${student.science}');
    final bgsCtrl = TextEditingController(text: '${student.bgs}');
    final religionCtrl = TextEditingController(text: '${student.religionMarks}');
    final artsCtrl = TextEditingController(text: '${student.arts}');
    String selectedReligion = student.religionSubject;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('${student.name} - নম্বর এন্ট্রি ($_selectedClass)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _textField(banglaCtrl, 'বাংলা', isNumber: true),
                _textField(englishCtrl, 'ইংরেজি', isNumber: true),
                _textField(
                  mathCtrl,
                  isJunior ? 'প্রাথমিক গণিত' : 'গণিত',
                  isNumber: true,
                ),
                if (isJunior) ...[
                  const SizedBox(height: 8),
                  _textField(
                    combinedCtrl,
                    '$kCombinedPrimarySubjectLabel (১০০ নম্বর)',
                    isNumber: true,
                  ),
                ] else ...[
                  _textField(scienceCtrl, 'প্রাথমিক বিজ্ঞান', isNumber: true),
                  _textField(bgsCtrl, 'বাংলাদেশ ও বিশ্ব পরিচয়', isNumber: true),
                  const SizedBox(height: 10),
                  const Text(
                    'ধর্মীয় বিষয় (একটি সিলেক্ট করলে বাকিগুলো অমিট হবে):',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  ...kReligionSubjects.map(
                    (subj) => CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(subj, style: const TextStyle(fontSize: 13)),
                      value: selectedReligion == subj,
                      onChanged: (checked) {
                        if (checked == true) {
                          setDialogState(() => selectedReligion = subj);
                        }
                      },
                    ),
                  ),
                  _textField(
                    religionCtrl,
                    '$selectedReligion - নম্বর',
                    isNumber: true,
                  ),
                  _textField(artsCtrl, 'চারু ও কারুকলা', isNumber: true),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('বাতিল'),
            ),
            ElevatedButton(
              onPressed: () async {
                final b = int.tryParse(banglaCtrl.text) ?? 0;
                final e = int.tryParse(englishCtrl.text) ?? 0;
                final m = int.tryParse(mathCtrl.text) ?? 0;

                if (isJunior) {
                  final comb = int.tryParse(combinedCtrl.text) ?? 0;
                  int fails = 0;
                  if (b < 35) fails++;
                  if (e < 35) fails++;
                  if (m < 35) fails++;
                  if (comb < 35) fails++;
                  final total = b + e + m + comb;

                  await col.doc(student.id).update({
                    'bangla': b,
                    'english': e,
                    'math': m,
                    'combinedPrimaryMarks': comb,
                    'totalMarks': total,
                    'failCount': fails,
                    'updatedAt': FieldValue.serverTimestamp(),
                  });
                } else {
                  final sc = int.tryParse(scienceCtrl.text) ?? 0;
                  final bg = int.tryParse(bgsCtrl.text) ?? 0;
                  final relMark = int.tryParse(religionCtrl.text) ?? 0;
                  final a = int.tryParse(artsCtrl.text) ?? 0;

                  int fails = 0;
                  if (b < 35) fails++;
                  if (e < 35) fails++;
                  if (m < 35) fails++;
                  if (sc < 35) fails++;
                  if (bg < 35) fails++;
                  if (relMark < 35) fails++;
                  if (a < 35) fails++;

                  final total = b + e + m + sc + bg + relMark + a;

                  await col.doc(student.id).update({
                    'religionSubject': selectedReligion,
                    'bangla': b,
                    'english': e,
                    'math': m,
                    'science': sc,
                    'bgs': bg,
                    'religionMarks': relMark,
                    'arts': a,
                    'totalMarks': total,
                    'failCount': fails,
                    'updatedAt': FieldValue.serverTimestamp(),
                  });
                }

                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('নম্বর সেভ'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _textField(TextEditingController ctrl, String label,
      {bool isNumber = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(labelText: label),
    );
  }

  Future<void> _deleteStudent(String docId) async {
    final col = _studentsCollection;
    if (col == null) return;
    await col.doc(docId).delete();
  }

  Widget _buildStudentDataTab(List<StudentRecord> students) {
    final sortedStudents = _sortByRoll(students);
    if (sortedStudents.isEmpty) {
      return Center(
        child: Text(
          '$_selectedClass-তে কোনো শিক্ষার্থীর ডাটা নেই',
          style: const TextStyle(fontSize: 15, color: Colors.grey),
        ),
      );
    }

    final isJunior = isJuniorPrimaryClass(_selectedClass);

    return ListView.builder(
      padding: const EdgeInsets.all(10),
      itemCount: sortedStudents.length,
      itemBuilder: (context, index) {
        final s = sortedStudents[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              child: Text(s.roll.isEmpty ? '${index + 1}' : s.roll),
            ),
            title: Text(
              s.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (s.birthRegNo.isNotEmpty)
                  Text('জন্ম নিবন্ধন: ${s.birthRegNo}'),
                if (s.dateOfBirth.isNotEmpty || s.gender.isNotEmpty)
                  Text(
                      'লিঙ্গ: ${s.gender}${s.dateOfBirth.isNotEmpty ? ' | জন্ম তারিখ: ${s.dateOfBirth}' : ''}'),
                if (s.fatherName.isNotEmpty) Text('পিতা: ${s.fatherName}'),
                if (s.fatherNid.isNotEmpty) Text('পিতার এনআইডি: ${s.fatherNid}'),
                if (s.motherName.isNotEmpty) Text('মাতা: ${s.motherName}'),
                if (s.motherNid.isNotEmpty) Text('মাতার এনআইডি: ${s.motherNid}'),
                if (s.motherBkashNagad.isNotEmpty)
                  Text('মাতার বিকাশ/নগদ: ${s.motherBkashNagad}'),
                if (s.phone.isNotEmpty) Text('মোবাইল: ${s.phone}'),
                if (!isJunior) Text('বিষয়: ${s.religionSubject}'),
                if (s.previousSchool.isNotEmpty)
                  Text('পূর্ববর্তী বিদ্যালয়: ${s.previousSchool}'),
                if (s.address.isNotEmpty) Text('ঠিকানা: ${s.address}'),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: () => _openStudentDataDialog(existingStudent: s),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _deleteStudent(s.id),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMeritTab(List<StudentRecord> students) {
    final meritList = _sortMeritList(students);
    if (meritList.isEmpty) {
      return Center(
        child: Text(
          '$_selectedClass-তে কোনো রেজাল্ট ডাটা নেই',
          style: const TextStyle(fontSize: 15, color: Colors.grey),
        ),
      );
    }

    final isJunior = isJuniorPrimaryClass(_selectedClass);

    final columns = isJunior
        ? const [
            DataColumn(
                label: Text('মেধাক্রম',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label:
                    Text('রোল', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('ছাত্র/ছাত্রীর নাম',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('বাংলা')),
            DataColumn(label: Text('ইংরেজি')),
            DataColumn(label: Text('প্রাথমিক গণিত')),
            DataColumn(
                label: Text(
              'চারু, ধর্ম ও পরিবেশ পরিচিতি (১০০)',
              style: TextStyle(fontWeight: FontWeight.bold),
            )),
            DataColumn(
                label:
                    Text('মোট', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('অবস্থা',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('নম্বর')),
          ]
        : const [
            DataColumn(
                label: Text('মেধাক্রম',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label:
                    Text('রোল', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('ছাত্র/ছাত্রীর নাম',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('বাংলা')),
            DataColumn(label: Text('ইংরেজি')),
            DataColumn(label: Text('গণিত')),
            DataColumn(label: Text('প্রাথমিক বিজ্ঞান')),
            DataColumn(label: Text('বাংলাদেশ ও বিশ্ব পরিচয়')),
            DataColumn(label: Text('ধর্ম ও নৈতিক শিক্ষা')),
            DataColumn(label: Text('চারু ও কারুকলা')),
            DataColumn(
                label:
                    Text('মোট', style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('অবস্থা',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(label: Text('নম্বর')),
          ];

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(Colors.teal.shade100),
          border: TableBorder.all(color: Colors.grey.shade300),
          columns: columns,
          rows: List.generate(meritList.length, (index) {
            final s = meritList[index];
            final failCount = s.failCountForClass(_selectedClass);
            final totalMarks = s.totalMarksForClass(_selectedClass);
            final isAllPass = failCount == 0;

            final cells = isJunior
                ? [
                    DataCell(Text('${index + 1}',
                        style: const TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text(s.roll)),
                    DataCell(Text(s.name,
                        style: const TextStyle(fontWeight: FontWeight.w600))),
                    DataCell(_buildMarkCell(s.bangla)),
                    DataCell(_buildMarkCell(s.english)),
                    DataCell(_buildMarkCell(s.math)),
                    DataCell(_buildMarkCell(s.combinedPrimaryMarks)),
                    DataCell(Text(
                      '$totalMarks',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    )),
                    DataCell(
                      Text(
                        isAllPass ? 'পাস' : '$failCount বিষয়ে ফেল',
                        style: TextStyle(
                          color: isAllPass ? Colors.green.shade700 : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    DataCell(
                      IconButton(
                        icon: const Icon(Icons.grade, color: Colors.teal),
                        onPressed: () => _openMarksDialog(s),
                      ),
                    ),
                  ]
                : [
                    DataCell(Text('${index + 1}',
                        style: const TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text(s.roll)),
                    DataCell(Text(s.name,
                        style: const TextStyle(fontWeight: FontWeight.w600))),
                    DataCell(_buildMarkCell(s.bangla)),
                    DataCell(_buildMarkCell(s.english)),
                    DataCell(_buildMarkCell(s.math)),
                    DataCell(_buildMarkCell(s.science)),
                    DataCell(_buildMarkCell(s.bgs)),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildMarkCell(s.religionMarks),
                          const SizedBox(width: 6),
                          Text(
                            '(${s.religionSubject.split(' ').first})',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    DataCell(_buildMarkCell(s.arts)),
                    DataCell(Text(
                      '$totalMarks',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    )),
                    DataCell(
                      Text(
                        isAllPass ? 'পাস' : '$failCount বিষয়ে ফেল',
                        style: TextStyle(
                          color: isAllPass ? Colors.green.shade700 : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    DataCell(
                      IconButton(
                        icon: const Icon(Icons.grade, color: Colors.teal),
                        onPressed: () => _openMarksDialog(s),
                      ),
                    ),
                  ];

            return DataRow(
              color: WidgetStateProperty.all(
                isAllPass ? Colors.white : Colors.red.shade50.withOpacity(0.4),
              ),
              cells: cells,
            );
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingSchool) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_schoolDocId == null || _schoolDocId!.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('স্কুল প্রোফাইল সেটআপ'),
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'লগআউট',
              onPressed: () => FirebaseAuth.instance.signOut(),
            ),
          ],
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.school, size: 56, color: Colors.teal),
                const SizedBox(height: 12),
                const Text(
                  'আপনার অ্যাকাউন্টের সাথে এখনো কোনো স্কুল যুক্ত নেই। একবার স্কুল সেট করলে পরের লগইনে অটোমেটিক চলে আসবে।',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: _openSchoolSettingsDialog,
                  icon: const Icon(Icons.add_business),
                  label: const Text('স্কুল যুক্ত করুন'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final studentsCol = _studentsCollection!;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_schoolName, style: const TextStyle(fontSize: 17)),
            Text(_examName, style: const TextStyle(fontSize: 12)),
          ],
        ),
        backgroundColor: Colors.teal,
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
            tooltip: 'PDF ডাউনলোড / ওপেন',
            onPressed: _isGeneratingPdf ? null : _downloadAndOpenPdf,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _openSchoolSettingsDialog,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'লগআউট',
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.teal.shade50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'শ্রেণি নির্বাচন:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                DropdownButton<String>(
                  value: _selectedClass,
                  items: _classes
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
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
          Expanded(
            child: StreamBuilder(
              stream: studentsCol.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('ডাটা সিংক সমস্যা: ${snapshot.error}'),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];
                final students = docs
                    .map((doc) => StudentRecord.fromDoc(doc as DocumentSnapshot))
                    .toList();
                _latestStudents = students;

                return _selectedIndex == 0
                    ? _buildStudentDataTab(students)
                    : _buildMeritTab(students);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: _isGeneratingPdf ? null : _downloadAndOpenPdf,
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
                label: Text(
                  _selectedIndex == 1
                      ? 'রেজাল্ট ও মেধা ডাউনলোড (PDF)'
                      : 'শিক্ষার্থী তালিকা ডাউনলোড (PDF)',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.teal.shade800,
                  side: BorderSide(color: Colors.teal.shade700, width: 1.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: () {
                  if (_schoolDocId == null || _schoolDocId!.isEmpty) return;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdmissionFormScreen(
                        schoolDocId: _schoolDocId!,
                        schoolName: _schoolName,
                        examName: _examName,
                        initialClass: _selectedClass,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text(
                  'নতুন শিক্ষার্থী ভর্তি ফর্ম',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () => _openStudentDataDialog(),
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.person_add),
              label: const Text('শিক্ষার্থী যোগ'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.people),
            label: 'শিক্ষার্থী ডাটা',
          ),
          NavigationDestination(
            icon: Icon(Icons.leaderboard),
            label: 'রেজাল্ট ও মেধা',
          ),
        ],
      ),
    );
  }
}
