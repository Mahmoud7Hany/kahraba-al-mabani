// ══ counts.dart — صيغة العدد بالعربي ══
// بيعمل إيه: العربي مش بياخد جمع واحد: 1 مفرد، 2 مثنى، 3–10 جمع، و11 وفوق مفرد — الدالة بترجّع العبارة كاملة بالرقم.
// أهم اللي جواه: countPhrase وresultsPhrase وsectionsPhrase وchaptersPhrase.
// تعدّل إيه فين: أي جملة فيها عدد في التطبيق تمر من هنا؛ لو عايز صيغة جديدة (مجلد/سطر/عميل) ضيف دالة هنا ومتكتبش الصيغة في الشاشة.
// بيعتمد على: مستقل — بيستخدمه library_page وsearch_page وmy_library_page.

// counts.dart — صيغة العدد بالعربي في مكان واحد.
// العربي مش بياخد جمع واحد لكل الأعداد: 1 مفرد، 2 مثنى، 3–10 جمع،
// و11 وفوق مفرد. «9 نتيجة» غلط، الصح «9 نتائج»، و«11 نتائج» غلط،
// الصح «11 نتيجة». الدالة دي بترجّع العبارة كاملة بالرقم.
String countPhrase(
  int n, {
  required String one,
  required String two,
  required String few,
  required String many,
}) {
  if (n == 1) return one;
  if (n == 2) return two;
  if (n >= 3 && n <= 10) return '$n $few';
  return '$n $many';
}

/// نتايج البحث: «نتيجة واحدة» / «نتيجتان» / «9 نتائج» / «11 نتيجة».
String resultsPhrase(int n) => countPhrase(
      n,
      one: 'نتيجة واحدة',
      two: 'نتيجتان',
      few: 'نتائج',
      many: 'نتيجة',
    );

/// أقسام البحث: «قسم واحد» / «قسمين» / «4 أقسام» / «11 قسم».
String sectionsPhrase(int n) => countPhrase(
      n,
      one: 'قسم واحد',
      two: 'قسمين',
      few: 'أقسام',
      many: 'قسم',
    );

/// فصول الموسوعة: «فصل واحد» / «فصلين» / «42 فصل» / «11 فصلاً».
String chaptersPhrase(int n) => countPhrase(
      n,
      one: 'فصل واحد',
      two: 'فصلين',
      few: 'فصول',
      many: 'فصلاً',
    );
