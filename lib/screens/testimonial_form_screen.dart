import 'package:flutter/material.dart';
import '../main.dart';
import '../models/testimonial_record.dart';
import '../services/testimonial_pdf_service.dart';

class TestimonialFormScreen extends StatefulWidget {
  final String defaultSchoolName;
  final String defaultClassName;
  final List<StudentRecord> students;

  const TestimonialFormScreen({
    super.key,
    this.defaultSchoolName = 'জামালপুর নগরপাড়া সরকারি প্রাথমিক বিদ্যালয়',
    this.defaultClassName = '৫ম',
    this.students = const [],
  });

  @override
  State<TestimonialFormScreen> createState() => _TestimonialFormScreenState();
}

class _TestimonialFormScreenState extends State<TestimonialFormScreen> {
  static const List<String> _attainmentOptions = [
    'সহায়তা প্রয়োজন',
    'সন্তোষজনক',
    'উত্তম',
    'অতি উত্তম',
  ];

  static const List<String> _classOptions = [
    'প্রাক-প্রাথমিক',
    '১ম',
    '২য়',
    '৩য়',
    '৪র্থ',
    '৫ম',
  ];

  final _serialCtrl = TextEditingController(text: '০১');
  final _schoolCtrl = TextEditingController();
  final _upazilaCtrl = TextEditingController(text: 'কালিগঞ্জ');
  final _districtCtrl = TextEditingController(text: 'গাজীপুর');
  final _dateCtrl = TextEditingController();
  final _studentNameCtrl = TextEditingController();
  final _fatherNameCtrl = TextEditingController();
  final _motherNameCtrl = TextEditingController();
  final _dobDigitsCtrl = TextEditingController();
  final _dobWordsCtrl = TextEditingController();
  final _rollCtrl = TextEditingController();
  final _yearCtrl = TextEditingController(text: '২০২৬');
  final _classTeacherCtrl = TextEditingController();
  final _classTeacherPhoneCtrl = TextEditingController();
  final _headTeacherCtrl = TextEditingController(text: 'মোঃ মুজিবুর রহমান ফকির');
  final _headTeacherPhoneCtrl = TextEditingController();

  String _selectedClass = '৫ম';
  String _selectedAttainment = 'উত্তম';
  bool _showSealAndSignature = false;
  bool _isGenerating = false;
  StudentRecord? _selectedStudent;

  @override
  void initState() {
    super.initState();
    _schoolCtrl.text = widget.defaultSchoolName.trim().isEmpty
        ? 'জামালপুর নগরপাড়া সরকারি প্রাথমিক বিদ্যালয়'
        : widget.defaultSchoolName.trim();
    _selectedClass = _classOptions.contains(widget.defaultClassName)
        ? widget.defaultClassName
        : '৫ম';
    _dateCtrl.text = _formatTodayBn();

    if (widget.students.isNotEmpty) {
      _applyStudent(widget.students.first);
    }
  }

  String _formatTodayBn() {
    final now = DateTime.now();
    final d = now.day.toString().padLeft(2, '0');
    final m = now.month.toString().padLeft(2, '0');
    final y = now.year.toString();
    return _toBnDigits('$d/$m/$y');
  }

  String _toBnDigits(String input) {
    const map = {
      '0': '০',
      '1': '১',
      '2': '২',
      '3': '৩',
      '4': '৪',
      '5': '৫',
      '6': '৬',
      '7': '৭',
      '8': '৮',
      '9': '৯',
    };
    return input.split('').map((ch) => map[ch] ?? ch).join();
  }

  void _applyStudent(StudentRecord student) {
    setState(() {
      _selectedStudent = student;
      _studentNameCtrl.text = student.name;
      _fatherNameCtrl.text = student.fatherName;
      _motherNameCtrl.text = student.motherName;
      _dobDigitsCtrl.text = _toBnDigits(student.dateOfBirth);
      _rollCtrl.text = _toBnDigits(student.roll);
    });
  }

  TestimonialRecord _buildRecord() {
    return TestimonialRecord(
      serialNo: _serialCtrl.text.trim().isEmpty ? '০১' : _serialCtrl.text.trim(),
      schoolName: _schoolCtrl.text.trim().isEmpty
          ? 'জামালপুর নগরপাড়া সরকারি প্রাথমিক বিদ্যালয়'
          : _schoolCtrl.text.trim(),
      upazila: _upazilaCtrl.text.trim().isEmpty ? 'কালিগঞ্জ' : _upazilaCtrl.text.trim(),
      district: _districtCtrl.text.trim().isEmpty ? 'গাজীপুর' : _districtCtrl.text.trim(),
      issueDate: _dateCtrl.text.trim().isEmpty ? _formatTodayBn() : _dateCtrl.text.trim(),
      studentName: _studentNameCtrl.text.trim(),
      fatherName: _fatherNameCtrl.text.trim(),
      motherName: _motherNameCtrl.text.trim(),
      dateOfBirthDigits: _dobDigitsCtrl.text.trim(),
      dateOfBirthWords: _dobWordsCtrl.text.trim(),
      roll: _rollCtrl.text.trim(),
      academicYear: _yearCtrl.text.trim().isEmpty ? '২০২৬' : _yearCtrl.text.trim(),
      className: _selectedClass,
      attainmentLevel: _selectedAttainment,
      classTeacherName: _classTeacherCtrl.text.trim(),
      classTeacherPhone: _classTeacherPhoneCtrl.text.trim(),
      headTeacherName: _headTeacherCtrl.text.trim().isEmpty
          ? 'মোঃ মুজিবুর রহমান ফকির'
          : _headTeacherCtrl.text.trim(),
      headTeacherPhone: _headTeacherPhoneCtrl.text.trim(),
      showSealAndSignature: _showSealAndSignature,
    );
  }

