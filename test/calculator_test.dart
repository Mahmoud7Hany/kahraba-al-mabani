// calculator_test.dart — اختبارات حاسب الغرف
// نظاما التسعير، الإجماليات، سطور الفاتورة، نص الفاتورة، JSON.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/core/accounts.dart';
import 'package:kahraba_al_mabani/core/calculator.dart';

void main() {
  final oldItem = CalcItem(
    id: 'x1',
    name: 'نقطة إنارة',
    currentPrice: 150,
    oldPrice: 90,
  );
  final newItem = CalcItem(
    id: 'x2',
    name: 'نقطة كاميرا',
    currentPrice: 200,
    isNew: true,
  );
  final noOldPrice = CalcItem(
    id: 'x3',
    name: 'نقطة دش',
    currentPrice: 200,
  );

  test('السعر الفعّال: النظام العادي يستخدم السعر الحالي دائماً', () {
    expect(effectivePrice(oldItem, PricingMode.normal), 150);
    expect(effectivePrice(newItem, PricingMode.normal), 200);
  });

  test('السعر الفعّال: النظام القديم متوسط القديم والحالي للبند القديم',
      () {
    expect(effectivePrice(oldItem, PricingMode.old), 120);
  });

  test('السعر الفعّال: البند الجديد بالسعر الحالي فقط في النظام القديم',
      () {
    expect(effectivePrice(newItem, PricingMode.old), 200);
  });

  test('السعر الفعّال: بند قديم بلا سعر قديم يُحاسب بالسعر الحالي',
      () {
    expect(effectivePrice(noOldPrice, PricingMode.old), 200);
  });

  test('إجمالي الغرفة والبند والكلي في النظامين', () {
    final items = <CalcItem>[oldItem, newItem];
    final rooms = <CalcRoom>[
      CalcRoom(id: 'r1', name: 'صالة', counts: {'x1': 4, 'x2': 2}),
      CalcRoom(id: 'r2', name: 'مطبخ', counts: {'x1': 2}),
    ];
    // عادي: صالة 4×150 + 2×200 = 1000، مطبخ 2×150 = 300، كلي 1300
    expect(roomTotal(rooms[0], items, PricingMode.normal), 1000);
    expect(roomTotal(rooms[1], items, PricingMode.normal), 300);
    expect(grandTotal(rooms, items, PricingMode.normal), 1300);
    // قديم: إنارة بمتوسط 120: صالة 4×120 + 2×200 = 880، مطبخ 240، كلي 1120
    expect(roomTotal(rooms[0], items, PricingMode.old), 880);
    expect(grandTotal(rooms, items, PricingMode.old), 1120);
    // إجمالي البند: إنارة 6×150 = 900 عادي، 6×120 = 720 قديم
    expect(itemTotal('x1', rooms, items, PricingMode.normal), 900);
    expect(itemTotal('x1', rooms, items, PricingMode.old), 720);
    expect(itemQtyTotal('x1', rooms), 6);
    expect(grandPointsTotal(rooms), 8);
  });

  test('سطور الفاتورة: تجميع حسب الغرفة وحذف الأصفار', () {
    final items = <CalcItem>[oldItem, newItem];
    final rooms = <CalcRoom>[
      CalcRoom(id: 'r1', name: 'صالة', counts: {'x1': 2, 'x2': 0}),
    ];
    final lines = invoiceLines(items, rooms, PricingMode.normal);
    expect(lines.length, 1);
    expect(lines.first.group, 'صالة');
    expect(lines.first.qty, 2);
    expect(lines.first.total, 300);
    expect(invoiceTotal(lines), 300);
  });

  test('نص الفاتورة: يحوي الأسماء والإجماليات ونظام التسعير', () {
    final items = <CalcItem>[oldItem];
    final rooms = <CalcRoom>[
      CalcRoom(id: 'r1', name: 'صالة', counts: {'x1': 4}),
    ];
    final text = buildInvoiceText(
      electricianName: 'محمود',
      customerName: 'أحمد',
      date: '2026-11-30',
      mode: PricingMode.old,
      items: items,
      rooms: rooms,
    );
    expect(text.contains('محمود'), true);
    expect(text.contains('أحمد'), true);
    expect(text.contains('صالة'), true);
    expect(text.contains('480'), true); // 4 × 120 متوسط
    expect(text.contains('النظام القديم'), true);
    expect(text.contains('استرشادي'), true);
  });

  test('البنود الافتراضية: أسعار موجبة ومصدر ظاهر وبند صاعد موجود', () {
    expect(calcPricesSource.contains('استرشادي'), true);
    expect(calcPricesSource.contains('نوفمبر 2026'), true);
    for (final item in defaultCalcItems) {
      expect(item.currentPrice, greaterThan(0), reason: item.id);
    }
    expect(
      defaultCalcItems.any((i) => i.name.contains('صاعد')),
      true,
    );
    expect(roomSuggestions.contains('صالة'), true);
    expect(roomSuggestions.contains('مطبخ'), true);
  });

  test('تنسيق المبالغ برمز عملة مخصص', () {
    expect(formatMoney(1500), '1,500 جنيه');
    expect(formatMoney(1500, symbol: 'ر.س'), '1,500 ر.س');
    expect(formatMoney(99.5), '99.50 جنيه');
  });

  // تعديل 18/12/2026: فواصل الآلاف (اعتمدها محمود) — 22750 -> 22,750.
  test('فواصل الآلاف في الأرقام', () {
    expect(groupDigits(0), '0');
    expect(groupDigits(999), '999');
    expect(groupDigits(1000), '1,000');
    expect(groupDigits(22750), '22,750');
    expect(groupDigits(1234567), '1,234,567');
    expect(groupDigits(22750.5), '22,750.50');
    expect(groupDigits(-4500), '0'); // toSafeMoney بيقص السالب لصفر
    expect(formatMoney(22750), '22,750 جنيه');
  });

  test('JSON: حفظ واسترجاع البنود والغرف', () {
    final items = <CalcItem>[oldItem, newItem];
    final restoredItems = calcItemsFromJson(calcItemsToJson(items));
    expect(restoredItems.length, 2);
    expect(restoredItems.first.name, 'نقطة إنارة');
    expect(restoredItems.first.oldPrice, 90);
    expect(restoredItems[1].isNew, true);
    final rooms = <CalcRoom>[
      CalcRoom(id: 'r1', name: 'صالة', counts: {'x1': 4}),
    ];
    final restoredRooms = calcRoomsFromJson(calcRoomsToJson(rooms));
    expect(restoredRooms.length, 1);
    expect(restoredRooms.first.counts['x1'], 4);
    // بيانات فاسدة ترجع القيم الافتراضية ولا تكسر التطبيق
    expect(calcItemsFromJson('not json').length,
        defaultCalcItems.length);
    expect(calcRoomsFromJson('not json'), isEmpty);
  });
}
