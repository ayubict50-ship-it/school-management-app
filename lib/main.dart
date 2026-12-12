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
  String fatherName;
  String motherName;
  String phone;
  String dateOfBirth;
  String gender;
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
    required this.fatherName,
    required this.motherName,
    required this.phone,
    required this.dateOfBirth,
    required this.gender,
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
      fatherName: (data['fatherName'] ?? '').toString(),
      motherName: (data['motherName'] ?? '').toString(),
      phone: (data['phone'] ?? '').toString(),
      dateOfBirth: (data['dateOfBirth'] ?? '').toString(),
      gender: (data['gender'] ?? 'ছেলে').toString(),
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

  /// বক্স পেইন্টিং হেল্পার: Flutter Canvas দিয়ে বাংলা লেখা এঁকে হাই-রেজোলিউশন PDF বক্স তৈরি করে
  Future<pw.Widget> _paintBoxText(
    String text, {
    required double width,
    double fontSize = 9.5,
    bool isBold = false,
    ui.TextAlign align = ui.TextAlign.center,
    ui.Color textColor = const ui.Color(0xFF111111),
  }) async {
    final safeText = text.trim().isEmpty ? ' ' : text;
    const double scale = 3.0; // ৩ গুণ রেজোলিউশন যাতে প্রিন্টে লেখা একদম ঝকঝকে থাকে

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
    paragraph.layout(ui.ParagraphConstraints(width: width));

    final double height = paragraph.height < (fontSize + 4)
        ? (fontSize + 4)
        : paragraph.height;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.scale(scale, scale);
    canvas.drawParagraph(paragraph, ui.Offset.zero);

    final picture = recorder.endRecording();
    final int imgW = (width * scale).ceil().clamp(1, 4096);
    final int imgH = (height * scale).ceil().clamp(1, 4096);

    final ui.Image image = await picture.toImage(imgW, imgH);
    final ByteData? byteData =
        await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();

    final Uint8List pngBytes = byteData!.buffer.asUint8List();
    return pw.Image(
      pw.MemoryImage(pngBytes),
      width: width,
      height: height,
      fit: pw.BoxFit.contain,
    );
  }

  Future<Uint8List> _buildPdfBytes() async {
    final isResultTab = _selectedIndex == 1;
    final isJunior = isJuniorPrimaryClass(_selectedClass);
    final doc = pw.Document();

    if (!isResultTab) {
      // A4 Portrait (595 pt width - 32 pt margin = 563 pt usable)
      final list = _sortByRoll(_latestStudents);
      final headers = [
        'রোল',
        'শিক্ষার্থীর নাম',
        'পিতার নাম',
        'মাতার নাম',
        'লিঙ্গ',
        'মোবাইল',
      ];
      const colWidths = [34.0, 132.0, 125.0, 125.0, 44.0, 80.0];

      final titleImg = await _paintBoxText(
        _schoolName,
        width: 540,
        fontSize: 16,
        isBold: true,
        align: ui.TextAlign.center,
      );
      final subTitleImg = await _paintBoxText(
        'শিক্ষার্থী তালিকা - $_selectedClass ($_examName)',
        width: 540,
        fontSize: 11.5,
        isBold: false,
        align: ui.TextAlign.center,
      );

      final headerWidgets = <pw.Widget>[];
      for (int i = 0; i < headers.length; i++) {
        headerWidgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 5),
            child: await _paintBoxText(
              headers[i],
              width: colWidths[i] - 6,
              fontSize: 9.5,
              isBold: true,
              align: ui.TextAlign.center,
            ),
          ),
        );
      }

      final bodyRows = <pw.TableRow>[];
      for (final s in list) {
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
          cells.add(
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
              child: await _paintBoxText(
                values[c],
                width: colWidths[c] - 6,
                fontSize: 9,
                align: isLeft ? ui.TextAlign.left : ui.TextAlign.center,
              ),
            ),
          );
        }
        bodyRows.add(pw.TableRow(children: cells));
      }

      final sigClassImg = await _paintBoxText(
        'শ্রেণি শিক্ষকের স্বাক্ষর',
        width: 130,
        fontSize: 9.5,
        align: ui.TextAlign.center,
      );
      final sigHeadImg = await _paintBoxText(
        'প্রধান শিক্ষকের স্বাক্ষর',
        width: 130,
        fontSize: 9.5,
        align: ui.TextAlign.center,
      );

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(16),
          build: (context) => [
            pw.Center(
              child: pw.Column(
                children: [
                  titleImg,
                  pw.SizedBox(height: 2),
                  subTitleImg,
                ],
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey700, width: 0.7),
              columnWidths: {
                for (int i = 0; i < colWidths.length; i++)
                  i: pw.FixedColumnWidth(colWidths[i]),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.teal100),
                  children: headerWidgets,
                ),
                ...bodyRows,
              ],
            ),
            pw.SizedBox(height: 28),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Container(
                  width: 130,
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      top: pw.BorderSide(color: PdfColors.grey700, width: 0.7),
                    ),
                  ),
                  padding: const pw.EdgeInsets.only(top: 4),
                  child: sigClassImg,
                ),
                pw.Container(
                  width: 130,
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      top: pw.BorderSide(color: PdfColors.grey700, width: 0.7),
                    ),
                  ),
                  padding: const pw.EdgeInsets.only(top: 4),
                  child: sigHeadImg,
                ),
              ],
            ),
          ],
        ),
      );
    } else {
      // A4 Landscape (842 pt width - 28 pt margin = 814 pt usable)
      final list = _sortMeritList(_latestStudents);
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
          ? [42.0, 42.0, 210.0, 62.0, 62.0, 78.0, 140.0, 62.0, 88.0]
          : [38.0, 38.0, 180.0, 52.0, 54.0, 52.0, 54.0, 54.0, 50.0, 50.0, 58.0, 84.0];

      final titleImg = await _paintBoxText(
        _schoolName,
        width: 780,
        fontSize: 16,
        isBold: true,
        align: ui.TextAlign.center,
      );
      final subTitleImg = await _paintBoxText(
        'ফলাফল ও মেধাতালিকা - $_selectedClass ($_examName)',
        width: 780,
        fontSize: 11.5,
        isBold: false,
        align: ui.TextAlign.center,
      );

      final headerWidgets = <pw.Widget>[];
      for (int i = 0; i < headers.length; i++) {
        headerWidgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            child: await _paintBoxText(
              headers[i],
              width: colWidths[i] - 4,
              fontSize: 8.8,
              isBold: true,
              align: ui.TextAlign.center,
            ),
          ),
        );
      }

      final bodyRows = <pw.TableRow>[];
      for (int index = 0; index < list.length; index++) {
        final s = list[index];
        final fails = s.failCountForClass(_selectedClass);
        final total = s.totalMarksForClass(_selectedClass);
        final status = fails == 0 ? 'পাস' : '$fails ফেল';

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
                status,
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
                status,
              ];

        final cells = <pw.Widget>[];
        for (int c = 0; c < values.length; c++) {
          final isLeft = c == 2;
          final isBoldCol = c == 0 || c == values.length - 2;
          final isFailCell = (c == values.length - 1 && fails > 0);

          cells.add(
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 2, vertical: 3.5),
              child: await _paintBoxText(
                values[c],
                width: colWidths[c] - 4,
                fontSize: 8.8,
                isBold: isBoldCol || isFailCell,
                align: isLeft ? ui.TextAlign.left : ui.TextAlign.center,
                textColor: isFailCell
                    ? const ui.Color(0xFFC62828)
                    : const ui.Color(0xFF111111),
              ),
            ),
          );
        }
        bodyRows.add(pw.TableRow(children: cells));
      }

      final sigClassImg = await _paintBoxText(
        'শ্রেণি শিক্ষকের স্বাক্ষর',
        width: 140,
        fontSize: 9.5,
        align: ui.TextAlign.center,
      );
      final sigHeadImg = await _paintBoxText(
        'প্রধান শিক্ষকের স্বাক্ষর',
        width: 140,
        fontSize: 9.5,
        align: ui.TextAlign.center,
      );

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(14),
          build: (context) => [
            pw.Center(
              child: pw.Column(
                children: [
                  titleImg,
                  pw.SizedBox(height: 2),
                  subTitleImg,
                ],
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey700, width: 0.7),
              columnWidths: {
                for (int i = 0; i < colWidths.length; i++)
                  i: pw.FixedColumnWidth(colWidths[i]),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.teal100),
                  children: headerWidgets,
                ),
                ...bodyRows,
              ],
            ),
            pw.SizedBox(height: 24),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Container(
                  width: 140,
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      top: pw.BorderSide(color: PdfColors.grey700, width: 0.7),
                    ),
                  ),
                  padding: const pw.EdgeInsets.only(top: 4),
                  child: sigClassImg,
                ),
                pw.Container(
                  width: 140,
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      top: pw.BorderSide(color: PdfColors.grey700, width: 0.7),
                    ),
                  ),
                  padding: const pw.EdgeInsets.only(top: 4),
                  child: sigHeadImg,
                ),
              ],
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
    final fatherCtrl =
        TextEditingController(text: existingStudent?.fatherName ?? '');
    final motherCtrl =
        TextEditingController(text: existingStudent?.motherName ?? '');
    final phoneCtrl = TextEditingController(text: existingStudent?.phone ?? '');
    final dobCtrl =
        TextEditingController(text: existingStudent?.dateOfBirth ?? '');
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
                _textField(nameCtrl, 'ছাত্র/ছাত্রীর নাম'),
                _textField(fatherCtrl, 'পিতার নাম'),
                _textField(motherCtrl, 'মাতার নাম'),
                _textField(phoneCtrl, 'অভিভাবকের মোবাইল নম্বর', isNumber: true),
                _textField(dobCtrl, 'জন্মতারিখ'),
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
                _textField(addressCtrl, 'ঠিকানা'),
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
                  'fatherName': fatherCtrl.text.trim(),
                  'motherName': motherCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                  'dateOfBirth': dobCtrl.text.trim(),
                  'gender': selectedGender,
                  'address': addressCtrl.text.trim(),
                  'religionSubject': selectedReligion,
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
                if (!isJunior) Text('বিষয়: ${s.religionSubject}'),
                if (s.fatherName.isNotEmpty) Text('পিতা: ${s.fatherName}'),
                if (s.motherName.isNotEmpty) Text('মাতা: ${s.motherName}'),
                if (s.phone.isNotEmpty) Text('মোবাইল: ${s.phone}'),
                if (s.dateOfBirth.isNotEmpty || s.gender.isNotEmpty)
                  Text(
                      'লিঙ্গ: ${s.gender}${s.dateOfBirth.isNotEmpty ? ' | জন্ম: ${s.dateOfBirth}' : ''}'),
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
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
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
