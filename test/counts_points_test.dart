// اختبارات 1.4.14+31 (19/12/2026): صيغة العدد لـ«نقطة» و«غرفة» في العناوين.
// العربي مش بياخد جمع واحد: 1 مفرد، 2 مثنى، 3-10 جمع، 11+ مفرد —
// والصفة بتتبع العدد كمان في «غرفة متفوتَرة».
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/core/counts.dart';

void main() {
  group('نقطة', () {
    test('الصيغ الأربعة', () {
      expect(pointsPhrase(1), 'نقطة واحدة');
      expect(pointsPhrase(2), 'نقطتين');
      expect(pointsPhrase(3), '3 نقاط');
      expect(pointsPhrase(10), '10 نقاط');
      expect(pointsPhrase(11), '11 نقطة');
      expect(pointsPhrase(25), '25 نقطة');
    });
  });

  group('غرفة', () {
    test('الصيغ الأربعة', () {
      expect(roomsPhrase(1), 'غرفة واحدة');
      expect(roomsPhrase(2), 'غرفتين');
      expect(roomsPhrase(3), '3 غرف');
      expect(roomsPhrase(10), '10 غرف');
      expect(roomsPhrase(11), '11 غرفة');
    });
  });

  group('غرف متفوتَرة', () {
    test('الصفة بتتبع العدد', () {
      expect(invoicedRoomsPhrase(1), 'غرفة واحدة متفوتَرة');
      expect(invoicedRoomsPhrase(2), 'غرفتين متفوتَرتين');
      expect(invoicedRoomsPhrase(3), '3 غرف متفوتَرة');
      expect(invoicedRoomsPhrase(11), '11 غرفة متفوتَرة');
    });
  });

  group('عنوان الفاتورة وسطر الغرفة', () {
    test('٣ غرف و٣ نقاط بيتكتبوا صح', () {
      // نفس اللي بيتكوّن في العنوان: «فاتورة نقاط — 3 غرف، 3 نقاط».
      final title = 'فاتورة نقاط — ${roomsPhrase(3)}، ${pointsPhrase(3)}';
      expect(title, 'فاتورة نقاط — 3 غرف، 3 نقاط');
      // ونفس اللي في سطر الغرفة: «إجمالي الغرفة: … — 3 نقاط».
      final line = 'إجمالي الغرفة: 450 جنيه — ${pointsPhrase(3)}';
      expect(line.contains('3 نقاط'), true);
      expect(line.contains('نقطة،'), false);
    });
  });
}
