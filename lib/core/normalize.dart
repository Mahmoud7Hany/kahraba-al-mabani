// normalize.dart — تطبيع النص العربي للبحث
// يحوّل (أ إ آ) إلى (ا)، و(ة) إلى (ه)، و(ى) إلى (ي)،
// ويحذف التشكيل والتطويل، حتى يجد البحث الكلمة مهما كتبها المستخدم.
String normalizeArabic(String input) {
  var text = input;
  // حذف التشكيل (الحركات والتنوين والشدة) والتطويل.
  text = text.replaceAll(RegExp('[ً-ٕٓ-ٰٟـ]'), '');
  text = text.replaceAll(RegExp('[أإآٱ]'), 'ا');
  text = text.replaceAll('ة', 'ه');
  text = text.replaceAll('ى', 'ي');
  text = text.replaceAll('ؤ', 'و');
  text = text.replaceAll('ئ', 'ي');
  return text.trim().toLowerCase();
}

/// هل يحتوي [haystack] على [query] بعد التطبيع؟
bool arabicContains(String haystack, String query) {
  final q = normalizeArabic(query);
  if (q.isEmpty) return true;
  return normalizeArabic(haystack).contains(q);
}
