// ══ invoice_pdf.dart — فواتير PDF ══
// بيعمل إيه: يبني فواتير PDF بخط Cairo المحلي (فاتورة حاسبة، فاتورة شغلانة، فاتورة عميل، كشف خامات)، ويشاركها أو يطبعها.
// أهم اللي جواه: buildCalculatorInvoicePdf وbuildJobInvoicePdf وbuildClientInvoicePdf وbuildMaterialsListPdf وbuildMaterialsListText وshareInvoicePdf وprintInvoicePdf وopenWhatsAppInvoice.
// تعدّل إيه فين: شكل الفاتورة أو نصوصها أو الأعمدة: من هنا؛ الأرقام المالية من core/calculator.dart (فواصل الآلاف في groupDigits).
// بيعتمد على: accounts.dart وbilling.dart وcalculator.dart وweb_file.dart، وبيستخدمه client_detail_page وinvoices_page.

// invoice_pdf.dart — توليد فواتير PDF بخط Cairo المحلي
// (التشكيل العربي سليم — تم التحقق منه بصرياً من ملف مولَّد).
// فاتورة حاسب الغرف، وفاتورة شغلانة، وفاتورة عميل كامل.
// المشاركة عبر Web Share API حيث يدعمها المتصفح (وإلا تنزيل)،
// والطباعة عبر iframe مخفي + window.print، وواتساب عبر wa.me —
// كلها APIs متصفح مباشرة (package:web)، لأن بلجني printing
// وurl_launcher بيرموا استثناء في بناء الـ release على الموقع الحي
// فالأزرار كانت لا تعمل أي شيء.
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../core/accounts.dart';
import '../../core/counts.dart';
import '../../core/billing.dart';
import '../../core/calculator.dart';
import '../../core/web_file.dart';

pw.Font? _regularFont;
pw.Font? _boldFont;

Future<(pw.Font, pw.Font)> _loadFonts() async {
  _regularFont ??= pw.Font.ttf(
      await rootBundle.load('assets/fonts/Cairo-Regular.ttf'));
  _boldFont ??=
      pw.Font.ttf(await rootBundle.load('assets/fonts/Cairo-Bold.ttf'));
  return (_regularFont!, _boldFont!);
}

pw.Widget _pdfHeader(
  pw.Font regular,
  pw.Font bold, {
  required String title,
  required String subtitle,
  required List<String> meta,
  Uint8List? logoBytes,
}) =>
    pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        if (logoBytes != null)
          pw.Center(
            child: pw.Image(
              pw.MemoryImage(logoBytes),
              width: 72,
              height: 72,
            ),
          ),
        if (logoBytes != null) pw.SizedBox(height: 8),
        pw.Text(title, style: pw.TextStyle(font: bold, fontSize: 22)),
        pw.SizedBox(height: 4),
        pw.Text(subtitle, style: pw.TextStyle(font: regular, fontSize: 13)),
        pw.SizedBox(height: 8),
        ...meta.map((m) => pw.Text(m,
            style: pw.TextStyle(font: regular, fontSize: 13))),
        pw.Divider(thickness: 2, color: PdfColors.blue900),
        pw.SizedBox(height: 8),
      ],
    );