  Future<void> _generatePdf() async {
    if (_studentNameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('আগে শিক্ষার্থীর নাম লিখুন।')),
      );
      return;
    }

    setState(() => _isGenerating = true);
    try {
      await TestimonialPdfService.printOrShare(_buildRecord());
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF তৈরি করতে সমস্যা হয়েছে: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    }
  }

  @override
  void dispose() {
    for (final c in [
      _serialCtrl,
      _schoolCtrl,
      _upazilaCtrl,
      _districtCtrl,
      _dateCtrl,
      _studentNameCtrl,
      _fatherNameCtrl,
      _motherNameCtrl,
      _dobDigitsCtrl,
      _dobWordsCtrl,
      _rollCtrl,
      _yearCtrl,
      _classTeacherCtrl,
      _classTeacherPhoneCtrl,
      _headTeacherCtrl,
      _headTeacherPhoneCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(String label, TextEditingController ctrl, {TextInputType? type}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctrl,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('প্রত্যয়ন পত্র তৈরি'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            color: const Color(0xFFFFF8E1),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ClipOval(
                    child: Image.asset(
                      'assets/images/school_logo.png',
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const CircleAvatar(
                        radius: 26,
                        child: Icon(Icons.school),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _schoolCtrl.text.trim().isEmpty
                              ? 'জামালপুর নগরপাড়া সরকারি প্রাথমিক বিদ্যালয়'
                              : _schoolCtrl.text.trim(),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        const Text(
                          'তথ্য টাইপ করলে অটোমেটিক A4 ল্যান্ডস্কেপ PDF ফরম্যাটে তৈরি হবে',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (widget.students.isNotEmpty) ...[
            DropdownButtonFormField<StudentRecord>(
              value: _selectedStudent,
              decoration: const InputDecoration(
                labelText: 'তালিকা থেকে শিক্ষার্থী বেছে নিন (অটো-ফিল)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: widget.students
                  .map(
                    (s) => DropdownMenuItem(
                      value: s,
                      child: Text('রোল ${s.roll} — ${s.name}'),
                    ),
                  )
                  .toList(),
              onChanged: (s) {
                if (s != null) _applyStudent(s);
              },
            ),
            const SizedBox(height: 12),
          ],
          const Text('শিক্ষার্থীর তথ্য', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _field('সিরিয়াল নং', _serialCtrl)),
              const SizedBox(width: 10),
              Expanded(child: _field('রোল', _rollCtrl)),
            ],
          ),
          _field('শিক্ষার্থীর নাম', _studentNameCtrl),
          Row(
            children: [
              Expanded(child: _field('পিতার নাম', _fatherNameCtrl)),
              const SizedBox(width: 10),
              Expanded(child: _field('মাতার নাম', _motherNameCtrl)),
            ],
          ),
          Row(
            children: [
              Expanded(child: _field('জন্ম তারিখ (সংখ্যা)', _dobDigitsCtrl)),
              const SizedBox(width: 10),
              Expanded(child: _field('শিক্ষাবর্ষ', _yearCtrl)),
            ],
          ),
          _field('জন্ম তারিখ (কথায়)', _dobWordsCtrl),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedClass,
                  decoration: const InputDecoration(
                    labelText: 'শ্রেণি',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: _classOptions
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedClass = v);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedAttainment,
                  decoration: const InputDecoration(
                    labelText: 'অবস্থানগত মান',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: _attainmentOptions
                      .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedAttainment = v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text('বিদ্যালয় ও স্বাক্ষর তথ্য', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          _field('বিদ্যালয়ের নাম', _schoolCtrl),
          Row(
            children: [
              Expanded(child: _field('উপজেলা', _upazilaCtrl)),
              const SizedBox(width: 10),
              Expanded(child: _field('জেলা', _districtCtrl)),
              const SizedBox(width: 10),
              Expanded(child: _field('তারিখ', _dateCtrl)),
            ],
          ),
          Row(
            children: [
              Expanded(child: _field('শ্রেণি শিক্ষকের নাম', _classTeacherCtrl)),
              const SizedBox(width: 10),
              Expanded(child: _field('মোবাইল', _classTeacherPhoneCtrl, type: TextInputType.phone)),
            ],
          ),
          Row(
            children: [
              Expanded(child: _field('প্রধান শিক্ষকের নাম', _headTeacherCtrl)),
              const SizedBox(width: 10),
              Expanded(child: _field('মোবাইল', _headTeacherPhoneCtrl, type: TextInputType.phone)),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('সিল ও স্বাক্ষর চিহ্ন দেখান'),
            subtitle: const Text('অফিসিয়াল প্রিন্টের জন্য বন্ধ রাখলে সই ও সিলের জায়গা ফাঁকা থাকবে'),
            value: _showSealAndSignature,
            onChanged: (v) => setState(() => _showSealAndSignature = v),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isGenerating ? null : _generatePdf,
              icon: _isGenerating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.picture_as_pdf),
              label: Text(_isGenerating ? 'PDF তৈরি হচ্ছে...' : 'প্রত্যয়ন পত্র PDF / প্রিন্ট'),
            ),
          ),
        ],
      ),
    );
  }
}
