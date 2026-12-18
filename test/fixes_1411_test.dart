// اختبارات 1.4.11+28 (19/12/2026): زرار «جرّب مثال جاهز» لما فيه غرف موجودة.
// بيغطي: الحالة الفاضية (غرفتين مثال)، التكرار (مفيش غرف زيادة)، ملء الغرف
// الموجودة بالترتيب من غير تغيير الأسماء أو المعرّفات، والتأكيد قبل استبدال
// أرقام المستخدم.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/app/theme.dart';
import 'package:kahraba_al_mabani/core/calculator.dart';
import 'package:kahraba_al_mabani/features/billing/room_calculator_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _fresh() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final s = AppState();
  await s.load();
  return s;
}

Future<void> _pump(WidgetTester tester, AppState state) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(dark: false),
    home: Scaffold(body: RoomCalculatorPage(state: state)),
  ));
  await tester.pumpAndSettle();
}

Future<void> _tapSample(WidgetTester tester) async {
  // شريط الرسالة اللي تحت ممكن يغطي الزرار — بنستناه يمشي، وبنرجّع
  // القايمة لأولها عشان الزرار يبان كامل قبل الدوس.
  await tester.pump(const Duration(seconds: 5));
  final label = find.textContaining('جرّب مثال جاهز');
  // القايمة lazy: الزرار تحت الشاشة فمش مبني — بنسحب لحد ما يبان.
  for (var i = 0; i < 12 && label.evaluate().isEmpty; i++) {
    await tester.drag(find.byType(ListView).first, const Offset(0, -200));
    await tester.pumpAndSettle();
  }
  expect(label, findsWidgets, reason: 'الزرار لازم يكون موجود');
  await tester.tap(label.first, warnIfMissed: false);
  await tester.pumpAndSettle();
}

int _countOf(AppState state, CalcRoom room, String itemName) {
  final item = state.calcItems.firstWhere((i) => i.name == itemName);
  return room.counts[item.id] ?? 0;
}