pw.Widget _linesTable(
  pw.Font regular,
  pw.Font bold,
  List<InvoiceLine> lines, {
  String currencySymbol = 'جنيه',
}) {
  final rows = <pw.TableRow>[
    pw.TableRow(
      decoration: const pw.BoxDecoration(color: PdfColors.blue50),
      children: <pw.Widget>[
        _cell('البند', bold, header: true),
        _cell('العدد', bold, header: true, center: true),
        _cell('سعر النقطة', bold, header: true, center: true),
        _cell('الإجمالي', bold, header: true, center: true),
      ],
    ),
  ];
  var currentGroup = '';
  for (final line in lines) {
    if (line.group.isNotEmpty && line.group != currentGroup) {
      currentGroup = line.group;
      rows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: <pw.Widget>[
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text('🏠 $currentGroup',
                  style: pw.TextStyle(font: bold, fontSize: 12)),
            ),
            pw.Container(),
            pw.Container(),
            pw.Container(),
          ],
        ),
      );
    }
    rows.add(
      pw.TableRow(
        children: <pw.Widget>[
          _cell(line.label, regular),
          _cell('${line.qty}', regular, center: true),
          _cell(formatMoney(line.unitPrice, symbol: currencySymbol), regular,
              center: true),
          _cell(formatMoney(line.total, symbol: currencySymbol), regular,
              center: true),
        ],
      ),
    );
  }
  return pw.Table(
    border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
    columnWidths: const <int, pw.TableColumnWidth>{
      0: pw.FlexColumnWidth(3),
      1: pw.FlexColumnWidth(1),
      2: pw.FlexColumnWidth(1.5),
      3: pw.FlexColumnWidth(1.5),
    },
    children: rows,
  );
}

pw.Widget _cell(String text, pw.Font font,
        {bool header = false, bool center = false}) =>
    pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        textAlign: center ? pw.TextAlign.center : pw.TextAlign.right,
        style: pw.TextStyle(
          font: font,
          fontSize: 12,
          fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );

pw.Widget _totalsBlock(
  pw.Font regular,
  pw.Font bold,
  List<(String, String, bool)> rows,
) =>
    pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        pw.SizedBox(height: 12),
        ...rows.map(
          (r) => pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 2),
            child: pw.Text(
              '${r.$1}: ${r.$2}',
              style: pw.TextStyle(
                font: r.$3 ? bold : regular,
                fontSize: r.$3 ? 16 : 13,
              ),
            ),
          ),
        ),
      ],
    );

pw.Widget _pdfFooter(pw.Font regular, String symbol) => pw.Column(
      children: <pw.Widget>[
        pw.SizedBox(height: 16),
        pw.Text(
          'الأسعار بـ$symbol — $indicativeNote',
          style: pw.TextStyle(font: regular, fontSize: 10),
        ),
        pw.Text(
          'تطبيق «كهرباء المباني» — من الصفر للاحتراف',
          style: pw.TextStyle(font: regular, fontSize: 10),
        ),
      ],
    );

Future<Uint8List> _buildDoc(
  pw.Font regular,
  pw.Font bold,
  List<pw.Widget> body,
) async {
  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (pw.Context context) => <pw.Widget>[
        pw.Directionality(
          textDirection: pw.TextDirection.rtl,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: body,
          ),
        ),
      ],
    ),
  );
  return doc.save();
}

/// فاتورة حاسب الغرف (نفس بيانات نص الفاتورة).
Future<Uint8List> buildCalculatorInvoicePdf({
  required String electricianName,
  required String customerName,
  required String date,
  required PricingMode mode,
  required List<CalcItem> items,
  required List<CalcRoom> rooms,
  String invoiceTitle = 'فاتورة أعمال كهرباء',
  String currencySymbol = 'جنيه',
  Uint8List? logoBytes,
}) async {
  final (regular, bold) = await _loadFonts();
  final lines = invoiceLines(items, rooms, mode);
  return _buildDoc(regular, bold, <pw.Widget>[
    _pdfHeader(
      regular,
      bold,
      title: '⚡ $invoiceTitle',
      subtitle: 'النظام: ${mode.title}'
          '${mode == PricingMode.old ? ' (متوسط القديم والحالي، والبنود الجديدة بالسعر الحالي)' : ' (السعر الحالي)'}',
      meta: <String>[
        'الكهربائي: ${electricianName.isEmpty ? '—' : electricianName}',
        'العميل: ${customerName.isEmpty ? '—' : customerName}',
        'التاريخ: ${formatDateIso(date)}',
      ],
      logoBytes: logoBytes,
    ),
    if (lines.isEmpty)
      pw.Text('لسه مفيش بنود في الفاتورة.',
          style: pw.TextStyle(font: regular, fontSize: 13))
    else ...<pw.Widget>[
      _linesTable(regular, bold, lines, currencySymbol: currencySymbol),
      _totalsBlock(regular, bold, <(String, String, bool)>[
        (
          'الإجمالي النهائي',
          formatMoney(grandTotal(rooms, items, mode),
              symbol: currencySymbol),
          true
        ),
      ]),
    ],
    _pdfFooter(regular, currencySymbol),
  ]);
}

