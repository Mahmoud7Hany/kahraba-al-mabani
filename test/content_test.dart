// content_test.dart — اختبارات حفظ محتوى الموسوعة (v1.2.0)
// 8 أجزاء و42 فصلاً والفصول المكتملة سليمة — كما في النسخة الحية 1.1.5.
// اختبارات عادية (غير widget) حتى يعمل تحميل الـ assets في async حقيقي.
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('8 أجزاء و42 فصلاً كما في النسخة الحية', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final raw = await rootBundle.loadString('assets/content/volumes.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final volumes = data['volumes'] as List;
    expect(volumes.length, 8);
    final chapters = volumes.fold<int>(
      0,
      (sum, v) => sum + ((v as Map)['chapters'] as List).length,
    );
    expect(chapters, 42);
  });

  test('الفصول الثلاثة المكتملة ملفات سليمة بنصوصها', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final file in <String>['v1-c1.json', 'v2-c1.json', 'v5-c2.json']) {
      final raw = await rootBundle.loadString('assets/content/$file');
      final data = jsonDecode(raw) as Map<String, dynamic>;
      expect(data['id'], isNotNull);
      expect(data['title'], isNotNull);
      final blocks = data['blocks'] as List;
      expect(blocks.isNotEmpty, true, reason: file);
    }
  });
}
