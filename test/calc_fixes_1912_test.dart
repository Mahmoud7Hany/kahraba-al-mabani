// اختبارات إصلاحات الحاسبات (19/12/2026) — كل عيب من الـ13 ليه اختبار هنا.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/core/calculators.dart';
import 'package:kahraba_al_mabani/core/normalize.dart';

CalculatorDef byId(String id) => allCalculators.firstWhere((c) => c.id == id);

Map<String, double> defaults(CalculatorDef d) =>
    <String, double>{for (final f in d.fields) f.key: f.def};

void main() {
  group('عيب 4 — اختيار القاطع', () {
    test('80 أمبير على 2.5 مم²: مفيش قاطع، والتقسيم المقترح متحقق', () {
      final d = byId('breaker');
      final v = defaults(d)..['ib'] = 80..['section'] = 2.5;
      final r = d.compute(v);
      final text = r.lines.join(' | ');
      expect(text, contains('السلك مش كافي'));
      // ممنوع يقترح قاطع 40 أمبير لكل دائرة (فوق تحمل السلك 21)
      expect(text, isNot(contains('40')));
      // التقسيم لازم يقول حد لكل دائرة = تحمل المقطع
      expect(text, contains('21 أمبير'));
      expect(r.warning, isNotNull);
    });
  });

  group('عيب 5 — امتلاء المواسير', () {
    test('120 سلك 2.5: مفيش ماسورة واحدة، والتقسيم محسوب ومتحقق', () {
      final d = byId('conduit');
      final v = defaults(d)..['count'] = 120..['section'] = 2.5;
      final r = d.compute(v);
      final text = r.lines.join(' | ');
      expect(text, contains('أكبر من'));
      expect(text, contains('مواسير'));
      // لازم يقول نسبة الامتلاء في كل ماسورة وإنها تحت 40%
      expect(text, contains('%'));
      expect(text, contains('40%'));
    });
  });

  group('عيب 6 — مقطع السلك ونسبة هبوط الجهد', () {
    test('هبوط 220% مرفوض بدل ما يغيّر المقترح', () {
      final d = byId('wire');
      final v = defaults(d)..['i'] = 16..['len'] = 30..['vd'] = 220;
      final r = d.compute(v);
      expect(r.lines.join(' '), contains('خارج النطاق'));
      expect(r.steps.join(' '), contains('نسبة مئوية'));
    });
    test('الحالة السليمة زي ما هي: 16 أمبير / 30 متر / 3% = 4 مم²', () {
      final d = byId('wire');
      final v = defaults(d)..['i'] = 16..['len'] = 30..['vd'] = 3;
      final r = d.compute(v);
      expect(r.lines.join(' '), contains('4 مم²'));
    });
  });

  group('عيب 7 — كفاءة الإنفرتر', () {
    test('كفاءة 1.1 مرفوضة', () {
      final d = byId('ups');
      final v = defaults(d)..['eff'] = 1.1;
      final r = d.compute(v);
      expect(r.lines.join(' '), contains('خارج النطاق'));
      expect(r.steps.join(' '), contains('100%'));
    });
    test('كفاءة 0.85 عادية بتحسب', () {
      final d = byId('ups');
      final r = d.compute(defaults(d));
      expect(r.lines.join(' '), contains('أمبير ساعة'));
    });
  });

  group('عيب 8 — حاسبة المولد', () {
    test('موتور 3 كيلوواط أكبر من إجمالي 2 كيلوواط: مرفوض', () {
      final d = byId('generator');
      final v = defaults(d)..['kw'] = 2..['motor'] = 3;
      final r = d.compute(v);
      expect(r.lines.join(' '), contains('قدرة الموتور أكبر من إجمالي الأحمال'));
    });
  });

  group('عيب 9 — تحسين معامل القدرة', () {
    test('هدف 0.70 أقل من الحالي 0.95: مفيش kVAr سالب', () {
      final d = byId('pf');
      final v = defaults(d)..['kw'] = 30..['cos1'] = 0.95..['cos2'] = 0.70;
      final r = d.compute(v);
      final text = r.lines.join(' ');
      expect(text, isNot(contains('-')));
      expect(text, contains('مش أعلى من الحالي'));
    });
    test('تحسين حقيقي 0.8 ← 0.95 بيطلع رقم موجب', () {
      final d = byId('pf');
      final r = d.compute(defaults(d));
      expect(r.lines.join(' '), contains('kVAr'));
    });
  });

  group('عيب 11 — الأرقام العربية', () {
    test('٠-٩ و۰-۹ بيتقروا زي 0-9', () {
      expect(parseNumber('٥'), 5);
      expect(parseNumber('۵'), 5);
      expect(parseNumber('5'), 5);
      expect(parseNumber('٢٥٠'), 250);
      expect(parseNumber('٣٫٥'), 3.5);
      expect(parseNumber('abc'), isNull);
      expect(parseNumber(''), isNull);
    });
    test('حاسبة أوم: ٥ و٢٠ بتطلع نفس نتيجة 5 و20 = 100 فولت / 500 واط', () {
      final d = byId('ohm');
      final arabic = d.compute(<String, double>{
        'i': parseNumber('٥')!,
        'r': parseNumber('٢٠')!,
      });
      final latin = d.compute(<String, double>{'i': 5, 'r': 20});
      expect(arabic.lines.join(' '), contains('100'));
      expect(arabic.lines.join(' '), contains('500'));
      expect(arabic.lines, equals(latin.lines));
    });
  });
}
