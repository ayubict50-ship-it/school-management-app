import '../main.dart';

class TestimonialRecord {
  final String serialNo;
  final String schoolName;
  final String upazila;
  final String district;
  final String issueDate;
  final String studentName;
  final String fatherName;
  final String motherName;
  final String dateOfBirthDigits;
  final String dateOfBirthWords;
  final String roll;
  final String academicYear;
  final String className;
  final String attainmentLevel;
  final String closingLine;
  final String classTeacherName;
  final String classTeacherPhone;
  final String headTeacherName;
  final String headTeacherPhone;
  final bool showSealAndSignature;

  const TestimonialRecord({
    required this.serialNo,
    required this.schoolName,
    this.upazila = 'কালিগঞ্জ',
    this.district = 'গাজীপুর',
    required this.issueDate,
    required this.studentName,
    required this.fatherName,
    required this.motherName,
    required this.dateOfBirthDigits,
    required this.dateOfBirthWords,
    required this.roll,
    this.academicYear = '২০২৬',
    required this.className,
    this.attainmentLevel = 'উত্তম',
    this.closingLine = 'আমি তার উজ্জ্বল ভবিষ্যৎ ও সর্বাঙ্গীন মঙ্গল কামনা করছি।',
    this.classTeacherName = '',
    this.classTeacherPhone = '',
    this.headTeacherName = 'মোঃ মুজিবুর রহমান ফকির',
    this.headTeacherPhone = '',
    this.showSealAndSignature = false,
  });

  factory TestimonialRecord.fromStudent({
    required StudentRecord student,
    required String schoolName,
    required String className,
    required String issueDate,
    String serialNo = '০১',
    String academicYear = '২০২৬',
    String attainmentLevel = 'উত্তম',
    String classTeacherName = '',
    String classTeacherPhone = '',
    String headTeacherName = 'মোঃ মুজিবুর রহমান ফকির',
    String headTeacherPhone = '',
    bool showSealAndSignature = false,
  }) {
    return TestimonialRecord(
      serialNo: serialNo,
      schoolName: schoolName.trim().isEmpty
          ? 'জামালপুর নগরপাড়া সরকারি প্রাথমিক বিদ্যালয়'
          : schoolName.trim(),
      issueDate: issueDate,
      studentName: student.name,
      fatherName: student.fatherName,
      motherName: student.motherName,
      dateOfBirthDigits: student.dateOfBirth,
      dateOfBirthWords: '',
      roll: student.roll,
      academicYear: academicYear,
      className: className,
      attainmentLevel: attainmentLevel,
      classTeacherName: classTeacherName,
      classTeacherPhone: classTeacherPhone,
      headTeacherName: headTeacherName,
      headTeacherPhone: headTeacherPhone,
      showSealAndSignature: showSealAndSignature,
    );
  }

  TestimonialRecord copyWith({
    String? serialNo,
    String? schoolName,
    String? upazila,
    String? district,
    String? issueDate,
    String? studentName,
    String? fatherName,
    String? motherName,
    String? dateOfBirthDigits,
    String? dateOfBirthWords,
    String? roll,
    String? academicYear,
    String? className,
    String? attainmentLevel,
    String? closingLine,
    String? classTeacherName,
    String? classTeacherPhone,
    String? headTeacherName,
    String? headTeacherPhone,
    bool? showSealAndSignature,
  }) {
    return TestimonialRecord(
      serialNo: serialNo ?? this.serialNo,
      schoolName: schoolName ?? this.schoolName,
      upazila: upazila ?? this.upazila,
      district: district ?? this.district,
      issueDate: issueDate ?? this.issueDate,
      studentName: studentName ?? this.studentName,
      fatherName: fatherName ?? this.fatherName,
      motherName: motherName ?? this.motherName,
      dateOfBirthDigits: dateOfBirthDigits ?? this.dateOfBirthDigits,
      dateOfBirthWords: dateOfBirthWords ?? this.dateOfBirthWords,
      roll: roll ?? this.roll,
      academicYear: academicYear ?? this.academicYear,
      className: className ?? this.className,
      attainmentLevel: attainmentLevel ?? this.attainmentLevel,
      closingLine: closingLine ?? this.closingLine,
      classTeacherName: classTeacherName ?? this.classTeacherName,
      classTeacherPhone: classTeacherPhone ?? this.classTeacherPhone,
      headTeacherName: headTeacherName ?? this.headTeacherName,
      headTeacherPhone: headTeacherPhone ?? this.headTeacherPhone,
      showSealAndSignature: showSealAndSignature ?? this.showSealAndSignature,
    );
  }
}
