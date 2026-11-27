// jobs_test.dart — اختبارات «بدء شغل جديد»
// مراحل كل نوع شغلانة، وإنشاء الخطة، وحفظها واسترجاعها كـ JSON.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/core/jobs.dart';

void main() {
  test('كل نوع شغلانة له مراحل مرتبة', () {
    for (final type in jobTypes) {
      final stages = stagesForJob(type.id);
      expect(stages.length, greaterThanOrEqualTo(3), reason: type.id);
      expect(stages.last.title.contains('تسليم'), true, reason: type.id);
    }
  });

  test('خطة تأسيس شقة: 7 مراحل + قائمة تسليم 8 بنود', () {
    final job = newJobPlan(type: 'found-apt');
    expect(job.stages.length, 7);
    expect(job.stageDone.length, 7);
    expect(job.handoverDone.length, handoverChecklist.length);
    expect(job.progress, 0);
    expect(job.stagesComplete, false);
  });

  test('التقدم والمتبقي يُحسبان صح', () {
    final job = newJobPlan(
      type: 'maint',
      totalPrice: 2000,
      downPayment: 500,
    );
    expect(job.remaining, 1500);
    job.stageDone[0] = true;
    expect(job.progress, 1 / job.stages.length);
    for (var i = 0; i < job.stageDone.length; i++) {
      job.stageDone[i] = true;
    }
    expect(job.stagesComplete, true);
  });

  test('حفظ واسترجاع الخطة كـ JSON بدون فقدان بيانات', () {
    final job = newJobPlan(
      type: 'panel',
      customerName: 'أحمد',
      phone: '01000000000',
      totalPrice: 3000,
      downPayment: 1000,
    );
    job.stageDone[0] = true;
    job.notes = 'ملاحظة تجريبية';
    final restored = jobsFromJson(jobsToJson(<JobPlan>[job]));
    expect(restored.length, 1);
    expect(restored.first.customerName, 'أحمد');
    expect(restored.first.totalPrice, 3000);
    expect(restored.first.remaining, 2000);
    expect(restored.first.stageDone[0], true);
    expect(restored.first.notes, 'ملاحظة تجريبية');
  });

  test('JSON تالف يرجع قائمة فاضية بدل ما يكسر التطبيق', () {
    expect(jobsFromJson('مش JSON'), isEmpty);
    expect(jobsFromJson('[]'), isEmpty);
  });
}
