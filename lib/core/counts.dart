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

/// غرف: «غرفة واحدة» / «غرفتين» / «4 غرف» / «11 غرفة».
String roomsPhrase(int n) => countPhrase(
      n,
      one: 'غرفة واحدة',
      two: 'غرفتين',
      few: 'غرف',
      many: 'غرفة',
    );

/// نقاط: «نقطة واحدة» / «نقطتين» / «3 نقاط» / «11 نقطة».
String pointsPhrase(int n) => countPhrase(
      n,
      one: 'نقطة واحدة',
      two: 'نقطتين',
      few: 'نقاط',
      many: 'نقطة',
    );

/// غرف متفوتَرة (اتفحصت في فاتورة محفوظة): الصفة بتتبع العدد كمان —
/// «غرفة واحدة متفوتَرة» / «غرفتين متفوتَرتين» / «3 غرف متفوتَرة».
String invoicedRoomsPhrase(int n) => countPhrase(
      n,
      one: 'غرفة واحدة متفوتَرة',
      two: 'غرفتين متفوتَرتين',
      few: 'غرف متفوتَرة',
      many: 'غرفة متفوتَرة',
    );

/// أدوار: «دور واحد» / «دورين» / «3 أدوار» / «11 دور».
String floorsPhrase(int n) => countPhrase(
      n,
      one: 'دور واحد',
      two: 'دورين',
      few: 'أدوار',
      many: 'دور',
    );

/// أيام: «يوم واحد» / «يومين» / «5 أيام» / «11 يوماً».
String daysPhrase(int n) => countPhrase(
      n,
      one: 'يوم واحد',
      two: 'يومين',
      few: 'أيام',
      many: 'يوماً',
    );

/// بنود: «بند واحد» / «بندين» / «3 بنود» / «11 بنداً».
String linesPhrase(int n) => countPhrase(
      n,
      one: 'بند واحد',
      two: 'بندين',
      few: 'بنود',
      many: 'بنداً',
    );

/// خامات: «خامة واحدة» / «خامتين» / «4 خامات» / «11 خامة».
String itemsPhrase(int n) => countPhrase(
      n,
      one: 'خامة واحدة',
      two: 'خامتين',
      few: 'خامات',
      many: 'خامة',
    );

/// دفعات: «دفعة واحدة» / «دفعتين» / «4 دفعات» / «11 دفعة».
String paymentsPhrase(int n) => countPhrase(
      n,
      one: 'دفعة واحدة',
      two: 'دفعتين',
      few: 'دفعات',
      many: 'دفعة',
    );

/// عملاء: «عميل واحد» / «عميلين» / «4 عملاء» / «11 عميلاً».
String clientsPhrase(int n) => countPhrase(
      n,
      one: 'عميل واحد',
      two: 'عميلين',
      few: 'عملاء',
      many: 'عميلاً',
    );

/// شغلانات: «شغلانة واحدة» / «شغلانتين» / «4 شغلانات» / «11 شغلانة».
String jobsPhrase(int n) => countPhrase(
      n,
      one: 'شغلانة واحدة',
      two: 'شغلانتين',
      few: 'شغلانات',
      many: 'شغلانة',
    );

/// فواتير: «فاتورة واحدة» / «فاتورتين» / «4 فواتير» / «11 فاتورة».
String invoicesPhrase(int n) => countPhrase(
      n,
      one: 'فاتورة واحدة',
      two: 'فاتورتين',
      few: 'فواتير',
      many: 'فاتورة',
    );

/// كشوف خامات: «كشف واحد» / «كشفين» / «4 كشوف خامات» / «11 كشف خامات».
String materialsPhrase(int n) => countPhrase(
      n,
      one: 'كشف خامات واحد',
      two: 'كشفين خامات',
      few: 'كشوف خامات',
      many: 'كشف خامات',
    );

/// أسئلة: «سؤال واحد» / «سؤالين» / «5 أسئلة» / «11 سؤالاً».
String questionsPhrase(int n) => countPhrase(
      n,
      one: 'سؤال واحد',
      two: 'سؤالين',
      few: 'أسئلة',
      many: 'سؤالاً',
    );

/// دقائق: «دقيقة واحدة» / «دقيقتين» / «5 دقائق» / «11 دقيقة».
String minutesPhrase(int n) => countPhrase(
      n,
      one: 'دقيقة واحدة',
      two: 'دقيقتين',
      few: 'دقائق',
      many: 'دقيقة',
    );