/// فاتورة مستند من كيان فاتورة محفوظ (من معالج الفواتير أو من
/// تبويب الفواتير): سطورها + المتفق عليه والمستلم والمتبقي.
Future<Uint8List> buildInvoiceDocumentPdf({
  required String electricianName,
  required AccountClient client,
  required Invoice invoice,
  ClientJob? job,
  List<AccountPayment> payments = const <AccountPayment>[],
  String invoiceTitle = 'فاتورة أعمال كهرباء',
  String currencySymbol = 'جنيه',
  Uint8List? logoBytes,
}) async {
  final (regular, bold) = await _loadFonts();
  final agreed = job?.agreedPrice ?? invoice.total;
  final received = job == null
      ? 0.0
      : jobReceived(job.id, payments);
  final remaining = remainingFor(agreed, received);  return _buildDoc(regular, bold, <pw.Widget>[
    _pdfHeader(
      regular,
      bold,
      title: '⚡ $invoiceTitle',
      subtitle:
          'فاتورة ${invoice.kindTitle}${job == null ? '' : ' — ${job.type.title} — ${job.status.title}'}',
      meta: <String>[
        'الكهربائي: ${electricianName.isEmpty ? '—' : electricianName}',
        'العميل: ${client.name} — ${client.phone}',
        if (job != null) 'الشغلانة: ${job.description}',
        'التاريخ: ${formatDateIso(invoice.date)}',
      ],
      logoBytes: logoBytes,
    ),
    if (invoice.lines.isEmpty)
      pw.Text('لا توجد بنود في هذه الفاتورة.',
          style: pw.TextStyle(font: regular, fontSize: 13))
    else ...<pw.Widget>[
      _linesTable(regular, bold, invoice.lines,
          currencySymbol: currencySymbol),
    ],
    _totalsBlock(regular, bold, <(String, String, bool)>[
      ('إجمالي البنود', formatMoney(invoice.total, symbol: currencySymbol),
          job == null),
      // فاتورة مش مربوطة بشغلانة مفيهاش دفعات مربوطة، فما نعرضش
      // مستلم 0 ومتبقي = الإجمالي (كان بيوهم إن العميل ما دفعش).
      if (job != null) ...<(String, String, bool)>[
        ('المتفق عليه', formatMoney(agreed, symbol: currencySymbol), false),
        ('المستلم', formatMoney(received, symbol: currencySymbol), false),
        ('المتبقي', formatMoney(remaining, symbol: currencySymbol), true),
      ],
    ]),
    _pdfFooter(regular, currencySymbol),
  ]);
}

/// فاتورة شغلانة واحدة: سطورها المربوطة (إن وجدت) + المتفق عليه
/// والمستلم والمتبقي.
Future<Uint8List> buildJobInvoicePdf({
  required String electricianName,
  required AccountClient client,
  required ClientJob job,
  required List<AccountPayment> payments,
  String invoiceTitle = 'فاتورة أعمال كهرباء',
  String currencySymbol = 'جنيه',
  Uint8List? logoBytes,
}) async {
  final (regular, bold) = await _loadFonts();
  final received = jobReceived(job.id, payments);
  final remaining = jobRemaining(job, payments);
  return _buildDoc(regular, bold, <pw.Widget>[
    _pdfHeader(
      regular,
      bold,
      title: '⚡ $invoiceTitle',
      subtitle: 'فاتورة شغلانة — ${job.type.title} — ${job.status.title}',
      meta: <String>[
        'الكهربائي: ${electricianName.isEmpty ? '—' : electricianName}',
        'العميل: ${client.name} — ${client.phone}',
        'الشغلانة: ${job.description}',
        'التاريخ: ${formatDateIso(job.date)}',
      ],
      logoBytes: logoBytes,
    ),
    if (job.linkedLines.isNotEmpty) ...<pw.Widget>[
      pw.Text('تفصيل البنود (من حاسب الغرف):',
          style: pw.TextStyle(font: bold, fontSize: 14)),
      pw.SizedBox(height: 6),
      _linesTable(regular, bold, job.linkedLines,
          currencySymbol: currencySymbol),
    ] else
      pw.Text(
        'عدد النقاط المربوطة: ${pointsPhrase(job.linkedPoints)} — '
        'إجمالي التقدير: ${formatMoney(job.linkedTotal, symbol: currencySymbol)}',
        style: pw.TextStyle(font: regular, fontSize: 13),
      ),
    _totalsBlock(regular, bold, <(String, String, bool)>[
      ('المتفق عليه', formatMoney(job.agreedPrice, symbol: currencySymbol),
          false),
      ('المستلم', formatMoney(received, symbol: currencySymbol), false),
      ('المتبقي', formatMoney(remaining, symbol: currencySymbol), true),
    ]),
    _pdfFooter(regular, currencySymbol),
  ]);
}

