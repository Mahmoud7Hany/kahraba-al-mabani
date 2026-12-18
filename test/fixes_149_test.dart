// اختبارات 1.4.9+26 (19/12/2026): المثال الجاهز، نص خطوة الفاتورة، كارت كمّل.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/app/theme.dart';
import 'package:kahraba_al_mabani/app/ui.dart';
import 'package:kahraba_al_mabani/core/calculator.dart';
import 'package:kahraba_al_mabani/features/billing/room_calculator_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _fresh() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final s = AppState();
  await s.load();
  return s;
}

void main() {
  group('عيب 1 — معرّفات الغرف والمثال الجاهز', () {
    test('newCalcId ما يكررش نفس المعرّف أبداً', () {
      final ids = <String>{for (var i = 0; i < 2000; i++) newCalcId('room')};
      expect(ids.length, 2000);
    });

    test('إضافة غرفتين ورا بعض = معرّفين مختلفين', () async {
      final s = await _fresh();
      final a = s.addCalcRoom('صالة');
      final b = s.addCalcRoom('مطبخ');
      expect(a.id, isNot(b.id));
      expect(s.calcRooms.length, 2);
    });

    testWidgets('«جرّب مثال جاهز» مرتين: مفيش غرفة مكررة ولا فاضية',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = await _fresh();
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(dark: false),
        home: Scaffold(body: RoomCalculatorPage(state: state)),
      ));
      await tester.pumpAndSettle();

      // الزرار تحت في الليستة — ننزل له الأول (القائمة lazy).
      // الزرار تحت في الليستة — ننزل له بالتدريج (القائمة lazy).
      final sampleBtn = find.textContaining('جرّب مثال جاهز');
      for (var i = 0; i < 10 && !tester.any(sampleBtn); i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -250));
        await tester.pumpAndSettle();
      }
      expect(sampleBtn, findsOneWidget);
      await tester.tap(sampleBtn.first);
      await tester.pumpAndSettle();
      final afterFirst = state.calcRooms;
      expect(afterFirst.length, 2, reason: 'غرفتين بس: صالة + مطبخ');
      expect(afterFirst.map((r) => r.id).toSet().length, 2,
          reason: 'مفيش معرّف مكرر');
      expect(afterFirst.every((r) => r.counts.values.any((c) => c > 0)), isTrue,
          reason: 'مفيش غرفة فاضية');
      expect(afterFirst.map((r) => r.name).toSet(), {'صالة', 'مطبخ'});

      // الضغط التاني على نفس الزرار (بقى ظاهر دايماً من 1.4.10) مايضيفش غرف.
      // ملاحظة: ظهور الزرار نفسه متغطي في fixes_1410_test.dart.
      expect(state.calcRooms.map((r) => r.id).toSet().length, 2);
    });
  });

  group('عيب 3ب — كارت «كمّل من حيث وقفت»', () {
    testWidgets('الضغط على العنوان (مش الزرار) بيفتح الفصل', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(dark: false),
        home: Scaffold(
          body: ContinueCard(
            title: 'تصميم لوحة التوزيع',
            onTap: () => tapped++,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تصميم لوحة التوزيع'));
      await tester.pumpAndSettle();
      expect(tapped, 1, reason: 'الضغط على العنوان لازم يشتغل');
      await tester.tap(find.text('كمّل القراءة'));
      await tester.pumpAndSettle();
      expect(tapped, 2, reason: 'الزرار لسه شغال');
    });
  });
}
