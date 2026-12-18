// invoice_pdf_test.dart — اختبارات توليد فواتير PDF
// فاتورة حاسب الغرف، فاتورة شغلانة، كشف حساب عميل، كشف خامات،
// ونصوص الفواتير للواتساب والنسخ.
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/core/accounts.dart';
import 'package:kahraba_al_mabani/core/calculator.dart';
import 'package:kahraba_al_mabani/features/billing/invoice_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final items = <CalcItem>[
    CalcItem(id: 'x1', name: 'نقطة إنارة', currentPrice: 150, oldPrice: 90),
  ];
  final rooms = <CalcRoom>[
    CalcRoom(id: 'r1', name: 'صالة', counts: {'x1': 4}),
  ];
  final client = AccountClient(
    id: 'c1',
    name: 'أحمد',
    phone: '01000000001',
    createdAt: '2026-11-01',
    updatedAt: '2026-11-01',
  );

  test('فاتورة حاسب الغرف PDF: بايتات غير فارغة واسم ملف سليم', () async {
    final bytes = await buildCalculatorInvoicePdf(
      electricianName: 'محمود',
      customerName: 'أحمد',
      date: '2026-11-30',
      mode: PricingMode.normal,
      items: items,
      rooms: rooms,
    );
    expect(bytes.isNotEmpty, true);
    expect(bytes.sublist(0, 4), utf8.encode('%PDF'));
    final name = invoiceFileName('فاتورة أعمال كهرباء', '2026-11-30');
    expect(name.endsWith('.pdf'), true);
    expect(name.contains(' '), false);
  });

  test('فاتورة شغلانة PDF: بايتات غير فارغة', () async {
    final job = ClientJob(
      id: 'j1',
      clientId: 'c1',
      description: 'تأسيس شقة',
      date: '2026-11-10',
      type: JobType.founding,
      status: JobStatus.done,
      agreedPrice: 5000,
    );
    final bytes = await buildJobInvoicePdf(
      electricianName: 'محمود',
      client: client,
      job: job,
      payments: <AccountPayment>[
        AccountPayment(
          id: 'p1',
          clientId: 'c1',
          jobId: 'j1',
          date: '2026-11-15',
          amount: 2000,
          method: PaymentMethod.cash,
        ),
      ],
    );
    expect(bytes.isNotEmpty, true);
    expect(bytes.sublist(0, 4), utf8.encode('%PDF'));
  });

  test('كشف حساب عميل PDF: بايتات غير فارغة', () async {
    final bytes = await buildClientInvoicePdf(
      electricianName: 'محمود',
      client: client,
      jobs: <ClientJob>[
        ClientJob(
          id: 'j1',
          clientId: 'c1',
          description: 'تأسيس شقة',
          date: '2026-11-10',
          type: JobType.founding,
          status: JobStatus.done,
          agreedPrice: 5000,
        ),
      ],
      payments: <AccountPayment>[
        AccountPayment(
          id: 'p1',
          clientId: 'c1',
          date: '2026-11-15',
          amount: 2000,
          method: PaymentMethod.cash,
        ),
      ],
      materials: <MaterialsList>[],
    );
    expect(bytes.isNotEmpty, true);
    expect(bytes.sublist(0, 4), utf8.encode('%PDF'));
  });

  test('كشف خامات PDF: بايتات غير فارغة في الوضعين', () async {
    final list = MaterialsList(
      id: 'm1',
      clientId: 'c1',
      date: '2026-11-12',
      mode: 'supplier',
      items: <MaterialItem>[
        MaterialItem(name: 'سلك', qty: 2, brand: 'السويدي', unitPrice: 500),
      ],
      createdAt: '2026-11-12',
    );
    final bytes = await buildMaterialsListPdf(
      electricianName: 'محمود',
      list: list,
      client: client,
    );
    expect(bytes.isNotEmpty, true);
    expect(bytes.sublist(0, 4), utf8.encode('%PDF'));
    final customer = MaterialsList(
      id: 'm2',
      clientId: 'c1',
      date: '2026-11-12',
      mode: 'customer',
      items: <MaterialItem>[MaterialItem(name: 'لمبة', qty: 5)],
      createdAt: '2026-11-12',
    );
    final bytes2 = await buildMaterialsListPdf(
      electricianName: 'محمود',
      list: customer,
      client: client,
    );
    expect(bytes2.isNotEmpty, true);
  });

  test('نص كشف الخامات: وضع المورّد بأسعار، ووضع الزبون بلا أسعار',
      () {
    final list = MaterialsList(
      id: 'm1',
      clientId: 'c1',
      date: '2026-11-12',
      mode: 'supplier',
      items: <MaterialItem>[
        MaterialItem(name: 'سلك', qty: 2, unitPrice: 500),
      ],
      createdAt: '2026-11-12',
    );
    final supplierText = buildMaterialsListText(
      electricianName: 'محمود',
      list: list,
      client: client,
    );
    expect(supplierText.contains('سلك'), true);
    expect(supplierText.contains('1,000'), true);
    final customer = MaterialsList(
      id: 'm2',
      clientId: 'c1',
      date: '2026-11-12',
      mode: 'customer',
      items: <MaterialItem>[MaterialItem(name: 'لمبة', qty: 5)],
      createdAt: '2026-11-12',
    );
    final customerText = buildMaterialsListText(
      electricianName: 'محمود',
      list: customer,
      client: client,
    );
    expect(customerText.contains('لمبة'), true);
    expect(customerText.contains('هيشتريها'), true);
  });

  test('نص فاتورة شغلانة (لواتساب): المتفق والمستلم والمتبقي', () {
    final job = ClientJob(
      id: 'j1',
      clientId: 'c1',
      description: 'تأسيس شقة',
      date: '2026-11-10',
      type: JobType.founding,
      status: JobStatus.done,
      agreedPrice: 5000,
    );
    final text = buildJobInvoiceText(
      electricianName: 'محمود',
      client: client,
      job: job,
      payments: <AccountPayment>[
        AccountPayment(
          id: 'p1',
          clientId: 'c1',
          jobId: 'j1',
          date: '2026-11-15',
          amount: 2000,
          method: PaymentMethod.cash,
        ),
      ],
    );
    expect(text.contains('أحمد'), true);
    expect(text.contains('تأسيس شقة'), true);
    expect(text.contains('5,000'), true);
    expect(text.contains('2,000'), true);
    expect(text.contains('3,000'), true); // المتبقي
  });

  test('logoBytesFromBase64: قيم فاسدة ترجع null ولا تكسر التطبيق', () {
    expect(logoBytesFromBase64(null, true), isNull);
    expect(logoBytesFromBase64('not base64!!!', true), isNull);
    expect(logoBytesFromBase64('aGVsbG8=', false), isNull);
  });
}
