// ══ web_file_web.dart — التنزيل والمشاركة على الويب ══
// بيعمل إيه: تنفيذ حقيقي بـpackage:web: تنزيل عبر <a download>، ومشاركة عبر Web Share API، واختيار ملف، وطباعة PDF.
// أهم اللي جواه: downloadFileBytes وdownloadTextFile وshareFileBytes وcanShareFile وopenUrlNewTab وprintPdfBytes وpickFileBytes وpickFileText.
// تعدّل إيه فين: أي مشكلة في التنزيل أو المشاركة على المتصفح: هنا (لاحظ إلغاء رابط الـBlob بعد مهلة، مش فوراً).
// بيعتمد على: package:web — وبيستخدمه web_file.dart عبر الاستيراد الشرطي.

// web_file_web.dart — تنزيل ملف نصي ومشاركته على الويب (package:web).
// التنزيل عبر <a download> بلا target=_blank (فتح تبويب جديد كان
// يفشل التنزيل على الموبايل)، وإلغاء رابط الـ Blob بعد مهلة
// (ثانيتان) بدل فوري — الإلغاء الفوري كان يبطل التنزيل على الموبايل
// قبل أن يبدأ المتصفح بتحميله. المشاركة عبر Web Share API.
import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// ينزّل ملفاً ثنائياً (PDF مثلاً) في المتصفح. يرجّع true لو تم
/// إرسال التنزيل للمتصفح بلا استثناء، وfalse لو فشل.
Future<bool> downloadFileBytes({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
}) async {
  try {
    final blob = web.Blob(
      <JSObject>[bytes.toJS].toJS,
      web.BlobPropertyBag(type: mimeType),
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

/// ينزّل ملفاً نصياً في المتصفح. يرجّع true لو تم إرسال التنزيل
/// للمتصفح بلا استثناء، وfalse لو فشل (فيُعرض البديل).
Future<bool> downloadTextFile(String fileName, Uint8List bytes) async =>
    downloadFileBytes(
        fileName: fileName, bytes: bytes, mimeType: 'application/json');

/// هل يدعم المتصفح مشاركة ملف بهذا النوع عبر Web Share API؟
bool canShareFile({required String mimeType}) {
  try {
    final probe = web.File(
      <JSObject>[Uint8List(0).toJS].toJS,
      'probe.bin',
      web.FilePropertyBag(type: mimeType),
    );
    return web.window.navigator.canShare(
      web.ShareData(files: <web.File>[probe].toJS),
    );
  } catch (_) {
    return false;
  }
}

/// يشارك ملفاً عبر Web Share API (قائمة مشاركة النظام).
/// يرجّع true لو تمت المشاركة، وfalse لو غير مدعومة
/// أو ألغاها المستخدم أو فشلت.
Future<bool> shareFileBytes({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
}) async {
  try {
    final file = web.File(
      <JSObject>[bytes.toJS].toJS,
      fileName,
      web.FilePropertyBag(type: mimeType),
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

/// يفتح رابطاً في تبويب جديد. يرجّع false لو منعه المتصفح
/// (مانع النوافذ المنبثقة) أو فشل الفتح.
/// (بديل url_launcher — نسخته للويب بترمي استثناء في بناء
/// الـ release فالرابط مبيتفتحش أصلاً.)
bool openUrlNewTab(String url) {
  try {
    final opened = web.window.open(url, '_blank');
    return opened != null;
  } catch (_) {
    return false;
  }
}

/// يطبع ملف PDF: يفتحه في iframe مخفي ويستدعي الطباعة عليه
/// (فيفتح حوار الطباعة مباشرة)، ولو فشل يفتح الملف في تبويب
/// جديد ليطبع منه المستخدم. يرجّع false لو تعذّر الاثنان.
/// (بديل Printing.layoutPdf — نسخته للويب بترمي استثناء في بناء
/// الـ release فالطباعة مبتحصلش أصلاً.)
Future<bool> printPdfBytes(Uint8List bytes) async {
  try {
    final blob = web.Blob(
      <JSObject>[bytes.toJS].toJS,
      web.BlobPropertyBag(type: 'application/pdf'),
    );
    final url = web.URL.createObjectURL(blob);
    final iframe = web.HTMLIFrameElement()
      ..src = url
      ..style.display = 'none';
    web.document.body?.appendChild(iframe);
    final loaded = Completer<bool>();
    void onLoad(web.Event _) {
      if (!loaded.isCompleted) loaded.complete(true);
    }

    final jsOnLoad = onLoad.toJS;
    iframe.addEventListener('load', jsOnLoad);
    final ok = await loaded.future
        .timeout(const Duration(seconds: 10), onTimeout: () => false);
    iframe.removeEventListener('load', jsOnLoad);
    if (!ok) {
      iframe.remove();
      // بديل: افتح الـ PDF في تبويب جديد
      final opened = openUrlNewTab(url);
      if (!opened) web.URL.revokeObjectURL(url);
      return opened;
    }
    try {
      iframe.contentWindow?.print();
    } catch (_) {
      iframe.remove();
      final opened = openUrlNewTab(url);
      if (!opened) web.URL.revokeObjectURL(url);
      return opened;
    }
    // أبقِ الـ iframe قليلاً حتى يفتح حوار الطباعة، ثم نظّف
    unawaited(Future<void>.delayed(const Duration(seconds: 5), () {
      iframe.remove();
      web.URL.revokeObjectURL(url);
    }));
    return true;
  } catch (_) {
    return false;
  }
}

/// يفتح منتقي ملفات المتصفح (input file مخفي في الصفحة) ويرجّع
/// بايتات الملف المختار، أو null لو ألغى المستخدم أو فشلت القراءة.
/// (بديل FilePicker.pickFiles — نسخته للويب بترمي استثناء في بناء
/// الـ release على الموقع الحي فمنتقي الملفات مبيفتحش أصلاً،
/// والضغطة بتضيع من غير أي رسالة.)
Future<Uint8List?> pickFileBytes({required String accept}) async {
  try {
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = accept;
    input.style.display = 'none';
    web.document.body?.appendChild(input);
    final completer = Completer<Uint8List?>();
    var picked = false;
    late final StreamSubscription<web.Event> changeSub;
    // إلغاء المستخدم: حوار اختيار الملف بيتقفل من غير اختيار
    // فالنافذة بترجع لها الفوكس من غير حدث change — بعد مهلة
    // قصيرة نعتبرها إلغاء (لو اختار ملفاً فـ picked=true فلا أثر).
    // package:web مفيهوش onFocus على Window فبنستخدم
    // addEventListener مباشرة (ونحتفظ بنفس كائن JSFunction
    // للإضافة والإزالة — كل استدعاء لـ toJS بيعمل كائن جديد).
    late final JSFunction jsOnFocus;
    Future<void> cleanup() async {
      await changeSub.cancel();
      web.window.removeEventListener('focus', jsOnFocus);
      input.remove();
    }

    void onWindowFocus(web.Event _) async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (!picked && !completer.isCompleted) {
        await cleanup();
        completer.complete(null);
      }
    }

    jsOnFocus = onWindowFocus.toJS;
    changeSub = input.onChange.listen((_) async {
      picked = true;
      final file = input.files?.item(0);
      if (file == null) {
        await cleanup();
        if (!completer.isCompleted) completer.complete(null);
        return;
      }
      try {
        final jsBuffer = await file.arrayBuffer().toDart;
        final bytes = jsBuffer.toDart.asUint8List();
        await cleanup();
        if (!completer.isCompleted) completer.complete(bytes);
      } catch (_) {
        await cleanup();
        if (!completer.isCompleted) completer.complete(null);
      }
    });
    web.window.addEventListener('focus', jsOnFocus);
    input.click();
    return completer.future;
  } catch (_) {
    return null;
  }
}

/// منتقي ملفات يرجّع نص الملف المختار (للنسخة الاحتياطية JSON).
Future<String?> pickFileText({required String accept}) async {
  final bytes = await pickFileBytes(accept: accept);
  if (bytes == null) return null;
  try {
    return utf8.decode(bytes);
  } catch (_) {
    return null;
  }
}
bool get canShareTextFile => canShareFile(mimeType: 'application/json');

/// يشارك ملفاً نصياً عبر Web Share API (قائمة مشاركة النظام:
/// واتساب، الملفات، درايف...). يرجّع true لو تمت المشاركة،
/// وfalse لو غير مدعومة أو ألغاها المستخدم أو فشلت.
Future<bool> shareTextFile(String fileName, Uint8List bytes) async =>
    shareFileBytes(
        fileName: fileName, bytes: bytes, mimeType: 'application/json');
