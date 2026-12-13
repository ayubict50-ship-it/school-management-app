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
