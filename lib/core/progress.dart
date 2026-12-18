// ══ progress.dart — نسبة التقدم في القارئ ══
// بيعمل إيه: دالة واحدة بتحسب نسبة القراءة من إزاحة السكرول وطول المحتوى،
// عشان الشريط في القارئ يتحسب من نفس المصدر اللي بيحدد الموضع الفعلي
// (19/12/2026 — عيب 1: الشريط كان بيزوغ 7% ← 11% على نفس المكان).
// أهم اللي جواه: progressFraction.
// تعدّل إيه فين: لو طريقة حساب النسبة اتغيّرت (مثلاً استبعاد الهوامش)
// تتعدّل هنا وبس، وكل الأماكن اللي بتحسب نسبة تستخدمها.
// بيعتمد على: مستقل — بيستخدمه features/reader/reader_page.dart.
double progressFraction(double offset, double maxScrollExtent) {
  if (!maxScrollExtent.isFinite || maxScrollExtent <= 0) return 0;
  if (!offset.isFinite) return 0;
  return (offset / maxScrollExtent).clamp(0.0, 1.0);
}
