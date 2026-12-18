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

/// تحويل رقم مكتوب بالعربي أو الإنجليزي إلى double (19/12/2026).
/// المستخدم بيكتب «٥» أو «۵» أو «5» — كلهم لازم يتحسبوا. بترجّع null
/// لو النص مش رقم. الفاصلة العربية «٫» والنقطة والفواصل بتتشال.
double? parseNumber(String input) {
  var t = input.trim();
  if (t.isEmpty) return null;
  const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
  const extendedArabic = '۰۱۲۳۴۵۶۷۸۹';
  final buf = StringBuffer();
  for (final rune in t.runes) {
    final ch = String.fromCharCode(rune);
    final ai = arabicIndic.indexOf(ch);
    final ea = extendedArabic.indexOf(ch);
    if (ai >= 0) {
      buf.write(ai);
    } else if (ea >= 0) {
      buf.write(ea);
    } else if (ch == '٫') {
      buf.write('.');
    } else if (ch == '٬' || ch == ',' || ch == ' ') {
      // فاصل آلاف — يتشال
    } else {
      buf.write(ch);
    }
  }
  t = buf.toString();
  return double.tryParse(t);
}
