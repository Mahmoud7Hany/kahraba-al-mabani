// اختبارات سياسة الغرف في فاتورة جديدة (قرار حوده، 19/12/2026).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/app/theme.dart';
import 'package:kahraba_al_mabani/core/accounts.dart';
import 'package:kahraba_al_mabani/core/calculator.dart';
import 'package:kahraba_al_mabani/features/billing/invoice_wizard_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _state() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final s = AppState();
  await s.load();
  return s;
}

void _addClient(AppState state) {
  state.addAccountClient(AccountClient(
    id: 'c1',
    name: 'أحمد السيد',
    phone: '01000000000',
    createdAt: '2026-11-01',
    updatedAt: '2026-11-01',
  ));
}

/// يختار العميل ويمشي للخطوة اللي فيها الغرف.
Future<void> _gotoRoomsStep(WidgetTester tester) async {
  await tester.tap(find.text('أحمد السيد').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('التالي'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('فاتورة بالنقاط تبدأ فاضية: صفر غرفة مختارة والإجمالي صفر',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = await _state();
    state.addCalcRoom('صالة');
    state.addCalcRoom('مطبخ');
    _addClient(state);

    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(dark: false),
      home: InvoiceWizardPage(state: state, initialKind: 'points'),
    ));
    await tester.pumpAndSettle();
    await _gotoRoomsStep(tester);

    // مفيش أي غرفة متعلمة صح
    final boxes = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .toList();
    expect(boxes, isNotEmpty);
    expect(boxes.every((b) => b.value == false), isTrue,
        reason: 'كل الغرف لازم تبدأ من غير تعليم');
    // والشريط بيقول صفر
    expect(find.textContaining('الغرف المختارة: 0'), findsOneWidget);
  });

  testWidgets('الغرفة المتفوتَرة عليها علامة ومش داخلة الحساب لحد ما تتعلّم',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = await _state();
    _addClient(state);
    final room = state.addCalcRoom('مطبخ');
    state.updateCalcRoom(CalcRoom(
      id: room.id,
      name: room.name,
      counts: <String, int>{state.calcItems.first.id: 4},
    ));
    // فاتورة محفوظة فيها غرفة «مطبخ»
    state.addInvoice(Invoice(
      id: 'inv-old',
      clientId: 'c1',
      jobId: 'j1',
      date: '2026-12-01',
      kind: 'points',
      lines: <InvoiceLine>[
        InvoiceLine(group: 'مطبخ', label: 'نقطة إنارة', qty: 4, unitPrice: 100),
      ],
      total: 400,
      createdAt: '2026-12-01T10:00:00Z',
    ));

    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(dark: false),
      home: InvoiceWizardPage(state: state, initialKind: 'points'),
    ));
    await tester.pumpAndSettle();
    await _gotoRoomsStep(tester);

    expect(find.text('متفوتَرة'), findsOneWidget);
    expect(find.textContaining('متفوتَرة مش داخلة الحساب'), findsOneWidget);
    expect(find.textContaining('الغرف المختارة: 0'), findsOneWidget);

    // لما المستخدم يعلّم عليها بنفسه تتحسب
    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('الغرف المختارة: 1'), findsOneWidget);
  });
}
