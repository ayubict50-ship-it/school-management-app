import 'package:flutter/material.dart';
import '../services/dynamic_table_pdf_service.dart';

class DynamicTableScreen extends StatefulWidget {
  const DynamicTableScreen({super.key});

  @override
  State<DynamicTableScreen> createState() => _DynamicTableScreenState();
}

class _DynamicTableScreenState extends State<DynamicTableScreen> {
  final _schoolNameController = TextEditingController(
    text: 'জামালপুর নগরপাড়া সরকারি প্রাথমিক বিদ্যালয়',
  );
  final _schoolAddressController = TextEditingController(
    text: 'কালীগঞ্জ, গাজীপুর',
  );
  final _establishedController = TextEditingController(
    text: 'স্থাপিত: ১৯৮৯',
  );
  final _headTeacherTitleController = TextEditingController(
    text: 'প্রধান শিক্ষক',
  );
  final _headTeacherSchoolController = TextEditingController(
    text: 'জামালপুর নগরপাড়া সরকারি প্রাথমিক বিদ্যালয়, কালীগঞ্জ, গাজীপুর',
  );
  final _titleController = TextEditingController(text: 'সমন্বিত তথ্য তালিকা');
  final _subtitleController =
      TextEditingController(text: 'প্রয়োজন অনুযায়ী কলাম ও রো যুক্ত করুন');

  List<String> _headers = ['নাম', 'পদবি/বিভাগ', 'মোবাইল', 'মন্তব্য'];
  List<List<String>> _rows = [
    ['মোঃ করিম', 'সহকারী শিক্ষক', '০১৭০০-০০০০০০', 'সম্পন্ন'],
    ['সালমা আক্তার', 'প্রধান শিক্ষক', '০১৮০০-০০০০০০', 'যাচাইকৃত'],
  ];

  bool _landscape = true;
  bool _showSerial = true;
  bool _isExporting = false;

  void _addColumn() {
    setState(() {
      _headers.add('কলাম ${_headers.length + 1}');
      for (final r in _rows) {
        r.add('');
      }
    });
  }

  void _removeColumn() {
    if (_headers.length <= 1) return;
    setState(() {
      _headers.removeLast();
      for (final r in _rows) {
        if (r.isNotEmpty) r.removeLast();
      }
    });
  }

  void _addRow() {
    setState(() {
      _rows.add(List<String>.filled(_headers.length, ''));
    });
  }

  void _removeRow(int index) {
    if (_rows.length <= 1) return;
    setState(() {
      _rows.removeAt(index);
    });
  }

  Future<void> _exportPdf() async {
    setState(() => _isExporting = true);
    try {
      await DynamicTablePdfService.downloadOrSharePdf(
        fileBaseName: _titleController.text,
        schoolName: _schoolNameController.text,
        schoolAddress: _schoolAddressController.text,
        establishedText: _establishedController.text,
        headTeacherTitle: _headTeacherTitleController.text,
        headTeacherSchool: _headTeacherSchoolController.text,
        title: _titleController.text,
        subtitle: _subtitleController.text,
        headers: _headers,
        rows: _rows,
        landscape: _landscape,
        showSerial: _showSerial,
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  void dispose() {
    _schoolNameController.dispose();
    _schoolAddressController.dispose();
    _establishedController.dispose();
    _headTeacherTitleController.dispose();
    _headTeacherSchoolController.dispose();
    _titleController.dispose();
    _subtitleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isKeyboardOpen = bottomInset > 0;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text('সুপার ডাইনামিক টেবিল → PDF'),
        actions: [
          IconButton(
            tooltip: 'PDF ডাউনলোড/শেয়ার',
            onPressed: _isExporting ? null : _exportPdf,
            icon: _isExporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(
                controller: _schoolNameController,
                decoration: const InputDecoration(
                  labelText: 'স্কুলের নাম',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _schoolAddressController,
                      decoration: const InputDecoration(
                        labelText: 'ঠিকানা',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _establishedController,
                      decoration: const InputDecoration(
                        labelText: 'স্থাপিত',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'টেবিলের শিরোনাম',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _subtitleController,
                decoration: const InputDecoration(
                  labelText: 'সাব-টাইটেল / নোট',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _headTeacherTitleController,
                      decoration: const InputDecoration(
                        labelText: 'স্বাক্ষরের পদবি',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _headTeacherSchoolController,
                      decoration: const InputDecoration(
                        labelText: 'স্বাক্ষরের নিচে বিদ্যালয়',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: _addColumn,
                    icon: const Icon(Icons.view_column),
                    label: const Text('+ কলাম'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _headers.length > 1 ? _removeColumn : null,
                    icon: const Icon(Icons.remove),
                    label: const Text('কলাম বাদ'),
                  ),
                  ElevatedButton.icon(
                    onPressed: _addRow,
                    icon: const Icon(Icons.add),
                    label: const Text('+ রো'),
                  ),
                  FilterChip(
                    label: const Text('Landscape PDF'),
                    selected: _landscape,
                    onSelected: (v) => setState(() => _landscape = v),
                  ),
                  FilterChip(
                    label: const Text('ক্রমিক নং'),
                    selected: _showSerial,
                    onSelected: (v) => setState(() => _showSerial = v),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.only(bottom: isKeyboardOpen ? 24 : 8),
                    child: DataTable(
                      headingRowColor:
                          WidgetStateProperty.all(const Color(0xFF0B2545)),
                      headingTextStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                      border: TableBorder.all(color: Colors.grey.shade300),
                      columns: [
                        if (_showSerial) const DataColumn(label: Text('#')),
                        for (int c = 0; c < _headers.length; c++)
                          DataColumn(
                            label: SizedBox(
                              width: 140,
                              child: TextFormField(
                                key: ValueKey('h_$c'),
                                initialValue: _headers[c],
                                style: const TextStyle(color: Colors.white),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                ),
                                onChanged: (val) => _headers[c] = val,
                              ),
                            ),
                          ),
                        const DataColumn(label: Text('অ্যাকশন')),
                      ],
                      rows: [
                        for (int r = 0; r < _rows.length; r++)
                          DataRow(
                            cells: [
                              if (_showSerial) DataCell(Text('${r + 1}')),
                              for (int c = 0; c < _headers.length; c++)
                                DataCell(
                                  SizedBox(
                                    width: 140,
                                    child: TextFormField(
                                      key: ValueKey('cell_${r}_$c'),
                                      initialValue:
                                          c < _rows[r].length ? _rows[r][c] : '',
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        border: InputBorder.none,
                                      ),
                                      onChanged: (val) {
                                        while (_rows[r].length <= c) {
                                          _rows[r].add('');
                                        }
                                        _rows[r][c] = val;
                                      },
                                    ),
                                  ),
                                ),
                              DataCell(
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: _rows.length > 1
                                      ? () => _removeRow(r)
                                      : null,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!isKeyboardOpen) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _isExporting ? null : _exportPdf,
                    icon: const Icon(Icons.download),
                    label: Text(
                      _isExporting ? 'PDF তৈরি হচ্ছে...' : 'PDF ডাউনলোড করুন',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
