// ══ web_file.dart — واجهة التنزيل والمشاركة ══
// بيعمل إيه: واجهة واحدة للتنزيل والمشاركة واختيار الملفات والطباعة، بتتنفّذ حسب المنصة (ويب أو غيرها).
// أهم اللي جواه: تصدير دوال downloadTextFile وshareTextFile وpickFileBytes وprintPdfBytes (التنفيذ في الملفين اللي تحت).
// تعدّل إيه فين: لو عايز تضيف عملية ملفات جديدة: ضيف الدالة هنا وفي web_file_web.dart وweb_file_stub.dart بنفس التوقيع.
// بيعتمد على: بيوجّه الاستيراد الشرطي لـweb_file_web.dart (الويب) أو web_file_stub.dart (باقي المنصات).

// web_file.dart — تنزيل ملف نصي ومشاركته من المتصفح.
// التنفيذ الفعلي في web_file_web.dart (package:web)؛ وباقي المنصات
// stub يرجّع false (التطبيق PWA ويب أصلاً، والاختبارات تعمل على
// الـ VM فلا تستورد package:web أبداً).
export 'web_file_stub.dart'
    if (dart.library.js_interop) 'web_file_web.dart';
