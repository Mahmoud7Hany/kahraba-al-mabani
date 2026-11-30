// web_file_web.dart — تنزيل ملف نصي ومشاركته على الويب (package:web).
// التنزيل عبر <a download> بلا target=_blank (فتح تبويب جديد كان
// يفشل التنزيل على الموبايل)، وإلغاء رابط الـ Blob بعد مهلة
// (ثانيتان) بدل فوري — الإلغاء الفوري كان يبطل التنزيل على الموبايل
// قبل أن يبدأ المتصفح بتحميله. المشاركة عبر Web Share API.
import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// ينزّل ملفاً نصياً في المتصفح. يرجّع true لو تم إرسال التنزيل
/// للمتصفح بلا استثناء، وfalse لو فشل (فيُعرض البديل).
Future<bool> downloadTextFile(String fileName, Uint8List bytes) async {
  try {
    final blob = web.Blob(
      <JSObject>[bytes.toJS].toJS,
      web.BlobPropertyBag(type: 'application/json'),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.HTMLAnchorElement()
      ..href = url
      ..download = fileName;
    anchor.click();
    unawaited(Future<void>.delayed(
      const Duration(seconds: 2),
      () => web.URL.revokeObjectURL(url),
    ));
    return true;
  } catch (_) {
    return false;
  }
}

/// هل يدعم المتصفح مشاركة ملفات عبر Web Share API؟ (موبايل كروم
/// وسفاري عادةً؛ متصفحات سطح المكتب غالباً لا).
bool get canShareTextFile {
  try {
    final probe = web.File(
      <JSObject>[Uint8List(0).toJS].toJS,
      'probe.json',
      web.FilePropertyBag(type: 'application/json'),
    );
    return web.window.navigator.canShare(
      web.ShareData(files: <web.File>[probe].toJS),
    );
  } catch (_) {
    return false;
  }
}

/// يشارك ملفاً نصياً عبر Web Share API (قائمة مشاركة النظام:
/// واتساب، الملفات، درايف...). يرجّع true لو تمت المشاركة،
/// وfalse لو غير مدعومة أو ألغاها المستخدم أو فشلت.
Future<bool> shareTextFile(String fileName, Uint8List bytes) async {
  try {
    final file = web.File(
      <JSObject>[bytes.toJS].toJS,
      fileName,
      web.FilePropertyBag(type: 'application/json'),
    );
    final data = web.ShareData(
      files: <web.File>[file].toJS,
      title: fileName,
    );
    if (!web.window.navigator.canShare(data)) return false;
    await web.window.navigator.share(data).toDart;
    return true;
  } catch (_) {
    return false;
  }
}
