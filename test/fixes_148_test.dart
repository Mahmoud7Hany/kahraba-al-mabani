// اختبارات إصلاحات 1.4.8+25 (19/12/2026): عيوب 9 و10 و12.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/app/theme.dart';
import 'package:kahraba_al_mabani/app/ui.dart';
import 'package:kahraba_al_mabani/core/calculators.dart';
import 'package:kahraba_al_mabani/features/search/search_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _fresh() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final s = AppState();
  await s.load();
  return s;
}

void main() {
  group('عيب 9 — نص مساعدة معامل القدرة', () {
    test('المثال في الرسالة أعلى من الرقم الحالي', () {
      final d = allCalculators.firstWhere((c) => c.id == 'pf');
      final v = <String, double>{
        for (final f in d.fields) f.key: f.def,
      }..['cos1'] = 0.95
       ..['cos2'] = 0.70;
      final r = d.compute(v);
      final text = r.steps.join(' ');
      expect(text, contains('0.98'));
      // ممنوع مثال يساوي الرقم الحالي
      expect(text.contains('(مثلاً 0.95)'), isFalse);
    });
  });

  group('عيب 10 — موضع القراءة بالبكسل', () {
    test('الموضع بيتحفظ بالبكسل ويرجع زي ما هو بعد إعادة التحميل', () async {
      final s = await _fresh();
      s.saveChapterScroll('v2-c5', 643.5);
      expect(s.scrollFor('v2-c5'), 643.5);
      // الحفظ بيحصل بشكل غير متزامن — نستنى الكتابة تخلص
      await Future<void>.delayed(const Duration(milliseconds: 100));
      // إعادة تحميل من التخزين (زي فتح التطبيق تاني)
      final s2 = AppState();
      await s2.load();
      expect(s2.scrollFor('v2-c5'), 643.5);
      // فصل تاني لسه من الأول
      expect(s2.scrollFor('v1-c1'), 0);
    });
  });

  group('عيب 12 — نتيجة المصطلح', () {
    testWidgets('الضغط على نتيجة مصطلح يفتح صفحة المصطلح بشريط واحد',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = await _fresh();
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(dark: false),
        home: Scaffold(
          body: SearchPage(state: state, onOpenChapter: (_, __) {}),
        ),
      ));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Earthing');
      await tester.pumpAndSettle();

      // نتيجة المسرد ظاهرة
      final hit = find.textContaining('مصطلح · Earthing');
      expect(hit, findsWidgets);

      await tester.tap(hit.first);
      await tester.pumpAndSettle();

      // صفحة المصطلح: العنوان فيه اسم المصطلح، وشريط واحد بس
      expect(find.textContaining('المصطلح · '), findsOneWidget);
      expect(find.byType(BrandAppBar), findsOneWidget);
      // المصطلح نفسه ظاهر كعنوان كبير
      expect(find.text('تأريض'), findsWidgets);
    });
  });
}