/// فاتورة عميل كامل: كل شغلاناته ودفعاته ورصيده.
Future<Uint8List> buildClientInvoicePdf({
  required String electricianName,
  required AccountClient client,
  required List<ClientJob> jobs,
  required List<AccountPayment> payments,
  List<MaterialsList> materials = const <MaterialsList>[],
  String invoiceTitle = 'فاتورة أعمال كهرباء',
  String currencySymbol = 'جنيه',
  Uint8List? logoBytes,
}) async {
  final (regular, bold) = await _loadFonts();
  final agreed = agreedTotalFor(jobs) +
      materialsTotalFor(client.id, materials);
  final collected = paidTotalFor(payments);
  final remaining = remainingFor(agreed, collected);
  final body = <pw.Widget>[
    _pdfHeader(
      regular,
      bold,
      title: '⚡ $invoiceTitle',
      subtitle: 'كشف حساب عميل — كل الشغلانات والدفعات والرصيد',
      meta: <String>[
        'الكهربائي: ${electricianName.isEmpty ? '—' : electricianName}',
        'العميل: ${client.name} — ${client.phone}',
        if (client.address.isNotEmpty) 'العنوان: ${client.address}',
        'التاريخ: ${formatDateIso(todayIso())}',
      ],
      logoBytes: logoBytes,
    ),
    pw.Text('الشغلانات:',
        style: pw.TextStyle(font: bold, fontSize: 14)),
    pw.SizedBox(height: 6),
  ];
  if (jobs.isEmpty) {
    body.add(pw.Text('لا توجد شغلانات بعد.',
        style: pw.TextStyle(font: regular, fontSize: 13)));
  } else {
    for (final job in jobs) {
      body.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Text(
            '· ${job.description} — ${job.type.title} — '
            '${formatDateIso(job.date)} — ${job.status.title}: '
            'متفق ${formatMoney(job.agreedPrice, symbol: currencySymbol)}، مستلم '
            '${formatMoney(jobReceived(job.id, payments), symbol: currencySymbol)}، متبقٍّ '
            '${formatMoney(jobRemaining(job, payments), symbol: currencySymbol)}',
            style: pw.TextStyle(font: regular, fontSize: 12),
          ),
        ),
      );
      if (job.linkedLines.isNotEmpty) {
        body.add(_linesTable(regular, bold, job.linkedLines,
            currencySymbol: currencySymbol));
        body.add(pw.SizedBox(height: 8));
      }
    }
  }
  final supplierLists =
      materials.where((m) => m.clientId == client.id && m.isSupplier).toList();
  if (supplierLists.isNotEmpty) {
    body.add(pw.SizedBox(height: 8));
    body.add(pw.Text('خامات على الحساب:',
        style: pw.TextStyle(font: bold, fontSize: 14)));
    body.add(pw.SizedBox(height: 6));
    for (final list in supplierLists) {
      body.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Text(
            '· كشف ${formatDateIso(list.date)}: '
            '${formatMoney(list.total, symbol: currencySymbol)}',
            style: pw.TextStyle(font: regular, fontSize: 12),
          ),
        ),
      );
    }
  }
  body.add(pw.SizedBox(height: 8));
  body.add(pw.Text('الدفعات:',
      style: pw.TextStyle(font: bold, fontSize: 14)));
  body.add(pw.SizedBox(height: 6));
  if (payments.isEmpty) {
    body.add(pw.Text('لا توجد دفعات مستلمة بعد.',
        style: pw.TextStyle(font: regular, fontSize: 13)));
  } else {
    for (final payment in payments) {
      body.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Text(
            '· ${formatDateIso(payment.date)} — '
            '${formatMoney(payment.amount, symbol: currencySymbol)} — ${payment.method.title}'
            '${payment.note.isNotEmpty ? ' — ${payment.note}' : ''}',
            style: pw.TextStyle(font: regular, fontSize: 12),
          ),
        ),
      );
    }
  }
  body.add(_totalsBlock(regular, bold, <(String, String, bool)>[
    ('إجمالي المتفق عليه', formatMoney(agreed, symbol: currencySymbol),
        false),
    ('إجمالي المستلم', formatMoney(collected, symbol: currencySymbol),
        false),
    ('المتبقي على العميل', formatMoney(remaining, symbol: currencySymbol),
        true),
  ]));
  body.add(_pdfFooter(regular, currencySymbol));
  return _buildDoc(regular, bold, body);
}

