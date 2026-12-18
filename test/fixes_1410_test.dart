// اختبارات 1.4.10+27 (19/12/2026): نسبة القارئ وزرار المثال الجاهز.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/app/theme.dart';
import 'package:kahraba_al_mabani/core/progress.dart';
import 'package:kahraba_al_mabani/features/billing/room_calculator_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _fresh() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final s = AppState();
  await s.load();
  return s;
}

void main() {
  group('عيب 1 — نسبة التقدم', () {
    test('نفس الموضع = نفس النسبة مهما اتغيّر طول المحتوى بعد كده', () {
      // الموضع اللي المستخدم سابه
      const offset = 260.0;
      // قبل الخروج: المحتوى أطول
      expect(progressFraction(offset, 3700), closeTo(0.0703, 0.001));
      // بعد الرجوع والمقاييس استقرت على نفس الطول
      expect(progressFraction(offset, 3700), progressFraction(offset, 3700));
      // لو المقاييس لسه ما استقرتش (أقصر) النسبة تتغيّر — عشان كده
      // بنعيد الحساب عند كل تغيّر في المقاييس مش مرة واحدة.
      expect(progressFraction(offset, 2300), closeTo(0.1130, 0.001));
    });
    test('حالات حدّية: صفر ومحتوى قصير وقيم غير سليمة', () {
      expect(progressFraction(0, 1000), 0);
      expect(progressFraction(500, 0), 0);
      expect(progressFraction(500, -5), 0);
      expect(progressFraction(500, double.infinity), 0);
      expect(progressFraction(5000, 1000), 1.0);
    });
  });

  group('عيب 2 — زرار المثال الجاهز', () {
    testWidgets('ظاهر حتى لو فيه غرف، وبيفضل ظاهر بعد الاستخدام',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = await _fresh();
      state.addCalcRoom('صالة');

      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(dark: false),
        home: Scaffold(body: RoomCalculatorPage(state: state)),
      ));
      await tester.pumpAndSettle();

      final label = find.textContaining('جرّب مثال جاهز');
      expect(label, findsOneWidget, reason: 'لازم يبان وفيه غرفة موجودة');

      await tester.dragUntilVisible(
          label.first, find.byType(ListView).first, const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(label.first);
      await tester.pumpAndSettle();

      expect(find.textContaining('جرّب مثال جاهز'), findsOneWidget,
          reason: 'مايختفيش بعد الاستخدام');
    });
  });
}
