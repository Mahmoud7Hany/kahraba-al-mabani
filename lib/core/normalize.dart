// ══ normalize.dart — تطبيع النص العربي للبحث ══
// بيعمل إيه: يوحّد (أ إ آ) إلى (ا) و(ة) إلى (ه) و(ى) إلى (ي)، ويشيل التشكيل والتطويل، فالبحث يلقى الكلمة مهما كتبها المستخدم.
// أهم اللي جواه: normalizeArabic وarabicContains.
// تعدّل إيه فين: أي بحث في التطبيق لازم يمر من هنا قبل المقارنة؛ لو عايز تتجاهل حروف زيادة، عدّل هنا وبس.
// بيعتمد على: مستقل — بيستخدمه search_page وlibrary_page وaccounts.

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