/// كشف خامات PDF: بيانات العميل والخامات (بالأسعار في وضع
/// «أنا هجيبها»، وبلا أسعار في وضع «العميل هيشتريها»).
Future<Uint8List> buildMaterialsListPdf({
  required String electricianName,
  required MaterialsList list,
  AccountClient? client,
  String currencySymbol = 'جنيه',
  Uint8List? logoBytes,
}) async {
  final (regular, bold) = await _loadFonts();
  final body = <pw.Widget>[
    _pdfHeader(
      regular,
      bold,
      title: '⚡ كشف خامات',
      subtitle: list.modeTitle,
      meta: <String>[
        'الكهربائي: ${electricianName.isEmpty ? '—' : electricianName}',
        if (client != null)
          'العميل: ${client.name} — ${client.phone}',
        if (client != null && client.address.isNotEmpty)
          'العنوان: ${client.address}',
        'التاريخ: ${formatDateIso(list.date)}',
        if (list.note.isNotEmpty) 'ملاحظة: ${list.note}',
      ],
      logoBytes: logoBytes,
    ),
  ];
  if (list.items.isEmpty) {
    body.add(pw.Text('لا توجد خامات في هذا الكشف.',
        style: pw.TextStyle(font: regular, fontSize: 13)));
  } else {
    final headerRow = pw.TableRow(
      decoration: const pw.BoxDecoration(color: PdfColors.blue50),
      children: <pw.Widget>[
        _cell('الخامة', bold, header: true),
        _cell('الكمية', bold, header: true, center: true),
        _cell('الماركة', bold, header: true, center: true),
        if (list.isSupplier)
          _cell('سعر الوحدة', bold, header: true, center: true),
        if (list.isSupplier)
          _cell('الإجمالي', bold, header: true, center: true),
      ],
    );
    final rows = <pw.TableRow>[headerRow];
    for (final item in list.items) {
      rows.add(
        pw.TableRow(
          children: <pw.Widget>[
            _cell(item.name, regular),
            _cell('${item.qty}', regular, center: true),
            _cell(item.brand.isEmpty ? '—' : item.brand, regular,
                center: true),
            if (list.isSupplier)
              _cell(
                  formatMoney(item.unitPrice ?? 0,
                      symbol: currencySymbol),
                  regular,
                  center: true),
            if (list.isSupplier)
              _cell(formatMoney(item.total, symbol: currencySymbol),
                  regular, center: true),
          ],
        ),
      );
    }
    body.add(
      pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
        children: rows,
      ),
    );
    if (list.isSupplier) {
      body.add(_totalsBlock(regular, bold, <(String, String, bool)>[
        (
          'إجمالي قيمة الخامات',
          formatMoney(list.total, symbol: currencySymbol),
          true
        ),
      ]));
      body.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 8),
          child: pw.Text(
            'تُسجَّل هذه القيمة خامات على حساب العميل.',
            style: pw.TextStyle(font: regular, fontSize: 12),
          ),
        ),
      );
    }
  }
  body.add(_pdfFooter(regular, currencySymbol));
  return _buildDoc(regular, bold, body);
}

