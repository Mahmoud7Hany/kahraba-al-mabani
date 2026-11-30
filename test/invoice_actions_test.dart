// invoice_actions_test.dart — أزرار تفصيل الفاتورة (مشاركة PDF /
// طباعة / واتساب): لا ترمي أبداً وترجع bool. على الـ VM (بلا متصفح)
// الـ stub بيرجع false — المهم أنها لا ترمي كما كان بلجنا
// printing وurl_launcher يعملان في بناء الـ release (الضغطة
// كانت تضيع بلا أي رسالة ولا ملف ولا تبويب).
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/features/billing/invoice_pdf.dart';

void main() {
  group('أزرار الفاتورة لا ترمي أبداً', () {
    test('مشاركة PDF ترجع bool ولا ترمي', () async {
      final bytes = Uint8List.fromList(<int>[1, 2, 3]);
      late final bool result;
      expect(() async => result = await shareInvoicePdf(bytes, 'test.pdf'),
          returnsNormally);
      await shareInvoicePdf(bytes, 'test.pdf');
      expect(result, isA<bool>());
    });

    test('الطباعة ترجع bool ولا ترمي', () async {
      final bytes = Uint8List.fromList(<int>[1, 2, 3]);
      final result = await printInvoicePdf(bytes);
      expect(result, isA<bool>());
    });

    test('واتساب يرجع bool ولا يرمي', () async {
      final result = await openWhatsAppInvoice('فاتورة اختبار 300 ج.م');
      expect(result, isA<bool>());
    });
  });
}
