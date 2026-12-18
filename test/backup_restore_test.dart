// backup_restore_test.dart — اختبارات النسخة الاحتياطية الكاملة (v3):
// التصدير (كل الأقسام)، الاستعادة (استبدال كامل)، والملفات
// الفاسدة/الخاطئة/الناقصة (لا تغيّر شيئاً)، وزرّا الإعدادات.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/app/theme.dart';
import 'package:kahraba_al_mabani/core/accounts.dart';
import 'package:kahraba_al_mabani/core/backup.dart';
import 'package:kahraba_al_mabani/core/calculator.dart';
import 'package:kahraba_al_mabani/core/jobs.dart';
import 'package:kahraba_al_mabani/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

AccountClient _client(String id, String name) => AccountClient(
      id: id,
      name: name,
      phone: '0100000000${id.substring(1)}',
      createdAt: '2026-11-01',
      updatedAt: '2026-11-01',
    );

ClientJob _job(String id, String clientId, double agreed) => ClientJob(
      id: id,
      clientId: clientId,
      description: 'شغلانة $id',
      date: '2026-11-10',
      type: JobType.finishing,
      agreedPrice: agreed,
      status: JobStatus.done,
    );

AccountPayment _pay(String id, String clientId, double amount) =>
    AccountPayment(
      id: id,
      clientId: clientId,
      date: '2026-11-15',
      amount: amount,
      method: PaymentMethod.cash,
    );

Future<AppState> _freshState(
    [Map<String, Object> initial = const <String, Object>{}]) async {
  SharedPreferences.setMockInitialValues(initial);
  final state = AppState();
  await state.load();
  return state;
}

/// حالة غنية بالبيانات: عملاء وشغلانات ودفعات وفاتورة وكشف
/// خامات وغرفة ونظام تسعير قديم وإعدادات وتقدم — لاختبار التصدير.
Future<AppState> _seededState() async {
  final state = await _freshState(<String, Object>{
    'checklists': '{"chk1":[true,false]}',
  });
  state.importAccountsBackup(
    clients: <AccountClient>[_client('c1', 'أحمد'), _client('c2', 'محمد')],
    jobs: <ClientJob>[_job('j1', 'c1', 5000), _job('j2', 'c2', 3000)],
    payments: <AccountPayment>[_pay('p1', 'c1', 1000)],
    log: <ChangeLogEntry>[],
    invoices: <Invoice>[
      Invoice(
        id: 'inv1',
        clientId: 'c1',
        jobId: 'j1',
        date: '2026-11-20',
        kind: 'points',
        lines: <InvoiceLine>[
          InvoiceLine(
              group: 'صالة', label: 'نقطة إنارة', qty: 2, unitPrice: 150),
        ],
        total: 300,
        createdAt: '2026-11-20',
      ),
    ],
    materials: <MaterialsList>[
      MaterialsList(
        id: 'm1',
        clientId: 'c1',
        date: '2026-11-18',
        mode: 'supplier',
        items: <MaterialItem>[
          MaterialItem(name: 'سلك 3مم', qty: 2, brand: 'السويدي',
              unitPrice: 400),
        ],
        createdAt: '2026-11-18',
      ),
    ],
    calcItems: defaultCalcItems,
    calcRooms: <CalcRoom>[
      CalcRoom(id: 'r1', name: 'صالة', counts: <String, int>{'c1': 5}),
    ],
    calcMode: 'old',
    calcMeta: <String, dynamic>{'note': 'اختبار'},
    settings: <String, dynamic>{'currencySymbol': 'ج.م'},
  );
  state.setThemePreference('dark');
  state.saveInvoiceSettings(
    title: 'فاتورة اختبار',
    professionalName: 'كهربائي اختبار',
    professionalPhone: '01012345678',
  );
  state.setPointCount('c1', 5);
  state.setPointPrice('c1', 150);
  state.saveCalcInputs('calc_x', <String, double>{'a': 2.5});
  state.setLastEstimate(<String, dynamic>{'total': 1000});
  state.saveBillingForm(<String, dynamic>{'customer': 'أحمد'});
  state.markChapterCompleted('v1-c1');
  state.toggleBookmark('v2-c1');
  state.setLastRead('v1-c1');
  state.saveNote('n1', 'ملاحظة اختبار');
  state.saveQuizScore('q1', 80);
  state.saveTrainingScore('t1', 90);
  state.markMaintenanceDone('m1');
  state.setProject('شقة', 4, 2);
  state.addJob(JobPlan(
    id: 'plan1',
    type: 'شقة',
    customerName: 'أحمد',
    phone: '01000000001',
    address: 'القاهرة',
    scope: 'تأسيس',
    totalPrice: 20000,
    downPayment: 5000,
    startDate: '2026-11-01',
    durationDays: 30,
    stageDone: <bool>[false, false],
    handoverDone: <bool>[false],
    notes: '',
    createdAt: '2026-11-01',
  ));
  // عميل محذوف → يدخل الأرشيف
  state.addAccountClient(_client('c9', 'محذوف'));
  state.deleteAccountClient('c9');
  return state;
}

