// calculators_test.dart — اختبارات وحدات للحاسبات بقيم مرجعية معروفة
// القيم المرجعية من خطة البناء، وكلها متحقق منها حسابياً.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/core/calculators.dart';

void main() {
  test('قانون أوم: I=10A و R=22Ω يعطي V=220V و P=2200W', () {
    expect(ohmVoltage(10, 22), 220);
    expect(ohmPower(220, 10), 2200);
  });

  test('حمل فاز واحد: 2200W على 220V بمعامل 0.9 يعطي 11.11A', () {
    expect(loadCurrentSingle(2200, 220, 0.9), closeTo(11.11, 0.01));
  });

  test('حمل ثلاثة فاز: 10kW على 380V بمعامل 0.85 يعطي 17.87A', () {
    expect(loadCurrentThree(10000, 380, 0.85), closeTo(17.87, 0.01));
  });

  test('هبوط جهد: L=30m و I=16A و A=2.5mm² يعطي 6.72V', () {
    expect(voltageDropSingle(30, 16, 2.5), closeTo(6.72, 0.01));
  });

  test('تأريض: قضيب واحد (ρ=100، L=3م، d=16مم) يعطي ≈29.8 أوم', () {
    expect(earthingResistance(100, 3, 0.016), closeTo(29.8, 0.5));
  });

  test('إنارة: 12م² × 300 لوكس يعطي 7500 لومن', () {
    expect(lumenRequired(12, 300, 0.6, 0.8), 7500);
  });

  test('معامل قدرة: 10kW من 0.8 إلى 0.95 يعطي ≈4.21 kVAr', () {
    expect(powerFactorKvar(10, 0.8, 0.95), closeTo(4.21, 0.05));
  });

  test('كل الحاسبات الـ15 معرّفة ولها حقول', () {
    expect(allCalculators.length, 15);
    for (final calc in allCalculators) {
      expect(calc.fields.isNotEmpty, true, reason: calc.id);
    }
  });
}
