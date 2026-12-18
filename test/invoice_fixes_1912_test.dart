// اختبارات عيبي الفاتورة (19/12/2026):
// عيب 1: فاتورة 500 كانت بتتحفظ بسعر متفق عليه 0 فتظهر «مخلّصة».
// عيب 2: اسم البند كان بيضيع بعد الحفظ.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/app/theme.dart';
import 'package:kahraba_al_mabani/core/accounts.dart';
import 'package:kahraba_al_mabani/features/billing/invoice_wizard_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _stateWithClient() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final state = AppState();
  await state.load();
  state.addAccountClient(AccountClient(
    id: 'cli-1',
    name: 'أحمد السيد',
    phone: '01000000000',
    createdAt: DateTime.now().toIso8601String(),
    updatedAt: DateTime.now().toIso8601String(),
  ));
  return state;
}

void main() {
  testWidgets('فاتورة بندين 2×250 = 500: السعر المتفق عليه 500 والاسم محفوظ',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = await _stateWithClient();
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(dark: false),
      home: InvoiceWizardPage(state: state, initialKind: 'items'),
    ));
    await tester.pumpAndSettle();

    // خطوة 0: العميل الأول (زي شاشة المستخدم)
    await tester.tap(find.text('أحمد السيد').last);
    await tester.pumpAndSettle();

    // بنود منفصلة
    await tester.tap(find.text('بنود منفصلة'));
    await tester.pumpAndSettle();

    // خطوة 1: البنود
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة بند'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextFormField, 'اسم البند').first, 'تجربة بند فاتورة');
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextFormField, 'العدد').first, '2');
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextFormField, 'سعر الوحدة (جنيه)').first, '250');
    await tester.pumpAndSettle();

    // خطوة 2: المراجعة + إنشاء
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إنشاء الفاتورة'));
    await tester.pumpAndSettle();

    expect(state.invoices, isNotEmpty);
    final inv = state.invoices.last;
    expect(inv.lines.single.label, 'تجربة بند فاتورة');
    expect(inv.lines.single.qty, 2);
    expect(inv.total, 500);

    final job = state.accountJobs.last;
    expect(job.agreedPrice, 500, reason: 'عيب 1: السعر المتفق عليه لازم = إجمالي البنود');
    expect(job.description, contains('بند'));
    expect(remainingFor(job.agreedPrice, 0), 500,
        reason: 'المتبقي على العميل لازم يبقى 500 مش صفر');

  });
}
