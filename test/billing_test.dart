// billing_test.dart — اختبارات محاسبة الزبون
// حاسبة النقط، وتكلفة الشغل الكاملة، والربط مع معالج التأسيس.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/core/billing.dart';

void main() {
  test('حاسبة النقط: 10 مفاتيح × 120 + 15 بريزة × 150', () {
    final counts = <String, int>{'switch': 10, 'socket': 15};
    final prices = <String, double>{'switch': 120, 'socket': 150};
    expect(pointsTotal(counts, prices), 10 * 120 + 15 * 150);
    expect(pointsCountTotal(counts), 25);
  });

  test('حاسبة النقط: الأسعار الافتراضية استرشادية وبتاريخ', () {
    expect(priceDate.isNotEmpty, true);
    expect(indicativeNote.contains(priceDate), true);
    expect(indicativeNote.contains('استرشادي'), true);
    for (final type in pointTypes) {
      expect(type.defaultPrice, greaterThan(0), reason: type.id);
    }
  });

  test('تكلفة الشغل: خامات + مصنعية + إضافات، والمتبقي بعد الدفعة', () {
    final cost = jobCost(
      materials: 10000,
      labor: 5000,
      extras: 1000,
      downPayment: 6000,
    );
    expect(cost.total, 16000);
    expect(cost.remaining, 10000);
  });

  test('المتبقي لا يقل عن صفر لو الدفعة أكبر من الإجمالي', () {
    final cost = jobCost(
      materials: 1000,
      labor: 1000,
      extras: 0,
      downPayment: 5000,
    );
    expect(cost.remaining, 0);
  });

  test('تقدير النقط من مشروع شقة 3 غرف جاهز لحاسبة النقط', () {
    final counts = pointsFromProject('apartment', 3, 1);
    expect(counts['switch'], 6);
    expect(counts['socket'], 12);
    expect(counts['lamp'], 6);
    expect(pointsCountTotal(counts), greaterThan(20));
  });

  test('بنود الاتفاق جاهزة وتغطي النطاق والخامات والدفعات والضمان', () {
    final terms = agreementTerms.join(' ');
    expect(terms.contains('الخامات'), true);
    expect(terms.contains('الدفعات'), true);
    expect(terms.contains('الضمان'), true);
    expect(agreementSteps.length, greaterThanOrEqualTo(5));
  });
}
