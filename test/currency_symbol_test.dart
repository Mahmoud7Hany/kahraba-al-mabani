// اختبارات 1.4.13+30 (19/12/2026): رمز العملة ديناميكي.
// الهدف: لو المستخدم غيّر الرمز من الإعدادات، كل نص فيه فلوس يتبعه —
// نص الفاتورة، فوتر الـPDF، ونصوص السعر في صفحة الشغلانات.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/core/calculator.dart';
import 'package:kahraba_al_mabani/core/jobs.dart';

void main() {
  group('رمز العملة ديناميكي', () {
    test('formatMoney بياخد الرمز اللي بيتابع من الإعدادات', () {
      expect(formatMoney(1500, symbol: 'ر.س'), '1,500 ر.س');
      expect(formatMoney(1500, symbol: 'د.إ'), '1,500 د.إ');
      // الافتراضي «جنيه» (نص معتمد) — الرمز المخصص بيغيّره.
      expect(formatMoney(1500), '1,500 جنيه');
    });

    test('نص فاتورة الحاسب بيكتب الرمز في الفوتر', () {
      final text = buildInvoiceText(
        electricianName: 'مهندس',
        customerName: 'عميل',
        date: '2026-12-19',
        mode: PricingMode.normal,
        items: defaultCalcItems,
        rooms: <CalcRoom>[
          CalcRoom(id: 'r1', name: 'صالة', counts: <String, int>{'c1': 2}),
        ],
        currencySymbol: 'ر.س',
      );
      expect(text.contains('ر.س'), true);
      expect(text.contains('جنيه'), false,
          reason: 'ما يفضلش فيه رمز تاني غير رمز المستخدم');
    });

    test('نص سعر الخطة بياخد الرمز', () {
      final plan = JobPlan(
        id: 'p1',
        type: 'شقة',
        customerName: 'عميل',
        phone: '',
        address: '',
        scope: 'تأسيس',
        totalPrice: 3000,
        downPayment: 1000,
        startDate: '2026-12-19',
        durationDays: 3,
        stageDone: const <bool>[],
        handoverDone: const <bool>[],
        notes: '',
        createdAt: '2026-12-19',
      );
      expect(plan.totalPriceTextWith('ر.س'), '3,000 ر.س');
      expect(plan.remainingTextWith('ر.س'), '2,000 ر.س');
      // الافتراضي «جنيه» زي ما هو.
      expect(plan.totalPriceText, '3,000 جنيه');
    });
  });
}
