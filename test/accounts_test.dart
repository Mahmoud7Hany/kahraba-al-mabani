// accounts_test.dart — اختبارات قسم الحسابات
// المتبقي، الإجماليات، التقارير الشهرية، الخامات على الحساب،
// حالة العميل، الأرشيف، النسخ الاحتياطي، وعدم المسح بالغلط.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/core/accounts.dart';
import 'package:kahraba_al_mabani/core/calculator.dart';
import 'package:shared_preferences/shared_preferences.dart';

AccountClient _client(String id, String name) => AccountClient(
      id: id,
      name: name,
      phone: '0100000000${id.substring(1)}',
      createdAt: '2026-11-01',
      updatedAt: '2026-11-01',
    );

ClientJob _job(
  String id,
  String clientId,
  double agreed, {
  String date = '2026-11-10',
  JobType type = JobType.finishing,
  JobStatus status = JobStatus.done,
}) =>
    ClientJob(
      id: id,
      clientId: clientId,
      description: 'شغلانة $id',
      date: date,
      type: type,
      agreedPrice: agreed,
      status: status,
    );

AccountPayment _pay(
  String id,
  String clientId,
  double amount, {
  String? jobId,
  String date = '2026-11-15',
}) =>
    AccountPayment(
      id: id,
      clientId: clientId,
      jobId: jobId,
      date: date,
      amount: amount,
      method: PaymentMethod.cash,
    );