void main() {
  group('مثال جاهز — مفيش غرف', () {
    testWidgets('بيضيف غرفتين بأسماء ومعرّفات مختلفة، والتكرار ما يزوّدش',
        (tester) async {
      final state = await _fresh();
      await _pump(tester, state);
      await _tapSample(tester);

      expect(state.calcRooms.length, 2);
      expect(state.calcRooms.map((r) => r.name).toList(), ['صالة', 'مطبخ']);
      expect(state.calcRooms[0].id, isNot(state.calcRooms[1].id));
      final ids = state.calcRooms.map((r) => r.id).toList();
      expect(_countOf(state, state.calcRooms[0], 'نقطة إنارة'), 4);
      expect(_countOf(state, state.calcRooms[1], 'نقطة إنارة'), 2);

      await _tapSample(tester);
      expect(state.calcRooms.length, 2, reason: 'الدوس التاني ما يضيفش غرف');
      expect(state.calcRooms.map((r) => r.id).toList(), ids);
      expect(find.textContaining('جرّب مثال جاهز'), findsOneWidget,
          reason: 'الزرار ما يختفيش');
    });
  });

  group('مثال جاهز — فيه غرف موجودة', () {
    testWidgets('بيملا الغرف الموجودة بالترتيب من غير غرف جديدة',
        (tester) async {
      final state = await _fresh();
      final a = state.addCalcRoom('صالة');
      final b = state.addCalcRoom('أوضة نوم');
      final c = state.addCalcRoom('مطبخ');
      final ids = [a.id, b.id, c.id];

      await _pump(tester, state);
      await _tapSample(tester);

      expect(state.calcRooms.length, 3, reason: 'ما يضيفش غرفة رابعة');
      expect(state.calcRooms.map((r) => r.id).toList(), ids,
          reason: 'المعرّفات زي ما هي');
      expect(state.calcRooms.map((r) => r.name).toList(),
          ['صالة', 'أوضة نوم', 'مطبخ'],
          reason: 'الأسماء زي ما هي');
      // القوالب ٢ بس: الأولى والقالب الأول، التانية والقالب التاني،
      // والتالتة بتسيب فاضية زي ما هي (ما تتكتبش عليها أرقام ما طلبهاش
      // المستخدم — كانت بتتحسب في الفاتورة بالغلط).
      expect(_countOf(state, state.calcRooms[0], 'نقطة إنارة'), 4);
      expect(_countOf(state, state.calcRooms[1], 'نقطة إنارة'), 2);
      expect(state.calcRooms[2].counts.isEmpty, isTrue,
          reason: 'الغرفة الزيادة ما تتلمسش');
    });


    testWidgets('غرفة زيادة فيها أرقام المستخدم ما تتمسحش ولا تسأل',
        (tester) async {
      final state = await _fresh();
      final a = state.addCalcRoom('صالة');
      state.addCalcRoom('مطبخ');
      final c = state.addCalcRoom('أوضة نوم');
      final item = state.calcItems.firstWhere((i) => i.name == 'نقطة إنارة');
      state.updateCalcRoom(CalcRoom(
          id: c.id, name: c.name, counts: <String, int>{item.id: 9}));

      await _pump(tester, state);
      await _tapSample(tester);

      expect(find.byType(AlertDialog), findsNothing,
          reason: 'الغرفتين الأولى فاضيين فمفيش حاجة تمسح');
      expect(state.calcRooms.length, 3);
      expect(state.calcRooms[0].id, a.id);
      expect(_countOf(state, state.calcRooms[0], 'نقطة إنارة'), 4);
      expect(_countOf(state, state.calcRooms[1], 'نقطة إنارة'), 2);
      expect(_countOf(state, state.calcRooms[2], 'نقطة إنارة'), 9,
          reason: 'أرقام المستخدم في الغرفة التالتة زي ما هي');
    });
    testWidgets('غرفة واحدة فاضية بتتما لا من غير سؤال', (tester) async {
      final state = await _fresh();
      final a = state.addCalcRoom('صالة');
      await _pump(tester, state);
      await _tapSample(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expect(state.calcRooms.length, 1);
      expect(state.calcRooms.first.id, a.id);
      expect(_countOf(state, state.calcRooms.first, 'نقطة بريزة'), 6);
    });

    testWidgets('أرقام المستخدم ما تتمسحش: إلغاء التأكيد يسيبها زي ما هي',
        (tester) async {
      final state = await _fresh();
      final a = state.addCalcRoom('صالة');
      final item = state.calcItems.firstWhere((i) => i.name == 'نقطة إنارة');
      state.updateCalcRoom(CalcRoom(
          id: a.id, name: a.name, counts: <String, int>{item.id: 9}));

      await _pump(tester, state);
      await _tapSample(tester);

      expect(find.byType(AlertDialog), findsOneWidget,
          reason: 'لازم يسأل قبل ما يمسح شغل المستخدم');
      await tester.tap(find.text('سيبها زي ما هي'));
      await tester.pumpAndSettle();

      expect(state.calcRooms.length, 1);
      expect(_countOf(state, state.calcRooms.first, 'نقطة إنارة'), 9,
          reason: 'شغل المستخدم زي ما هو');
    });

    testWidgets('التأكيد بيستبدل الأرقام ويسيب الاسم والمعرّف', (tester) async {
      final state = await _fresh();
      final a = state.addCalcRoom('صالة');
      final item = state.calcItems.firstWhere((i) => i.name == 'نقطة إنارة');
      state.updateCalcRoom(CalcRoom(
          id: a.id, name: a.name, counts: <String, int>{item.id: 9}));

      await _pump(tester, state);
      await _tapSample(tester);
      await tester.tap(find.text('استبدل'));
      await tester.pumpAndSettle();

      expect(state.calcRooms.length, 1);
      expect(state.calcRooms.first.id, a.id);
      expect(state.calcRooms.first.name, 'صالة');
      expect(_countOf(state, state.calcRooms.first, 'نقطة إنارة'), 4);
    });

    testWidgets('لو مفيش بند من بنود المثال: ما يضيفش غرف ورسالة واضحة',
        (tester) async {
      final state = await _fresh();
      state.addCalcRoom('صالة');
      // المستخدم غيّر أسماء كل البنود فمفيش اسم مطابق للمثال.
      for (final i in state.calcItems) {
        state.updateCalcItem(
            CalcItem(id: i.id, name: 'بند ${i.id}', currentPrice: 1));
      }
      await _pump(tester, state);
      await _tapSample(tester);

      expect(state.calcRooms.length, 1);
      expect(state.calcRooms.first.counts.isEmpty, isTrue);
      expect(find.textContaining('مفيش بنود من المثال'), findsOneWidget);
    });
  });
}
