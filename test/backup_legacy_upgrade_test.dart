// backup_legacy_upgrade_test.dart — ترقية النسخ الاحتياطية القديمة
// (v1 وv2) للصيغة v3، وتنظيف العناصر اليتيمة.
//
// العينات في test/fixtures بتتولّد من نفس دوال الكتابة القديمة اللي
// كانت بتطلع الملفات دي (accountsBackupJson للـv1 وfullBackupJson
// للـv2) — مش نص مكتوب بإيدنا — فالشكل مطابق للملفات الحقيقية.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/ui.dart';
import 'package:kahraba_al_mabani/core/accounts.dart';
import 'package:kahraba_al_mabani/core/backup.dart';
import 'package:kahraba_al_mabani/core/calculator.dart';
import 'package:kahraba_al_mabani/core/jobs.dart';
import 'package:kahraba_al_mabani/core/projects.dart';

AccountClient _client(String id, String name) => AccountClient(
      id: id,
      name: name,
      phone: '0100000000${id.substring(1)}',
      address: 'القاهرة',
      createdAt: '2026-11-01',
      updatedAt: '2026-11-20',
    );

ClientJob _job(String id, String clientId, double agreed) => ClientJob(
      id: id,
      clientId: clientId,
      description: 'تأسيس شقة',
      date: '2026-11-10',
      type: JobType.founding,
      agreedPrice: agreed,
      status: JobStatus.ongoing,
    );

AccountPayment _pay(String id, String clientId, double amount,
        {String? jobId}) =>
    AccountPayment(
      id: id,
      clientId: clientId,
      jobId: jobId,
      date: '2026-11-15',
      amount: amount,
      method: PaymentMethod.cash,
    );

Invoice _invoice(String id, String clientId, double total, {String? jobId}) =>
    Invoice(
      id: id,
      clientId: clientId,
      jobId: jobId,
      date: '2026-11-12',
      kind: 'items',
      lines: <InvoiceLine>[
        InvoiceLine(group: '', label: 'تقفيل لوحة', qty: 1, unitPrice: total),
      ],
      total: total,
      createdAt: '2026-11-12T10:00:00',
    );

MaterialsList _materials(String id, String? clientId, double total) =>
    MaterialsList(
      id: id,
      clientId: clientId,
      date: '2026-11-13',
      mode: 'supplier',
      items: <MaterialItem>[
        MaterialItem(name: 'سلك 2.5', qty: 2, brand: 'السويدي', unitPrice: total / 2),
      ],
      createdAt: '2026-11-13T09:00:00',
    );

/// عينة v1: الشكل القديم الأول (عملاء + شغلانات + دفعات + سجل).
String _v1Sample() => accountsBackupJson(
      <AccountClient>[_client('c1', 'أحمد')],
      <ClientJob>[_job('j1', 'c1', 5000)],
      <AccountPayment>[_pay('p1', 'c1', 1000, jobId: 'j1')],
      <ChangeLogEntry>[],
    );

/// عينة v2: بزيادة الفواتير والخامات والحاسب والإعدادات.
String _v2Sample() => fullBackupJson(
      clients: <AccountClient>[_client('c1', 'أحمد'), _client('c2', 'محمد')],
      jobs: <ClientJob>[_job('j1', 'c1', 5000), _job('j2', 'c2', 3000)],
      payments: <AccountPayment>[
        _pay('p1', 'c1', 1000, jobId: 'j1'),
        _pay('p2', 'c2', 500),
      ],
      log: <ChangeLogEntry>[],
      invoices: <Invoice>[_invoice('i1', 'c1', 1500, jobId: 'j1')],
      materials: <MaterialsList>[_materials('m1', 'c2', 1000)],
      calcItems: defaultCalcItems,
      calcRooms: <CalcRoom>[
        CalcRoom(id: 'r1', name: 'صالة', counts: <String, int>{'c1': 4}),
      ],
      calcMode: 'old',
      calcMeta: <String, dynamic>{'customerName': 'أحمد'},
      settings: <String, dynamic>{
        'invoiceTitle': 'فاتورة مكتب النور',
        'professionalName': 'محمود حامد',
        'professionalPhone': '01000000000',
        'currencySymbol': 'ج.م',
        'showLogoOnInvoice': false,
        'themePreference': 'dark',
        'fontScale': 1.2,
        'arabicDigits': true,
      },
    );