void main() {
  test('المتبقي لا يقل عن صفر أبداً', () {
    expect(remainingFor(1000, 1500), 0);
    expect(remainingFor(1000, 400), 600);
    expect(remainingFor(0, 0), 0);
  });

  test('متبقي العميل: متفق الشغلانات ناقص كل الدفعات', () {
    final jobs = <ClientJob>[_job('j1', 'c1', 5000), _job('j2', 'c1', 3000)];
    final payments = <AccountPayment>[_pay('p1', 'c1', 2000)];
    expect(agreedTotalFor(jobs), 8000);
    expect(paidTotalFor(payments), 2000);
    expect(clientRemaining(jobs, payments), 6000);
  });

  test('متبقي الشغلانة: دفعاتها المخصَّصة فقط', () {
    final job = _job('j1', 'c1', 5000);
    final payments = <AccountPayment>[
      _pay('p1', 'c1', 2000, jobId: 'j1'),
      _pay('p2', 'c1', 1000), // دفعة عامة — لا تخصم من الشغلانة
    ];
    expect(jobReceived('j1', payments), 2000);
    expect(jobRemaining(job, payments), 3000);
    // لكن متبقي العميل الكلي يخصم كل الدفعات
    expect(clientRemaining([job], payments), 2000);
  });

  test('الخامات على الحساب تدخل في متبقي العميل', () {
    final jobs = <ClientJob>[_job('j1', 'c1', 5000)];
    final payments = <AccountPayment>[_pay('p1', 'c1', 1000)];
    final materials = <MaterialsList>[
      MaterialsList(
        id: 'm1',
        clientId: 'c1',
        date: '2026-11-12',
        mode: 'supplier',
        items: <MaterialItem>[
          MaterialItem(name: 'سلك', qty: 2, unitPrice: 500),
        ],
        createdAt: '2026-11-12',
      ),
      MaterialsList(
        id: 'm2',
        clientId: 'c1',
        date: '2026-11-12',
        mode: 'customer', // الزبون يشتريها — بلا أسعار ولا تدخل في الحساب
        items: <MaterialItem>[
          MaterialItem(name: 'لمبة', qty: 5),
        ],
        createdAt: '2026-11-12',
      ),
    ];
    // متفق: 5000 شغل + 1000 خامات = 6000، مستلم 1000، متبقٍّ 5000
    expect(materialsTotalFor('c1', materials), 1000);
    expect(supplierMaterialsTotal(materials), 1000);
    expect(
      clientRemaining(jobs, payments,
          materials: materials, clientId: 'c1'),
      5000,
    );
    final totals = accountsTotals(jobs, payments, materials: materials);
    expect(totals.agreed, 6000);
    expect(totals.collected, 1000);
    expect(totals.remaining, 5000);
  });

  test('التقرير الشهري: شغلانات الشهر والمحصّل والمتبقي', () {
    final jobs = <ClientJob>[
      _job('j1', 'c1', 5000, date: '2026-11-05'),
      _job('j2', 'c1', 3000, date: '2026-11-20'),
      _job('j3', 'c2', 4000, date: '2026-10-10'), // شهر آخر
    ];
    final payments = <AccountPayment>[
      _pay('p1', 'c1', 2000, jobId: 'j1', date: '2026-11-15'),
      _pay('p2', 'c1', 500, date: '2026-10-20'), // شهر آخر
    ];
    final report = monthlyReport(jobs, payments, '2026-11');
    expect(report.jobCount, 2);
    expect(report.agreed, 8000);
    expect(report.collected, 2000);
    // متبقي شغلانات الشهر: j1 = 3000، j2 = 3000
    expect(report.remaining, 6000);
    final months = availableMonths(jobs, payments);
    expect(months.first, '2026-11');
    expect(months, contains('2026-10'));
  });

  test('حالة العميل: مخلّص / له رصيد / متأخر', () {
    // مخلّص: دفع كل المتفق عليه
    expect(
      clientStatus(
        [_job('j1', 'c1', 1000)],
        [_pay('p1', 'c1', 1000, jobId: 'j1')],
      ),
      ClientStatus.settled,
    );
    // له رصيد: شغلانة حديثة بمتبقٍّ
    expect(
      clientStatus(
        [_job('j1', 'c1', 1000, date: '2026-11-28')],
        <AccountPayment>[],
        now: DateTime(2026, 11, 30),
      ),
      ClientStatus.balance,
    );
    // متأخر: شغلانة بمتبقٍّ مرّ عليها أكثر من 30 يوماً
    expect(
      clientStatus(
        [_job('j1', 'c1', 1000, date: '2026-10-01')],
        <AccountPayment>[],
        now: DateTime(2026, 11, 30),
      ),
      ClientStatus.overdue,
    );
    // بلا شغلانات: مخلّص (لا رصيد عليه)
    expect(
      clientStatus(<ClientJob>[], <AccountPayment>[]),
      ClientStatus.settled,
    );
  });

  test('الأرشيف: 30 يوماً ثم ينتهي', () {
    expect(
      trashExpired('2026-10-01T00:00:00',
          now: DateTime(2026, 11, 30)),
      true,
    );
    expect(
      trashExpired('2026-11-20T00:00:00',
          now: DateTime(2026, 11, 30)),
      false,
    );
    expect(
      trashDaysLeft('2026-11-20T00:00:00', now: DateTime(2026, 11, 30)),
      20,
    );
  });

  test('فلترة العملاء: بحث وحالة', () {
    final clients = <AccountClient>[
      _client('c1', 'أحمد'),
      _client('c2', 'محمد'),
    ];
    final jobs = <ClientJob>[_job('j1', 'c1', 1000)];
    final payments = <AccountPayment>[];
    expect(
      filterClients(clients, jobs, payments, query: 'أحمد').length,
      1,
    );
    expect(
      filterClients(clients, jobs, payments, query: '01000000002').length,
      1,
    );
    expect(
      filterClients(clients, jobs, payments,
              status: ClientStatus.balance)
          .length,
      1,
    );
    expect(
      filterClients(clients, jobs, payments,
              status: ClientStatus.settled)
          .length,
      1,
    );
  });

  test('فواتير الشهر: عددها وإجماليها', () {
    final invoices = <Invoice>[
      Invoice(
        id: 'i1',
        clientId: 'c1',
        date: '2026-11-05',
        kind: 'points',
        total: 2000,
        createdAt: '2026-11-05',
      ),
      Invoice(
        id: 'i2',
        clientId: 'c1',
        date: '2026-11-20',
        kind: 'items',
        total: 1500,
        createdAt: '2026-11-20',
      ),
      Invoice(
        id: 'i3',
        clientId: 'c1',
        date: '2026-10-01',
        kind: 'points',
        total: 9000,
        createdAt: '2026-10-01',
      ),
    ];
    final month = invoicesForMonth(invoices, '2026-11');
    expect(month.count, 2);
    expect(month.total, 3500);
  });

  test('JSON: فاتورة وكشف خامات — حفظ واسترجاع', () {
    final invoice = Invoice(
      id: 'i1',
      clientId: 'c1',
      jobId: 'j1',
      date: '2026-11-10',
      kind: 'points',
      lines: <InvoiceLine>[
        InvoiceLine(group: 'صالة', label: 'نقطة إنارة', qty: 4, unitPrice: 150),
      ],
      total: 600,
      createdAt: '2026-11-10',
    );
    final restored = invoicesFromJson(invoicesToJson([invoice]));
    expect(restored.length, 1);
    expect(restored.first.total, 600);
    expect(restored.first.lines.first.qty, 4);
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
    final restoredLists =
        materialsListsFromJson(materialsListsToJson([list]));
    expect(restoredLists.length, 1);
    expect(restoredLists.first.total, 1000);
    expect(restoredLists.first.items.first.brand, 'السويدي');
  });

  test('النسخة الاحتياطية v2: تصدير واستيراد، والفاسدة ترجع null', () {
    final json = fullBackupJson(
      clients: [_client('c1', 'أحمد')],
      jobs: [_job('j1', 'c1', 5000)],
      payments: [_pay('p1', 'c1', 1000)],
      log: <ChangeLogEntry>[],
      invoices: <Invoice>[],
      materials: <MaterialsList>[],
      calcItems: defaultCalcItems,
      calcRooms: <CalcRoom>[],
      calcMode: 'normal',
      calcMeta: <String, dynamic>{},
      settings: <String, dynamic>{'currencySymbol': 'ج.م'},
    );
    final parsed = parseAccountsBackup(json);
    expect(parsed, isNotNull);
    expect(parsed!.clients.length, 1);
    expect(parsed.jobs.length, 1);
    expect(parsed.settings['currencySymbol'], 'ج.م');
    expect(parseAccountsBackup('not json'), isNull);
    expect(parseAccountsBackup('{"version": 99}'), isNull);
    // v1 القديمة (بلا فواتير وخامات) تُقبل أيضاً
    final v1 = accountsBackupJson(
      [_client('c1', 'أحمد')],
      [_job('j1', 'c1', 5000)],
      [_pay('p1', 'c1', 1000)],
      <ChangeLogEntry>[],
    );
    final parsedV1 = parseAccountsBackup(v1);
    expect(parsedV1, isNotNull);
    expect(parsedV1!.invoices, isEmpty);
    expect(parsedV1.materials, isEmpty);
  });

  test('عدم المسح بالغلط: الاستيراد دمج — لا يمسح ولا يكرر', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = AppState();
    await state.load();
    final original = _client('c1', 'أحمد');
    state.addAccountClient(original);
    state.addClientJob(_job('j1', 'c1', 5000));
    // نسخة فيها نفس العميل (مكرر) + عميل جديد
    state.importAccountsBackup(
      clients: [_client('c1', 'أحمد'), _client('c2', 'محمد')],
      jobs: [_job('j1', 'c1', 5000), _job('j2', 'c2', 3000)],
      payments: <AccountPayment>[],
      log: <ChangeLogEntry>[],
    );
    expect(state.accountClients.length, 2);
    expect(state.accountJobs.length, 2);
    expect(
      state.accountClients.where((c) => c.id == 'c1').length,
      1,
    );
  });

  test('عدم المسح بالغلط: حذف العميل ينقله للأرشيف ويُستعاد كاملاً',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = AppState();
    await state.load();
    state.addAccountClient(_client('c1', 'أحمد'));
    state.addClientJob(_job('j1', 'c1', 5000));
    state.addAccountPayment(_pay('p1', 'c1', 1000, jobId: 'j1'));
    state.deleteAccountClient('c1');
    expect(state.accountClients, isEmpty);
    expect(state.accountJobs, isEmpty);
    expect(state.accountPayments, isEmpty);
    expect(state.accountTrash.length, 1);
    final restored =
        state.restoreTrashEntry(state.accountTrash.first.id);
    expect(restored, true);
    expect(state.accountClients.length, 1);
    expect(state.accountJobs.length, 1);
    expect(state.accountPayments.length, 1);
    expect(state.accountTrash, isEmpty);
  });
}