/// نص كشف خامات (لواتساب والنسخ).
String buildMaterialsListText({
  required String electricianName,
  required MaterialsList list,
  AccountClient? client,
  String currencySymbol = 'جنيه',
}) {
  final lines = <String>[
    '⚡ كشف خامات — ${list.modeTitle}',
    'الكهربائي: ${electricianName.isEmpty ? '—' : electricianName}'
        '${client == null ? '' : ' | العميل: ${client.name}'}'
        ' | التاريخ: ${formatDateIso(list.date)}',
    if (list.note.isNotEmpty) 'ملاحظة: ${list.note}',
    '——————————',
  ];
  if (list.items.isEmpty) {
    lines.add('لا توجد خامات في هذا الكشف.');
  } else {
    for (final item in list.items) {
      final brand = item.brand.isEmpty ? '' : ' (${item.brand})';
      if (list.isSupplier) {
        lines.add(
            '· ${item.name}$brand: ${item.qty} × ${formatMoney(item.unitPrice ?? 0, symbol: currencySymbol)} = ${formatMoney(item.total, symbol: currencySymbol)}');
      } else {
        lines.add('· ${item.name}$brand: ${item.qty}');
      }
    }
    if (list.isSupplier) {
      lines.add('——————————');
      lines.add(
          'إجمالي قيمة الخامات: ${formatMoney(list.total, symbol: currencySymbol)}');
    }
  }
  return lines.join('\n');
}

/// فك تشفير لوجو الفاتورة المخزن base64 (أو null لو لا لوجو
/// أو خيار الإظهار مقفول).
Uint8List? logoBytesFromBase64(String? base64, bool showLogo) {
  if (base64 == null || base64.isEmpty || !showLogo) return null;
  try {
    return base64Decode(base64);
  } catch (_) {
    return null;
  }
}

/// اسم ملف فاتورة آمن (بلا مسافات أو رموز غريبة).
String invoiceFileName(String label, String date) {
  final safe = label
      .replaceAll(RegExp(r'[^\w\u0600-\u06FF-]+'), '_')
      .replaceAll(RegExp(r'_+'), '_');
  final stamp = date.isEmpty ? todayIso() : date;
  return 'fatora_${safe}_$stamp.pdf';
}

/// مشاركة ملف PDF: Web Share API حيث يدعمها المتصفح،
/// وإلا تنزيل الملف. ترجع false لو تعذّر الاثنان — ولا ترمي أبداً.
Future<bool> shareInvoicePdf(Uint8List bytes, String fileName) async {
  try {
    if (await shareFileBytes(
        fileName: fileName, bytes: bytes, mimeType: 'application/pdf')) {
      return true;
    }
    return downloadFileBytes(
        fileName: fileName, bytes: bytes, mimeType: 'application/pdf');
  } catch (_) {
    return false;
  }
}

/// طباعة الفاتورة أو حفظها كـ PDF من نافذة الطباعة.
/// ترجع false لو تعذّرت — ولا ترمي أبداً.
Future<bool> printInvoicePdf(Uint8List bytes) async {
  try {
    return await printPdfBytes(bytes);
  } catch (_) {
    return false;
  }
}

/// فتح واتساب بنص الفاتورة جاهزاً. يرجع false لو تعذّر الفتح
/// (مثلاً مانع النوافذ المنبثقة) — ولا يرمي أبداً.
Future<bool> openWhatsAppInvoice(String text) async {
  try {
    final url = 'https://wa.me/?text=${Uri.encodeComponent(text)}';
    return openUrlNewTab(url);
  } catch (_) {
    return false;
  }
}

