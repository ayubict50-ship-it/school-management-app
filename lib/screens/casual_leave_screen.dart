import 'package:flutter/material.dart';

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
  String _sealColorHex = '0F4C5C';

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

  Color _getSealColor() {
    switch (_sealColorHex) {
      case '1B4332':
        return const Color(0xFF1B4332);
      case '7F1D1D':
        return const Color(0xFF7F1D1D);
      default:
        return const Color(0xFF0F4C5C);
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('নৈমিত্তিক ছুটি ও সিল'),
        backgroundColor: const Color(0xFF0F4C5C),
        foregroundColor: Colors.white,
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
                validator: (value) =>
                    (value == null || value.trim().isEmpty) ? 'প্রতিষ্ঠানের নাম দিন' : null,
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
                validator: (value) =>
                    (value == null || value.trim().isEmpty) ? 'শিক্ষকের নাম দিন' : null,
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
                      label: Text('শুরু: ${_formatDate(_startDate)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(isStart: false),
                      icon: const Icon(Icons.event),
                      label: Text('শেষ: ${_formatDate(_endDate)}'),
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
                value: _sealColorHex,
                decoration: const InputDecoration(
                  labelText: 'সিলের কালি / রং',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: '0F4C5C', child: Text('টিল / নীলচে সবুজ')),
                  DropdownMenuItem(value: '1B4332', child: Text('গাঢ় সবুজ')),
                  DropdownMenuItem(value: '7F1D1D', child: Text('গাঢ় লাল / মেরুন')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _sealColorHex = val);
                  }
                },
              ),
              const SizedBox(height: 20),
              const Text(
                'আবেদন ও সিল প্রিভিউ',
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
                          _schoolNameController.text.trim(),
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
                          'নৈমিত্তিক ছুটির আবেদন',
                          style: TextStyle(
                            fontSize: 14,
                            decoration: TextDecoration.underline,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'আবেদনকারী: ${_teacherNameController.text.trim().isEmpty ? "................................" : _teacherNameController.text.trim()}',
                      ),
                      Text(
                        'পদবি: ${_designationController.text.trim()}',
                      ),
                      Text(
                        'ছুটির মেয়াদ: ${_formatDate(_startDate)} থেকে ${_formatDate(_endDate)} ($_totalDays দিন)',
                      ),
                      Text(
                        'কারণ: ${_reasonController.text.trim()}',
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 110,
                                height: 1,
                                color: Colors.black54,
                              ),
                              const SizedBox(height: 4),
                              const Text('আবেদনকারীর স্বাক্ষর'),
                            ],
                          ),
                          CasualLeaveSealBox(
                            title: _approverTitleController.text.trim(),
                            schoolName: _schoolNameController.text.trim(),
                            sealColor: sealColor,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('নৈমিত্তিক ছুটির তথ্য ও সিল প্রিভিউ প্রস্তুত আছে।'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('যাচাই ও প্রস্তুত করুন'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CasualLeaveSealBox extends StatelessWidget {
  final String title;
  final String schoolName;
  final Color sealColor;

  const CasualLeaveSealBox({
    super.key,
    required this.title,
    required this.schoolName,
    required this.sealColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 155,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
          const SizedBox(height: 14),
          Divider(height: 1, color: sealColor.withValues(alpha: 0.6)),
          const SizedBox(height: 4),
          Text(
            title.isEmpty ? 'অনুমোদনকারী' : title,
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
    );
  }
}
