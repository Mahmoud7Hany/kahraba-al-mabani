// founding_test.dart — اختبارات معالج التأسيس
// شقة vs بيت vs فيلا vs محل يطلعوا خطط مختلفة، والكميات تتغير مع الغرف.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/core/founding.dart';

void main() {
  test('شقة وبيت وفيلا ومحل: خطط مختلفة', () {
    final apt = generateFoundingPlan('apartment', rooms: 3, floors: 1);
    final house = generateFoundingPlan('house', rooms: 4, floors: 2);
    final villa = generateFoundingPlan('villa', rooms: 5, floors: 2);
    final shop = generateFoundingPlan('shop', rooms: 1, floors: 1);
    // البيت والفيلا فيهما خطوة الصواعد، والشقة لا.
    expect(
      apt.steps.any((s) => s.title.contains('الصواعد')),
      false,
    );
    expect(
      house.steps.any((s) => s.title.contains('الصواعد')),
      true,
    );
    expect(
      villa.steps.any((s) => s.title.contains('الخارجية')),
      true,
    );
    expect(
      shop.steps.any((s) => s.title.contains('الواجهة')),
      true,
    );
    // عدد النقط يزيد مع الغرف.
    expect(apt.totalPoints, greaterThan(0));
    expect(house.totalPoints, greaterThan(apt.totalPoints));
  });

  test('كميات الخامات تتغير مع عدد الغرف', () {
    final small = generateFoundingPlan('apartment', rooms: 2, floors: 1);
    final big = generateFoundingPlan('apartment', rooms: 5, floors: 1);
    final smallPipe = small.materials
        .firstWhere((m) => m.name.contains('ماسورة PVC 16'))
        .qty;
    final bigPipe = big.materials
        .firstWhere((m) => m.name.contains('ماسورة PVC 16'))
        .qty;
    expect(bigPipe, greaterThan(smallPipe));
    // البيت بدورين له لوحتان.
    final house = generateFoundingPlan('house', rooms: 4, floors: 2);
    final boards = house.materials
        .firstWhere((m) => m.name.contains('لوحة توزيع'))
        .qty;
    expect(boards, 2);
  });

  test('الدوائر المقترحة تتضمن إنارة وبرايز وتكييف', () {
    final plan = generateFoundingPlan('apartment', rooms: 3, floors: 1);
    final names = plan.circuits.map((c) => c.name).join(' ');
    expect(names.contains('إنارة'), true);
    expect(names.contains('برايز'), true);
    expect(names.contains('تكييف'), true);
  });

  test('حدود آمنة: غرف وأدوار خارج النطاق تُضبط', () {
    final plan = generateFoundingPlan('apartment', rooms: 0, floors: 99);
    expect(plan.rooms, 1);
    expect(plan.floors, 5);
  });
}
