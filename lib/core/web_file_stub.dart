// web_file_stub.dart — بديل غير الويب: التنزيل والمشاركة غير
// مدعومين، فيرجّعان false فيرجع المتصل للبديل (نسخ النص).
import 'dart:typed_data';

Future<bool> downloadTextFile(String fileName, Uint8List bytes) async =>
    false;

bool get canShareTextFile => false;

Future<bool> shareTextFile(String fileName, Uint8List bytes) async => false;

Future<Uint8List?> pickFileBytes({required String accept}) async => null;

Future<String?> pickFileText({required String accept}) async => null;

Future<bool> downloadFileBytes({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
}) async =>
    false;

bool canShareFile({required String mimeType}) => false;

Future<bool> shareFileBytes({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
}) async =>
    false;

bool openUrlNewTab(String url) => false;

Future<bool> printPdfBytes(Uint8List bytes) async => false;