void main() {
  test('اسم ملف النسخة فيه التاريخ', () {
    expect(backupFileName(DateTime(2026, 11, 30)),
        'kahraba-backup-2026-11-30.json');
    expect(backupFileName(DateTime(2026, 1, 5)), 'kahraba-backup-2026-01-05.json');
  });

  test('التصدير v3: كل الأقسام موجودة وبقيمها', () async {
    final state = await _seededState();
    final decoded =
        jsonDecode(state.fullBackupJsonString()) as Map<String, dynamic>;
    expect(decoded['format'], 'kahraba-backup');
    expect(decoded['version'], 3);
    expect(decoded['exportedAt'], isA<String>());
    for (final section in <String>[
      'accounts',
      'calculator',
      'settings',
      'progress',
      'app',
    ]) {
      expect(decoded[section], isA<Map<String, dynamic>>(),
          reason: 'قسم $section ناقص');
    }
    final accounts = decoded['accounts'] as Map<String, dynamic>;
    expect((accounts['clients'] as List).length, 2);
    expect((accounts['clients'] as List).first['name'], 'أحمد');
    expect((accounts['jobs'] as List).length, 2);
    expect((accounts['payments'] as List).length, 1);
    expect((accounts['invoices'] as List).length, 1);
    expect((accounts['materials'] as List).length, 1);
    expect((accounts['trash'] as List).length, 1);
    final calculator = decoded['calculator'] as Map<String, dynamic>;
    expect(calculator['calcMode'], 'old');
    expect((calculator['calcRooms'] as List).length, 1);
    expect((calculator['calcItems'] as List).length, defaultCalcItems.length);
    expect((calculator['pointCounts'] as Map)['c1'], 5);
    final settings = decoded['settings'] as Map<String, dynamic>;
    expect(settings['themePreference'], 'dark');
    expect(settings['professionalName'], 'كهربائي اختبار');
    expect(settings['professionalPhone'], '01012345678');
    expect(settings['currencySymbol'], 'ج.م');
    final progress = decoded['progress'] as Map<String, dynamic>;
    expect((progress['completed'] as List), contains('v1-c1'));
    expect((progress['bookmarks'] as List), contains('v2-c1'));
    expect(progress['lastRead'], 'v1-c1');
    expect((progress['checklists'] as Map)['chk1'], <dynamic>[true, false]);
    expect((progress['notes'] as Map)['n1'], 'ملاحظة اختبار');
    final app = decoded['app'] as Map<String, dynamic>;
    expect(app['projectType'], 'شقة');
    expect(app['rooms'], 4);
    expect(app['floors'], 2);
    expect((app['jobs'] as List).length, 1);
    expect(app['onboardingDone'], isFalse);
  });

  test('التصدير: أرقام غير منتهية (NaN/Infinity) تُعقَّم ولا تفشل التصدير',
      () async {
    final state = await _seededState();
    // رقم تالف في بيانات حقيقية (مثلاً قسمة على صفر في حساب قديم):
    // jsonEncode يرمي عليه، فالتصدير كان يفشل كله بلا ملف.
    state.setPointPrice('c1', double.nan);
    state.saveCalcInputs('calc_x', <String, double>{'a': double.infinity});
    state.setLastEstimate(<String, dynamic>{'total': double.nan});
    late final String exported;
    expect(() => exported = state.fullBackupJsonString(), returnsNormally);
    final decoded = jsonDecode(exported) as Map<String, dynamic>;
    final calculator = decoded['calculator'] as Map<String, dynamic>;
    expect((calculator['pointPrices'] as Map)['c1'], 0.0);
    expect(
        ((calculator['calcInputs'] as Map)['calc_x'] as Map)['a'], 0.0);
    expect((calculator['lastEstimate'] as Map)['total'], 0.0);
  });

  test('الاستعادة: كل البيانات ترجع بعد المسح (استبدال)', () async {
    final source = await _seededState();
    final exported = source.fullBackupJsonString();
    final parsed = parseFullBackup(exported);
    expect(parsed, isNotNull);

    final target = await _freshState();
    // بيانات مختلفة أصلاً في الهدف — يجب أن تُستبدل لا أن تُدمج
    target.addAccountClient(_client('zz', 'غريب'));
    target.restoreFullBackup(parsed!);

    expect(target.accountClients.length, 2);
    expect(target.accountClients.map((c) => c.name),
        containsAll(<String>['أحمد', 'محمد']));
    expect(target.accountClients.where((c) => c.id == 'zz'), isEmpty);
    expect(target.accountJobs.length, 2);
    expect(target.accountPayments.length, 1);
    expect(target.invoices.length, 1);
    expect(target.invoices.first.total, 300);
    expect(target.materialsLists.length, 1);
    expect(target.materialsLists.first.items.first.brand, 'السويدي');
    expect(target.accountTrash.length, 1);
    expect(target.calcRooms.length, 1);
    expect(target.calcRooms.first.name, 'صالة');
    expect(target.calcItems.length, defaultCalcItems.length);
    expect(target.calcMode, PricingMode.old);
    expect(target.calcMeta['note'], 'اختبار');
    expect(target.pointCounts['c1'], 5);
    expect(target.pointPrices['c1'], 150);
    expect(target.themePreference, 'dark');
    expect(target.darkMode, isTrue);
    expect(target.professionalName, 'كهربائي اختبار');
    expect(target.professionalPhone, '01012345678');
    expect(target.currencySymbol, 'ج.م');
    expect(target.completedChapters, contains('v1-c1'));
    expect(target.bookmarks, contains('v2-c1'));
    expect(target.lastReadChapter, 'v1-c1');
    expect(target.checklists['chk1'], <bool>[true, false]);
    expect(target.notes['n1'], 'ملاحظة اختبار');
    expect(target.quizScores['q1'], 80);
    expect(target.projectType, 'شقة');
    expect(target.rooms, 4);
    expect(target.floors, 2);
    expect(target.jobs.length, 1);
    expect(target.jobs.first.customerName, 'أحمد');
  });

  test('ملف JSON تالف يرجع null ولا يغيّر شيئاً', () async {
    final state = await _seededState();
    final beforeClients =
        state.accountClients.map((c) => c.id).toList();
    final beforeInvoices = state.invoices.length;
    for (final bad in <String>['', 'not json', '{bad json', '{"a": 1,']) {
      final parsed = parseFullBackup(bad);
      expect(parsed, isNull, reason: 'كان يجب رفض: $bad');
      if (parsed != null) state.restoreFullBackup(parsed);
    }
    expect(state.accountClients.map((c) => c.id).toList(), beforeClients);
    expect(state.invoices.length, beforeInvoices);
  });

  test('بنية خاطئة ترجع null ولا تغيّر شيئاً', () async {
    final state = await _seededState();
    final before = state.accountClients.length;
    const badInputs = <String>[
      '[]',
      '{"version": 3}',
      '{"format": "kahraba-backup", "version": 3}',
      '{"format": "other", "version": 3, "accounts": {}, '
          '"calculator": {}, "settings": {}, "progress": {}, "app": {}}',
      '{"format": "kahraba-backup", "version": 2, "accounts": {}, '
          '"calculator": {}, "settings": {}, "progress": {}, "app": {}}',
    ];
    for (final bad in badInputs) {
      expect(parseFullBackup(bad), isNull, reason: 'كان يجب رفض: $bad');
    }
    expect(state.accountClients.length, before);
  });

  test('ملف ناقص حقول يرجع null ولا يغيّر شيئاً', () async {
    final state = await _seededState();
    final exported = state.fullBackupJsonString();
    Map<String, dynamic> decoded() =>
        jsonDecode(exported) as Map<String, dynamic>;

    final noSettings = decoded()..remove('settings');
    expect(parseFullBackup(jsonEncode(noSettings)), isNull);

    final noProgress = decoded()..remove('progress');
    expect(parseFullBackup(jsonEncode(noProgress)), isNull);

    final noApp = decoded()..remove('app');
    expect(parseFullBackup(jsonEncode(noApp)), isNull);

    final clientNoId = decoded();
    (clientNoId['accounts']['clients'] as List)
        .first
        .remove('id');
    expect(parseFullBackup(jsonEncode(clientNoId)), isNull);

    final jobNoClient = decoded();
    (jobNoClient['accounts']['jobs'] as List).first.remove('clientId');
    expect(parseFullBackup(jsonEncode(jobNoClient)), isNull);

    final noTheme = decoded();
    (noTheme['settings'] as Map<String, dynamic>)
        .remove('themePreference');
    expect(parseFullBackup(jsonEncode(noTheme)), isNull);

    final badMode = decoded();
    badMode['calculator']['calcMode'] = 'weird';
    expect(parseFullBackup(jsonEncode(badMode)), isNull);

    final badTheme = decoded();
    badTheme['settings']['themePreference'] = 'pink';
    expect(parseFullBackup(jsonEncode(badTheme)), isNull);

    final clientBadType = decoded();
    (clientBadType['accounts']['clients'] as List).first['id'] = 123;
    expect(parseFullBackup(jsonEncode(clientBadType)), isNull);

    // البيانات الحالية لم تتغير إطلاقاً
    expect(state.accountClients.length, 2);
    expect(state.accountClients.first.name, 'أحمد');
    expect(state.invoices.length, 1);
  });

  testWidgets('صفحة الإعدادات: زرّا النسخة الاحتياطية بالاسم الصحيح',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = AppState();
    await state.load();
    // شاشة اختبار طويلة حتى تُبنى كل بلاطات ListView الكسول دفعة واحدة
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(dark: false),
      // SettingsPage بلا Scaffold داخلي — الصدفة (shell) توفره في التطبيق
      home: Scaffold(body: SettingsPage(state: state)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('نسخة كاملة (كل البيانات)'), findsOneWidget);
    expect(find.text('استعادة كاملة (بتستبدل كل حاجة)'), findsOneWidget);
    expect(find.text('استعادة نسخة احتياطية'), findsNothing);
    expect(find.text('نسخة احتياطية كاملة'), findsNothing);
  });
}
