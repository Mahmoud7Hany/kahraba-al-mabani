// founding_earthing_test.dart — اختبارات اختيار التأريض
// خطة التأسيس مع/بدون أرضي (خطوات وخامات)، وحاسبة RCD
// (مدخل الأرضي والتحذيرات)، وقاعدة السلامة الثابتة:
// لا نص يقول إن الـ RCD بديل عن الأرضي.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/core/calculators.dart';
import 'package:kahraba_al_mabani/core/founding.dart';

void main() {
  group('خطة التأسيس مع/بدون أرضي', () {
    test('الافتراضي (مع أرضي): خطوة التأريض وسلك وقضيب الأرضي موجودون',
        () {
      final plan = generateFoundingPlan('apartment', rooms: 3, floors: 1);
      expect(plan.steps.any((s) => s.title == 'التأريض'), true);
      expect(
          plan.materials.any((m) => m.name.contains('سلك أرضي')), true);
      expect(
          plan.materials.any((m) => m.name.contains('قضيب تأريض')), true);
    });

    test('من غير أرضي: خطوة التأريض والسلك والقضيب يتشالوا', () {
      final plan = generateFoundingPlan(
        'apartment',
        rooms: 3,
        floors: 1,
        withEarthing: false,
      );
      expect(plan.steps.any((s) => s.title == 'التأريض'), false);
      expect(plan.steps.any((s) => s.title.contains('تأريض')), false);
      expect(
          plan.materials.any((m) => m.name.contains('أرضي')), false);
      expect(
          plan.materials.any((m) => m.name.contains('تأريض')), false);
      // باقي الخطة زي ما هي: الدوائر والنقط لم تتغير.
      final withEarth =
          generateFoundingPlan('apartment', rooms: 3, floors: 1);
      expect(plan.circuits.length, withEarth.circuits.length);
      expect(plan.totalPoints, withEarth.totalPoints);
      expect(plan.steps.length, withEarth.steps.length - 1);
      expect(plan.materials.length, withEarth.materials.length - 2);
    });

    test('من غير أرضي: خطوة اللوحة لا تذكر بار الأرضي', () {
      final steps = foundingSteps('apartment', withEarthing: false);
      final panel = steps.firstWhere((s) => s.title == 'تجميع لوحة التوزيع');
      expect(panel.details.contains('الأرضي'), false);
      expect(panel.details.contains('النيوترال'), true);
      final stepsWith = foundingSteps('apartment');
      final panelWith =
          stepsWith.firstWhere((s) => s.title == 'تجميع لوحة التوزيع');
      expect(panelWith.details.contains('الأرضي'), true);
    });

    test('البيت والفيلا من غير أرضي: الصواعد تفضل والتأريض يتشال', () {
      final plan = generateFoundingPlan(
        'house',
        rooms: 4,
        floors: 2,
        withEarthing: false,
      );
      expect(plan.steps.any((s) => s.title.contains('الصواعد')), true);
      expect(plan.steps.any((s) => s.title == 'التأريض'), false);
    });
  });

  group('حاسبة RCD ومدخل الأرضي', () {
    CalculatorDef rcd() =>
        allCalculators.firstWhere((c) => c.id == 'rcd');

    test('من غير أرضي: تنبيه يطلب إضافة الأرضي أولاً', () {
      final result = rcd().compute(<String, double>{
        'place': 0,
        'earth': 0,
        'load': 0,
      });
      expect(
          result.lines.any((l) => l.contains('لا يوجد أرضي')), true);
      expect(result.warning!.contains('مش بديل عن الأرضي'), true);
    });

    test('مع أرضي: لا تنبيه بلا أرضي', () {
      final result = rcd().compute(<String, double>{
        'place': 0,
        'earth': 1,
        'load': 0,
      });
      expect(result.lines.any((l) => l.contains('لا يوجد أرضي')), false);
    });

    test('قاعدة السلامة: التحذير ينفي البديل ويؤكد الخطر', () {
      final noEarth = rcd().compute(<String, double>{
        'place': 0,
        'earth': 0,
        'load': 0,
      });
      final withEarth = rcd().compute(<String, double>{
        'place': 0,
        'earth': 1,
        'load': 0,
      });
      // النفي صريح في التحذير: «مش بديل» وليس «بديل».
      expect(withEarth.warning!.contains('مش بديل عن الأرضي'), true);
      expect(withEarth.warning!.contains('مش آمن'), true);
      // سطر «لا يوجد أرضي» يطلب إضافة الأرضي أولاً وينفي الغنى عنه.
      expect(
          noEarth.lines.any((l) => l.contains('أضف الأرضي أولاً')), true);
      expect(noEarth.lines.any((l) => l.contains('لا يغني عنه')), true);
      // لا نص يقول إن الـ RCD يغني عن الأرضي أو يحل محله.
      for (final text in <String>[
        ...noEarth.lines,
        ...withEarth.lines,
        noEarth.warning ?? '',
        withEarth.warning ?? '',
      ]) {
        expect(text.contains('يغني عن الأرضي'), false,
            reason: 'النص يقول إن RCD يغني: $text');
        expect(text.contains('يحل محل الأرضي'), false,
            reason: 'النص يقول إن RCD يحل محل الأرضي: $text');
      }
    });
  });
}