/// بيانات v3 للاختبارات: نفس الحقول المطلوبة كلها، والزيادة بتمرير
/// عناصر يتيمة.
FullBackupData _data({
  List<AccountClient>? clients,
  List<ClientJob>? jobs,
  List<AccountPayment>? payments,
  List<Invoice>? invoices,
  List<MaterialsList>? materials,
}) =>
    FullBackupData(
      exportedAt: '2026-12-01T00:00:00',
      clients: clients ?? <AccountClient>[_client('c1', 'أحمد')],
      jobs: jobs ?? <ClientJob>[],
      payments: payments ?? <AccountPayment>[],
      log: <ChangeLogEntry>[],
      invoices: invoices ?? <Invoice>[],
      materials: materials ?? <MaterialsList>[],
      trash: <TrashEntry>[],
      calcItems: defaultCalcItems,
      calcRooms: <CalcRoom>[],
      calcMode: 'normal',
      calcMeta: <String, dynamic>{},
      pointCounts: <String, int>{},
      pointPrices: <String, double>{},
      calcInputs: <String, Map<String, double>>{},
      lastEstimate: <String, dynamic>{},
      billingForm: <String, dynamic>{},
      invoiceTitle: 'فاتورة أعمال كهرباء',
      professionalName: 'محمود',
      professionalPhone: '',
      currencySymbol: 'ج.م',
      showLogoOnInvoice: true,
      invoiceLogoBase64: null,
      themePreference: 'light',
      fontScale: 1.0,
      arabicDigits: false,
      completed: <String>[],
      bookmarks: <String>[],
      lastRead: null,
      checklists: <String, List<bool>>{},
      trainingScores: <String, double>{},
      maintenanceDone: <String, String>{},
      notes: <String, String>{},
      quizScores: <String, double>{},
      projectType: '',
      rooms: 3,
      floors: 1,
      savedProjects: <SavedProject>[],
      activeProjectId: null,
      withEarthing: true,
      jobPlans: <JobPlan>[],
      onboardingDone: false,
    );

