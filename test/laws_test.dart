// laws_test.dart — اختبارات قوانين الكهرباء
// كل قانون مرتبط بحاسبة موجودة، وقيمه الجاهزة مطابقة لحقولها،
// وأمثلة الأرقام متحقق منها حسابياً.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/core/calculators.dart';
import 'package:kahraba_al_mabani/core/laws.dart';

void main() {
  test('كل قانون مرتبط بحاسبة موجودة من الـ15', () {
    for (final law in allLaws) {
      final found = allCalculators.any((c) => c.id == law.calculatorId);
      expect(found, true, reason: law.id);
    }
    expect(allLaws.length, 15);
  });

  test('القيم الجاهزة لكل قانون مطابقة لحقول حاسبته', () {
    for (final law in allLaws) {
      final def =
          allCalculators.firstWhere((c) => c.id == law.calculatorId);
      final keys = def.fields.map((f) => f.key).toSet();
      for (final key in law.presets.keys) {
        expect(keys.contains(key), true,
            reason: '${law.id} -> $key');
      }
      expect(law.equation.isNotEmpty, true, reason: law.id);
      expect(law.what.isNotEmpty, true, reason: law.id);
      expect(law.when.isNotEmpty, true, reason: law.id);
      expect(law.how.isNotEmpty, true, reason: law.id);
      expect(law.example.isNotEmpty, true, reason: law.id);
      expect(law.exampleResult.isNotEmpty, true, reason: law.id);
    }
  });

  test('أمثلة الأرقام متحقق منها: أوم وهبوط جهد وتأريض ومعامل قدرة وإنارة', () {
    expect(ohmVoltage(10, 22), 220);
    expect(ohmPower(220, 10), 2200);
    expect(voltageDropSingle(30, 16, 2.5), closeTo(6.72, 0.01));
    expect(earthingResistance(100, 3, 0.016), closeTo(29.8, 0.5));
    expect(powerFactorKvar(10, 0.8, 0.95), closeTo(4.21, 0.05));
    expect(lumenRequired(12, 300, 0.6, 0.8), 7500);
    expect(loadCurrentSingle(2000, 220, 0.9), closeTo(10.1, 0.05));
  });

  test('القانون المرتبط بحاسبة يُجلب بسهولة', () {
    expect(lawForCalculator('ohm')?.id, 'ohm');
    expect(lawForCalculator('earthing')?.id, 'earthing');
    expect(lawForCalculator('غير-موجود'), isNull);
  });
}
