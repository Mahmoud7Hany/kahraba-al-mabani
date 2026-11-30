// load_protection_test.dart — حماية التحميل والمسح:
// (1) قيمة مخزنة تالفة لا توقّع التطبيق أبداً (لا شاشة بيضاء):
//     load() ترجع افتراضياً وتسجّل المشكلة في loadIssues.
// (2) مسح البيانات يمسح مفاتيح كهرباء المباني فقط — مفتاح
//     تطبيق آخر على نفس النطاق ينجو.
// (3) حقول الإعدادات تتزامن تلقائياً بعد الاستعادة.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/app/theme.dart';
import 'package:kahraba_al_mabani/core/accounts.dart';
import 'package:kahraba_al_mabani/core/backup.dart';
import 'package:kahraba_al_mabani/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _freshState(
    [Map<String, Object> initial = const <String, Object>{}]) async {
  SharedPreferences.setMockInitialValues(initial);
  final state = AppState();
  await state.load();
  return state;
}

void main() {
  group('التحميل مع قيم تالفة', () {
    test('JSON تالف في عدة مفاتيح لا يرمي ويعيد الافتراضي', () async {
      final state = await _freshState(<String, Object>{
        'invoices': '{bad json',
        'accountClients': 'not json at all',
        'calcItems': '[{"id":',
        'checklists': '{"x": "not a list"}',
        'notes': '[1,2,3]',
        'quizScores': '{"q1": "not a number"}',
        'jobs': '[[[[',
      });
      // load() لم ترمِ — وصلنا هنا أصلاً — والبيانات افتراضية
      expect(state.invoices, isEmpty);
      expect(state.accountClients, isEmpty);
      expect(state.calcItems, isNotEmpty); // الافتراضية ترجع
      expect(state.checklists, isEmpty);
      expect(state.notes, isEmpty);
      expect(state.quizScores, isEmpty);
      expect(state.jobs, isEmpty);
    });

    test('أرقام تالفة (NaN / خارج المدى) تُصلح وتُسجَّل', () async {
      final state = await _freshState(<String, Object>{
        'fontScale': double.nan,
        'rooms': -5,
        'floors': 0,
      });
      expect(state.fontScale, 1.0);
      expect(state.rooms, 3);
      expect(state.floors, 1);
      expect(state.hadLoadIssues, isTrue);
      expect(state.loadIssues, contains('fontScale'));
      expect(state.loadIssues, contains('rooms'));
      expect(state.loadIssues, contains('floors'));
      // إخفاء الرسالة يمسح القائمة
      state.dismissLoadIssues();
      expect(state.hadLoadIssues, isFalse);
    });

    test('قيم سليمة لا تسجّل أي مشكلة', () async {
      final state = await _freshState(<String, Object>{
        'fontScale': 1.2,
        'rooms': 4,
        'floors': 2,
        'invoiceTitle': 'فاتورة اختبار',
      });
      expect(state.fontScale, 1.2);
      expect(state.rooms, 4);
      expect(state.floors, 2);
      expect(state.invoiceTitle, 'فاتورة اختبار');
      expect(state.hadLoadIssues, isFalse);
    });
  });

  group('مسح البيانات بمفاتيح التطبيق فقط', () {
    test('مفتاح تطبيق آخر على نفس النطاق ينجو من المسح', () async {
      final state = await _freshState(<String, Object>{
        'invoiceTitle': 'فاتورة قديمة',
        'invoices': '[]',
        // مفاتيح تطبيق آخر (مثل تطبيق الشات) على نفس النطاق:
        'chatAppKey': 'keep-me',
        'firebase:authUser': 'keep-me-too',
      });
      await state.clearAllAppData();
      final prefs = await SharedPreferences.getInstance();
      // مفاتيح التطبيق الآخر سليمة
      expect(prefs.getString('chatAppKey'), 'keep-me');
      expect(prefs.getString('firebase:authUser'), 'keep-me-too');
      // مفاتيح كهرباء المباني اتمسحت
      expect(prefs.getString('invoiceTitle'), isNull);
      expect(prefs.getString('invoices'), isNull);
      // والحالة رجعت للافتراضي
      expect(state.invoiceTitle, 'فاتورة أعمال كهرباء');
      expect(state.accountClients, isEmpty);
    });

    test('قائمة المفاتيح تغطي كل ما يحفظه التطبيق', () async {
      final state = await _freshState();
      // غيّر عدة قيم فيحفظها _save في التخزين
      state.setFontScale(1.2);
      state.saveInvoiceSettings(title: 'فاتورة تغطية');
      state.addAccountClient(AccountClient(
        id: 'c1',
        name: 'عميل تغطية',
        phone: '01000000001',
        createdAt: '2026-11-01',
        updatedAt: '2026-11-01',
      ));
      // _save غير متزامن (fire-and-forget) — انتظر تفريغه في التخزين
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getKeys();
      expect(stored, isNotEmpty);
      for (final key in stored) {
        expect(AppState.appPrefsKeys, contains(key),
            reason: 'مفتاح يحفظه التطبيق لكنه ليس في appPrefsKeys: $key');
      }
    });
  });

  group('حقول الإعدادات بعد الاستعادة', () {
    testWidgets('عنوان الفاتورة في الحقل يتحدث لوحده بعد الاستعادة',
        (tester) async {
      final state = await _freshState(<String, Object>{
        'invoiceTitle': 'فاتورة قديمة',
      });
      tester.view.physicalSize = const Size(800, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(dark: false),
        home: Scaffold(body: SettingsPage(state: state)),
      ));
      await tester.pumpAndSettle();

      String fieldText(int index) => tester
          .widget<TextField>(find.byType(TextField).at(index))
          .controller
          ?.text ?? '';
      // أول حقل نص هو عنوان الفاتورة
      expect(fieldText(0), 'فاتورة قديمة');

      // نسخة احتياطية من حالة أخرى عنوانها مختلف، ثم استعادة
      final source = await _freshState();
      source.saveInvoiceSettings(title: 'فاتورة جديدة مستعادة');
      final parsed = parseFullBackup(source.fullBackupJsonString());
      expect(parsed, isNotNull);
      state.restoreFullBackup(parsed!);
      await tester.pumpAndSettle();

      expect(fieldText(0), 'فاتورة جديدة مستعادة');
    });
  });
}