void main() {
  late String v1;
  late String v2;

  setUpAll(() {
    // العينات بتتولد من دوال الكتابة القديمة نفسها وتتحفظ في test/fixtures.
    final dir = Directory('test/fixtures');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final v1File = File('test/fixtures/backup_v1.json');
    final v2File = File('test/fixtures/backup_v2.json');
    if (!v1File.existsSync()) v1File.writeAsStringSync(_v1Sample());
    if (!v2File.existsSync()) v2File.writeAsStringSync(_v2Sample());
    v1 = v1File.readAsStringSync();
    v2 = v2File.readAsStringSync();
  });

  test('عينة v2: الشكل القديم اللي بيتولّد من fullBackupJson', () {
    final decoded = jsonDecode(v2) as Map<String, dynamic>;
    expect(decoded['version'], 2);
    expect((decoded['clients'] as List).length, 2);
    expect((decoded['invoices'] as List).length, 1);
    expect(decoded['settings']['invoiceTitle'], 'فاتورة مكتب النور');
  });

  test('v2 بتترقى لـv3 والأرقام والبيانات زي ما هي', () {
    final data = parseFullBackup(v2);
    expect(data, isNotNull);
    expect(data!.clients.length, 2);
    expect(data.jobs.length, 2);
    expect(data.payments.length, 2);
    expect(data.invoices.length, 1);
    expect(data.materials.length, 1);
    expect(data.calcRooms.length, 1);
    expect(data.calcMode, 'old');
    // الإعدادات اللي كانت في الملف القديم بتتحمل زي ما هي.
    expect(data.invoiceTitle, 'فاتورة مكتب النور');
    expect(data.professionalName, 'محمود حامد');
    expect(data.professionalPhone, '01000000000');
    expect(data.showLogoOnInvoice, false);
    expect(data.themePreference, 'dark');
    expect(data.fontScale, 1.2);
    expect(data.arabicDigits, true);
    // الأقسام اللي مكانتش موجودة في الشكل القديم بتبقى فاضية (بلا تخمين).
    expect(data.pointCounts, isEmpty);
    expect(data.pointPrices, isEmpty);
    expect(data.projectType, '');
    expect(data.rooms, 3);
    expect(data.floors, 1);
    expect(data.savedProjects, isEmpty);
    expect(data.jobPlans, isEmpty);
    expect(data.onboardingDone, false);
    expect(data.withEarthing, true);
    // تاريخ التصدير الأصلي بيتحفظ زي ما هو (مش وقت الترقية).
    final original = (jsonDecode(v2) as Map<String, dynamic>)['exportedAt'];
    expect(data.exportedAt, original);
    // الحسابات نفسها: المتفق 8000، المحصّل 1500، المتبقي 6500 + خامات 1000.
    expect(agreedTotalFor(data.jobs), 8000);
    expect(paidTotalFor(data.payments), 1500);
    expect(materialsTotalFor('c2', data.materials), 1000);
    expect(data.invoices.first.total, 1500);
    expect(data.materials.first.total, 1000);
  });

  test('v1 بتترقى لـv3: الفواتير والخامات فاضية والإعدادات افتراضية', () {
    final data = parseFullBackup(v1);
    expect(data, isNotNull);
    expect(data!.clients.length, 1);
    expect(data.jobs.length, 1);
    expect(data.payments.length, 1);
    expect(data.invoices, isEmpty);
    expect(data.materials, isEmpty);
    expect(data.calcMode, 'normal');
    expect(data.invoiceTitle, 'فاتورة أعمال كهرباء');
    expect(data.professionalName, 'محمود');
    expect(data.currencySymbol, 'ج.م');
    expect(data.themePreference, 'light');
    expect(data.fontScale, 1.0);
    // الأرقام: متفق 5000، مدفوع 1000، متبقي 4000.
    expect(agreedTotalFor(data.jobs), 5000);
    expect(clientRemaining(data.jobs, data.payments), 4000);
  });

  test('ملف تالف أو إصدار مجهول بيرجع null', () {
    expect(parseFullBackup('not json'), isNull);
    expect(parseFullBackup('{"version": 99}'), isNull);
    expect(parseFullBackup('{"version": 2}'), isNull);
    expect(
      parseFullBackup('{"version": 2, "clients": [], "jobs": []}'),
      isNull,
    );
  });

  test('عدّ العناصر اليتيمة بلا أي تعديل', () {
    final data = _data(
      jobs: <ClientJob>[_job('j1', 'c1', 1000), _job('j2', 'ghost', 700)],
      payments: <AccountPayment>[
        _pay('p1', 'c1', 200, jobId: 'j1'),
        _pay('p2', 'c1', 300, jobId: 'gone'),
        _pay('p3', 'ghost', 400),
      ],
      invoices: <Invoice>[
        _invoice('i1', 'c1', 900, jobId: 'j1'),
        _invoice('i2', 'c1', 800, jobId: 'gone'),
        _invoice('i3', 'ghost', 700),
      ],
      materials: <MaterialsList>[
        _materials('m1', 'c1', 500),
        _materials('m2', 'ghost', 600),
        _materials('m3', null, 300),
      ],
    );
    final orphans = countOrphans(data);
    expect(orphans.jobs, 1);
    expect(orphans.payments, 2); // عميل مش موجود + شغلانة مش موجودة
    expect(orphans.invoices, 2);
    expect(orphans.materials, 1);
    expect(orphans.total, 6);
    // العدّ ما بيمسحش حاجة.
    expect(data.jobs.length, 2);
    expect(data.payments.length, 3);
  });

  test('التنظيف: اللي عميله مش موجود بيتشال، واللي شغلانته بس هي '
      'المش موجودة يفضل من غير ربط، ومفيش مبلغ بيضيع', () {
    final data = _data(
      jobs: <ClientJob>[_job('j1', 'c1', 1000), _job('j2', 'ghost', 700)],
      payments: <AccountPayment>[
        _pay('p1', 'c1', 200, jobId: 'j1'),
        _pay('p2', 'c1', 300, jobId: 'gone'),
        _pay('p3', 'ghost', 400),
      ],
      invoices: <Invoice>[
        _invoice('i1', 'c1', 900, jobId: 'j1'),
        _invoice('i2', 'c1', 800, jobId: 'gone'),
        _invoice('i3', 'ghost', 700),
      ],
      materials: <MaterialsList>[
        _materials('m1', 'c1', 500),
        _materials('m2', 'ghost', 600),
        _materials('m3', null, 300),
      ],
    );
    final clean = pruneOrphans(data);
    expect(clean.jobs.length, 1);
    expect(clean.jobs.single.id, 'j1');
    expect(clean.payments.length, 2);
    // الدفعة اللي شغلانتها مش موجودة فضلت كدفعة عامة (المبلغ زي ما هو).
    final kept = clean.payments.firstWhere((p) => p.id == 'p2');
    expect(kept.jobId, isNull);
    expect(kept.amount, 300);
    expect(paidTotalFor(clean.payments), 500);
    expect(clean.invoices.length, 2);
    expect(clean.invoices.firstWhere((i) => i.id == 'i2').jobId, isNull);
    // الكشوف كلها فضلت: واحد لعميله، واتنين بقوا كشوف عامة (بلا عميل).
    expect(clean.materials.length, 3);
    // الكشف اللي عميله مش موجود بقى كشف عام (مش اتمسح).
    expect(clean.materials.firstWhere((m) => m.id == 'm2').clientId, isNull);
    expect(clean.materials.firstWhere((m) => m.id == 'm2').total, 600);
    // الأرقام على العميل السليم زي ما هي.
    expect(agreedTotalFor(clean.jobs), 1000);
    expect(clientRemaining(clean.jobs, clean.payments), 500);
    expect(countOrphans(clean).total, 0);
  });

  test('النسخة المنظفة بتترمّز وبتترجع تتقرا صح', () {
    final clean = pruneOrphans(_data(
      jobs: <ClientJob>[_job('j1', 'c1', 1000), _job('j2', 'ghost', 700)],
    ));
    final json = encodeFullBackup(clean);
    final back = parseFullBackup(json);
    expect(back, isNotNull);
    expect(back!.jobs.length, 1);
    expect(agreedTotalFor(back.jobs), 1000);
  });

  testWidgets('حوار العناصر اليتيمة بيقول الأرقام وبيرجع قرار المستخدم',
      (tester) async {
    bool? choice;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => ElevatedButton(
          onPressed: () async {
            choice = await askPruneOrphans(
              context,
              const BackupOrphans(
                  jobs: 1, payments: 2, invoices: 3, materials: 4),
            );
          },
          child: const Text('افتح'),
        ),
      ),
    ));
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(find.textContaining('10 عناصر يتيمة'), findsOneWidget);
    // الصيغة بقت بقاعدة العد العربي (counts.dart): 1 مفرد، 2 مثنى، 3-10 جمع.
    expect(find.textContaining('شغلانة واحدة'), findsOneWidget);
    expect(find.textContaining('دفعتين'), findsOneWidget);
    expect(find.textContaining('3 فواتير'), findsOneWidget);
    expect(find.textContaining('4 كشوف خامات'), findsOneWidget);
    await tester.tap(find.text('نضّفهم'));
    await tester.pumpAndSettle();
    expect(choice, true);

    // «سيبهم زي ما هم» بترجع false (يستورد زي ما هو).
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('سيبهم زي ما هم'));
    await tester.pumpAndSettle();
    expect(choice, false);
  });
}
