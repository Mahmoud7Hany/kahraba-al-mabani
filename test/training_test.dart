// training_test.dart — اختبارات التدريب التفاعلي
// فحص توصيلات المستخدم: صح وغلط وناقص، واكتمال التمرين.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/core/training.dart';

void main() {
  test('تمرين اللمبة بالمفتاح: كل التوصيلات الصحيحة = مكتمل', () {
    final ex = wireExercises.firstWhere((e) => e.id == 'lamp-switch');
    final check = checkWires(ex, List<WirePair>.from(ex.expected));
    expect(check.isComplete, true);
    expect(check.correct, ex.expected.length);
    expect(check.wrong, 0);
    expect(check.missing, 0);
  });

  test('توصيلة غلط تُحسب غلط، والناقص يُحسب ناقص', () {
    final ex = wireExercises.firstWhere((e) => e.id == 'lamp-switch');
    final check = checkWires(ex, <WirePair>[
      ('L', 'sw-in'), // صح
      ('L', 'N'), // غلط: فاز مباشرة للنيوترال
    ]);
    expect(check.correct, 1);
    expect(check.wrong, 1);
    expect(check.missing, 3);
    expect(check.isComplete, false);
  });

  test('ترتيب الطرفين لا يفرق (الزوج بلا اتجاه)', () {
    final ex = wireExercises.firstWhere((e) => e.id == 'socket-earth');
    expect(isCorrectPair(ex, 'so-L', 'L'), true);
    expect(isCorrectPair(ex, 'L', 'so-L'), true);
    expect(isCorrectPair(ex, 'L', 'so-N'), false);
  });

  test('كل التمارين لها عقد وتوصيلات متوقعة وتلميح', () {
    for (final ex in wireExercises) {
      expect(ex.nodes.length, greaterThanOrEqualTo(4), reason: ex.id);
      expect(ex.expected.isNotEmpty, true, reason: ex.id);
      expect(ex.hint.isNotEmpty, true, reason: ex.id);
      // كل طرف في التوصيلات المتوقعة موجود في العقد.
      final ids = ex.nodes.map((n) => n.id).toSet();
      for (final pair in ex.expected) {
        expect(ids.contains(pair.$1), true, reason: ex.id);
        expect(ids.contains(pair.$2), true, reason: ex.id);
      }
    }
  });

  test('أسئلة التدريب: الإجابة الصحيحة داخل الخيارات', () {
    for (final q in trainingQuiz) {
      expect(q.answer, greaterThanOrEqualTo(0));
      expect(q.answer, lessThan(q.options.length));
      expect(q.explain.isNotEmpty, true);
    }
  });
}