/// نص فاتورة شغلانة (لواتساب والنسخ).
String buildJobInvoiceText({
  required String electricianName,
  required AccountClient client,
  required ClientJob job,
  required List<AccountPayment> payments,
  String currencySymbol = 'جنيه',
}) {
  final received = jobReceived(job.id, payments);
  final remaining = jobRemaining(job, payments);
  final lines = <String>[
    '⚡ فاتورة شغلانة — ${job.type.title}',
    'الكهربائي: ${electricianName.isEmpty ? '—' : electricianName} | العميل: ${client.name} | التاريخ: ${formatDateIso(job.date)}',
    'الشغلانة: ${job.description}',
    '——————————',
  ];
  if (job.linkedLines.isNotEmpty) {
    for (final line in job.linkedLines) {
      lines.add(
          '· ${line.label}: ${line.qty} × ${formatMoney(line.unitPrice, symbol: currencySymbol)} = ${formatMoney(line.total, symbol: currencySymbol)}');
    }
    lines.add('——————————');
  } else if (job.linkedPoints > 0) {
    lines.add(
        'عدد النقاط: ${job.linkedPoints} — إجمالي التقدير: ${formatMoney(job.linkedTotal, symbol: currencySymbol)}');
    lines.add('——————————');
  }
  lines
    ..add('المتفق عليه: ${formatMoney(job.agreedPrice, symbol: currencySymbol)}')
    ..add('المستلم: ${formatMoney(received, symbol: currencySymbol)}')
    ..add('المتبقي: ${formatMoney(remaining, symbol: currencySymbol)}')
    ..add('الأسعار بـ$currencySymbol — $indicativeNote');
  return lines.join('\n');
}

/// نص كشف حساب عميل (لواتساب والنسخ).
String buildClientInvoiceText({
  required String electricianName,
  required AccountClient client,
  required List<ClientJob> jobs,
  required List<AccountPayment> payments,
  List<MaterialsList> materials = const <MaterialsList>[],
  String currencySymbol = 'جنيه',
}) {
  final agreed = agreedTotalFor(jobs) +
      materialsTotalFor(client.id, materials);
  final collected = paidTotalFor(payments);
  final remaining = remainingFor(agreed, collected);
  final lines = <String>[
    '⚡ كشف حساب عميل',
    'الكهربائي: ${electricianName.isEmpty ? '—' : electricianName} | العميل: ${client.name} | التاريخ: ${formatDateIso(todayIso())}',
    '——————————',
    'الشغلانات:',
  ];
  if (jobs.isEmpty) {
    lines.add('لا توجد شغلانات بعد.');
  } else {
    for (final job in jobs) {
      lines.add(
          '· ${job.description} — ${job.type.title} — ${formatDateIso(job.date)} — ${job.status.title}: متفق ${formatMoney(job.agreedPrice, symbol: currencySymbol)}، مستلم ${formatMoney(jobReceived(job.id, payments), symbol: currencySymbol)}، متبقٍّ ${formatMoney(jobRemaining(job, payments), symbol: currencySymbol)}');
    }
  }
  lines.add('الدفعات:');
  if (payments.isEmpty) {
    lines.add('لا توجد دفعات مستلمة بعد.');
  } else {
    for (final payment in payments) {
      lines.add(
          '· ${formatDateIso(payment.date)} — ${formatMoney(payment.amount, symbol: currencySymbol)} — ${payment.method.title}${payment.note.isNotEmpty ? ' — ${payment.note}' : ''}');
    }
  }
  lines
    ..add('——————————')
    ..add('إجمالي المتفق عليه: ${formatMoney(agreed, symbol: currencySymbol)}')
    ..add('إجمالي المستلم: ${formatMoney(collected, symbol: currencySymbol)}')
    ..add('المتبقي على العميل: ${formatMoney(remaining, symbol: currencySymbol)}');
  return lines.join('\n');
}
