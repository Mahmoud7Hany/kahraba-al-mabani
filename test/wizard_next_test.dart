// wizard_next_test.dart — اختبارات انحدار لمعالج الفاتورة
// (عطل 2026-11-30: زر «التالي» كان لا يعمل على الويب لأن النقر على
// نص عربي داخل الزرار بيوقّع hit-test النص في محرك Flutter للويب،
// والإصلاح لفّ نصوص الأزرار بـ IgnorePointer — منطق الانتقال نفسه
// يُختبر هنا، وعطل المحرك لا يتكرر في بيئة widget test).
// كمان يغطي حوار «عميل جديد»: الحفظ يقفل الحوار ويختار العميل
// من غير خطأ كنترولر متكنسل (عطل ثانٍ في نفس التدفق).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/app/theme.dart';
import 'package:kahraba_al_mabani/core/accounts.dart';
import 'package:kahraba_al_mabani/features/billing/invoice_wizard_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _freshState() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final state = AppState();
  await state.load();
  return state;
}

Future<void> _pumpWizard(WidgetTester tester, AppState state) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ListenableBuilder(
      listenable: state,
      builder: (context, _) => MaterialApp(
        theme: buildTheme(dark: false),
        home: InvoiceWizardPage(state: state, initialKind: 'points'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('التالي من غير عميل يعرض رسالة واضحة ولا يرمي استثناء',
      (tester) async {
    final state = await _freshState();
    await _pumpWizard(tester, state);
    expect(find.text('1 — العميل'), findsOneWidget);
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('اختار عميلاً أولاً أو أضف عميلاً جديداً'),
        findsOneWidget);
    expect(find.text('1 — العميل'), findsOneWidget);
  });

  testWidgets('التالي مع عميل مختار ينقل للخطوة 2', (tester) async {
    final state = await _freshState();
    state.addAccountClient(AccountClient(
      id: 'c1',
      name: 'عميل الاختبار',
      phone: '01000000001',
      createdAt: '2026-11-30',
      updatedAt: '2026-11-30',
    ));
    await _pumpWizard(tester, state);
    // اختيار العميل من القائمة
    await tester.tap(find.text('عميل الاختبار'));
    await tester.pumpAndSettle();
    expect(find.text('تغيير'), findsOneWidget);
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('2 — الغرف والنقاط'), findsOneWidget);
  });

  testWidgets('حوار عميل جديد: الحفظ يقفل الحوار ويختار العميل',
      (tester) async {
    final state = await _freshState();
    await _pumpWizard(tester, state);
    await tester.tap(find.text('عميل جديد'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    final dialogFields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    expect(dialogFields, findsNWidgets(4));
    await tester.enterText(dialogFields.first, 'عميل الحوار');
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // الحوار اتقفل والعميل اتختار في المعالج
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('عميل الحوار'), findsOneWidget);
    expect(find.text('تغيير'), findsOneWidget);
  });
}
