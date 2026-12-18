// ══ calculator.dart — منطق حاسب الغرف ══
// بيعمل إيه: بنود الحاسبة وغرفها ونظامي التسعير (عادي/قديم)، والحسابات المالية وتنسيق الأرقام والتواريخ وبناء نص الفاتورة.
// أهم اللي جواه: CalcItem وCalcRoom وInvoiceLine وPricingMode وeffectivePrice وroomTotal وgrandTotal وgroupDigits/formatMoney/formatDateIso/buildInvoiceText.
// تعدّل إيه فين: بنود أو أسعار أو غرف افتراضية: من هنا (defaultCalcItems وroomSuggestions)؛ أي تغيير في شكل الأرقام المعروضة (فواصل الآلاف) في groupDigits/formatMoney بس.
// بيعتمد على: core/billing.dart — وبيستخدمه app_state وحاسب الغرف والفواتير والبحث.

// calculator.dart — منطق حاسب الغرف (دوال نقية قابلة للاختبار)
// نظاما تسعير بزر تبديل:
// (أ) عادي — كل النقاط بالسعر الحالي.
// (ب) قديم — للوحدات المتأسسة من سنين بسعر قديم: سعر النقطة =
//     متوسط السعر القديم والحالي، والبنود الجديدة (isNew) تُحاسب
//     دائماً بالسعر الحالي بدون متوسط.
// قاعدة ثابتة: الأسعار الافتراضية هنا استرشادية وبتاريخها، وقابلة
// للتعديل من المستخدم — التطبيق لا يفرض سعراً على أحد.
import 'dart:convert';
import 'dart:math' as math;
import 'billing.dart';

/// مصدر الأسعار الافتراضية (يظهر في الواجهة مع كل سعر).
/// القاعدة الدائمة: كل رقم أو معلومة فنية لازم لها مصدر ظاهر.
const String calcPricesSource =
    'أسعار مبدئية استرشادية — $priceDate — من النسخة المرجعية '
    'لحاسب الكهرباء. عدّلها على سعرك الفعلي قبل أي اتفاق.';

/// نظام التسعير.
enum PricingMode {
  normal,
  old,
}

extension PricingModeId on PricingMode {
  String get id => switch (this) {
        PricingMode.normal => 'normal',
        PricingMode.old => 'old',
      };

  String get title => switch (this) {
        PricingMode.normal => 'النظام العادي',
        PricingMode.old => 'النظام القديم',
      };

  String get hint => switch (this) {
        PricingMode.normal =>
          'كل نقطة بتتحاسب بالسعر الحالي اللي حددته في الأسعار.',
        PricingMode.old =>
          'البنود القديمة بتتحاسب بمتوسط السعر القديم والحالي. '
              'البنود الجديدة بتتحاسب بالسعر الحالي فقط.',
      };
}

PricingMode pricingModeFromId(String? id) =>
    id == 'old' ? PricingMode.old : PricingMode.normal;

/// بند واحد في حاسب الغرف (نقطة إنارة، بريزة...).
class CalcItem {
  CalcItem({
    required this.id,
    required this.name,
    required this.currentPrice,
    this.oldPrice,
    this.isNew = false,
  });

  factory CalcItem.fromJson(Map<String, dynamic> json) => CalcItem(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        currentPrice: (json['currentPrice'] as num?)?.toDouble() ?? 0,
        oldPrice: (json['oldPrice'] as num?)?.toDouble(),
        isNew: json['isNew'] as bool? ?? false,
      );

  final String id;
  String name;

  /// السعر الحالي بالجنيه للنقطة (استرشادي — نوفمبر 2026).
  double currentPrice;

  /// السعر القديم بالجنيه للنقطة (null = لم يُدخل).
  double? oldPrice;

  /// بند جديد: يُحاسب بالسعر الحالي فقط حتى في النظام القديم.
  bool isNew;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'currentPrice': currentPrice,
        'oldPrice': oldPrice,
        'isNew': isNew,
      };

  CalcItem copyWith({
    String? name,
    double? currentPrice,
    double? oldPrice,
    bool? isNew,
  }) =>
      CalcItem(
        id: id,
        name: name ?? this.name,
        currentPrice: currentPrice ?? this.currentPrice,
        oldPrice: oldPrice ?? this.oldPrice,
        isNew: isNew ?? this.isNew,
      );
}

/// البنود الافتراضية (من النسخة المرجعية لحاسب الكهرباء — أسعار
/// مبدئية استرشادية بتاريخ نوفمبر 2026، قابلة للتعديل).
final List<CalcItem> defaultCalcItems = <CalcItem>[
  CalcItem(id: 'c1', name: 'نقطة إنارة', currentPrice: 150, oldPrice: 90),
  CalcItem(id: 'c2', name: 'نقطة بريزة', currentPrice: 150, oldPrice: 90),
  CalcItem(id: 'c3', name: 'نقطة بريزة قوى', currentPrice: 250, oldPrice: 150),
  CalcItem(id: 'c4', name: 'نقطة نت (داتا)', currentPrice: 200, oldPrice: 120),
  CalcItem(id: 'c5', name: 'نقطة تكييف', currentPrice: 400, oldPrice: 250),
  CalcItem(id: 'c6', name: 'نقطة سخان', currentPrice: 300, oldPrice: 180),
  CalcItem(id: 'c7', name: 'نقطة مروحة سقف', currentPrice: 200, oldPrice: 120),
  CalcItem(id: 'c8', name: 'سبوت / إضاءة مخفية', currentPrice: 120, oldPrice: 70),
  CalcItem(id: 'c9', name: 'نقطة جرس / انتركم', currentPrice: 200, oldPrice: 120),
  CalcItem(id: 'c10', name: 'لوحة / قاطع', currentPrice: 300, oldPrice: 180),
  // بند صاعد (ريزر): سعر مبدئي استرشادي كباقي البنود الافتراضية،
  // يُعدَّل من الأسعار قبل أي اتفاق.
  CalcItem(id: 'c11', name: 'نقطة صاعد', currentPrice: 300, oldPrice: 180),
];

/// اقتراحات أسماء غرف جاهزة.
const List<String> roomSuggestions = <String>[
  'صالة',
  'غرفة نوم',
  'غرفة أطفال',
  'مطبخ',
  'حمام',
  'طرقة',
  'بلكونة',
  'غرفة معيشة',
  'غرفة ضيوف',
  'سلم',
];

/// غرفة واحدة: اسمها وعدد نقاط كل بند فيها.
class CalcRoom {
  CalcRoom({
    required this.id,
    required this.name,
    Map<String, int>? counts,
  }) : counts = counts ?? <String, int>{};

  factory CalcRoom.fromJson(Map<String, dynamic> json) {
    final counts = <String, int>{};
    final raw = json['counts'];
    if (raw is Map<String, dynamic>) {
      raw.forEach((k, v) => counts[k] = (v as num?)?.toInt() ?? 0);
    }
    return CalcRoom(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      counts: counts,
    );
  }

  final String id;
  String name;

  /// عدد النقاط لكل بند (معرّف البند -> العدد).
  final Map<String, int> counts;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'counts': counts,
      };
}

/// معرّف فريد محلي (للغرف والبنود والعملاء).
/// عدّاد يضمن إن كل معرّف مختلف حتى لو اتولدوا في نفس اللحظة
/// (19/12/2026 — عيب 1): على الويب دقة الساعة مللي ثانية، فاستدعاءين
/// ورا بعض كانوا بياخدوا نفس المعرّف — وده اللي كان بيخلي «جرّب مثال
/// جاهز» يعمل غرفتين بنفس الـid واحدة فاضية.
int _calcIdSeq = 0;

String newCalcId(String prefix) {
  _calcIdSeq++;
  final rand = math.Random().nextInt(1 << 20);
  return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_calcIdSeq}_$rand';
}

/// رقم غير سالب من أي مدخل (نص أو رقم) — القيم الفاسدة تصبح صفراً.
double toSafeMoney(dynamic value) {
  final n = value is num
      ? value.toDouble()
      : double.tryParse(value?.toString() ?? '');
  if (n == null || !n.isFinite || n < 0) return 0;
  return n;
}

/// عدد نقاط غير سالب (صحيح) من أي مدخل.
int toSafeQty(dynamic value) {
  final n = toSafeMoney(value).floor();
  // حد أعلى بعيد جداً عن أي استخدام حقيقي — للحماية من رقم ضخم بالغلط.
  return n > 99999 ? 99999 : n;
}

/// سعر النقطة الفعّال حسب نظام التسعير.
/// - عادي: السعر الحالي دائماً.
/// - قديم: بند جديد -> السعر الحالي فقط (بدون متوسط)؛
///   بند قديم بلا سعر قديم مدخل -> السعر الحالي؛
///   غير ذلك -> متوسط القديم والحالي.
double effectivePrice(CalcItem item, PricingMode mode) {
  final current = toSafeMoney(item.currentPrice);
  if (mode == PricingMode.normal) return current;
  if (item.isNew) return current;
  final old = item.oldPrice;
  if (old == null) return current;
  return (current + toSafeMoney(old)) / 2;
}

/// إجمالي غرفة واحدة = مجموع (عدد × سعر فعّال) لكل بند.
double roomTotal(
    CalcRoom room, List<CalcItem> items, PricingMode mode) {
  var total = 0.0;
  for (final item in items) {
    total += toSafeQty(room.counts[item.id]) * effectivePrice(item, mode);
  }
  return total;
}

/// إجمالي بند واحد في كل الغرف (بالجنيه).
double itemTotal(String itemId, List<CalcRoom> rooms, List<CalcItem> items,
    PricingMode mode) {
  final item = items.where((i) => i.id == itemId).firstOrNull;
  if (item == null) return 0;
  final price = effectivePrice(item, mode);
  var total = 0.0;
  for (final room in rooms) {
    total += toSafeQty(room.counts[itemId]) * price;
  }
  return total;
}

/// إجمالي عدد نقاط بند واحد في كل الغرف.
int itemQtyTotal(String itemId, List<CalcRoom> rooms) {
  var total = 0;
  for (final room in rooms) {
    total += toSafeQty(room.counts[itemId]);
  }
  return total;
}

/// الإجمالي الكلي لكل الغرف.
double grandTotal(
    List<CalcRoom> rooms, List<CalcItem> items, PricingMode mode) {
  var total = 0.0;
  for (final room in rooms) {
    total += roomTotal(room, items, mode);
  }
  return total;
}

/// إجمالي عدد النقاط في كل الغرف.
int grandPointsTotal(List<CalcRoom> rooms) {
  var total = 0;
  for (final room in rooms) {
    total += room.counts.values.fold<int>(0, (a, b) => a + toSafeQty(b));
  }
  return total;
}

/// سطر واحد في الفاتورة (بند × عدد × سعر) — يُخزَّن كربط مع
/// شغلانة العميل في قسم الحسابات، فيظهر في فاتورة الشغلانة
/// والعميل كما ظهر في فاتورة الحاسب بالضبط.
class InvoiceLine {
  InvoiceLine({
    required this.group,
    required this.label,
    required this.qty,
    required this.unitPrice,
  });

  factory InvoiceLine.fromJson(Map<String, dynamic> json) => InvoiceLine(
        group: json['group'] as String? ?? '',
        label: json['label'] as String? ?? '',
        qty: toSafeQty(json['qty']),
        unitPrice: toSafeMoney(json['unitPrice']),
      );

  /// اسم الغرفة (أو '' للبند العام).
  final String group;

  /// اسم البند (مع ملاحظة النظام القديم إن وجدت: « (متوسط)»...).
  final String label;
  final int qty;
  final double unitPrice;

  double get total => qty * unitPrice;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'group': group,
        'label': label,
        'qty': qty,
        'unitPrice': unitPrice,
      };
}

/// سطور الفاتورة من حالة الحاسب الحالية (مرتبة حسب الغرف).
/// كل غرفة بسطور بنودها التي عددها أكبر من صفر.
List<InvoiceLine> invoiceLines(
    List<CalcItem> items, List<CalcRoom> rooms, PricingMode mode) {
  final lines = <InvoiceLine>[];
  for (final room in rooms) {
    for (final item in items) {
      final qty = toSafeQty(room.counts[item.id]);
      if (qty == 0) continue;
      final note = mode == PricingMode.old
          ? (item.isNew ? ' (جديد)' : ' (متوسط)')
          : '';
      lines.add(InvoiceLine(
        group: room.name,
        label: '${item.name}$note',
        qty: qty,
        unitPrice: effectivePrice(item, mode),
      ));
    }
  }
  return lines;
}

/// تنسيق مبلغ بالعملة (أرقام صحيحة بلا كسور، وإلا كسران).
/// الرمز افتراضياً «ج.م»، ويُمرَّر رمز العملة من الإعدادات.
/// فواصل الآلاف في الأرقام: 22750 -> 22,750 و 22750.5 -> 22,750.50.
/// تعديل 18/12/2026 (تنظيم القوائم): الأرقام الكبيرة كانت بتتقري غلط
/// (22750) — الفاصلة بتفرّق بين الآلاف والآحاد. دالة نقية بتستخدمها
/// تنسيق الفلوس ونصوص الفواتير، فالتغيير بيظهر في كل مكان مرة واحدة.
String groupDigits(num value) {
  final v = toSafeMoney(value.toDouble());
  final whole = v.truncateToDouble() == v;
  final raw = whole ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
  final negative = raw.startsWith('-');
  final body = negative ? raw.substring(1) : raw;
  final dot = body.indexOf('.');
  final intPart = dot == -1 ? body : body.substring(0, dot);
  final fraction = dot == -1 ? '' : body.substring(dot);
  final out = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    if (i > 0 && (intPart.length - i) % 3 == 0) out.write(',');
    out.write(intPart[i]);
  }
  return '${negative ? '-' : ''}$out$fraction';
}

String formatMoney(double value, {String symbol = 'جنيه'}) {
  return '${groupDigits(value)} $symbol';
}

/// تنسيق تاريخ ISO (yyyy-MM-dd) إلى dd/mm/yyyy.
String formatDateIso(String iso) {
  if (iso.isEmpty) return '';
  final parts = iso.split('-');
  if (parts.length != 3) return iso;
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}

/// تاريخ اليوم بصيغة ISO (yyyy-MM-dd).
String todayIso() {
  final now = DateTime.now();
  final m = now.month.toString().padLeft(2, '0');
  final d = now.day.toString().padLeft(2, '0');
  return '${now.year}-$m-$d';
}

/// نص الفاتورة (للمشاركة واتساب والنسخ) — دالة نقية.
/// يبنيه من نفس البيانات التي تدخل في فاتورة PDF.
String buildInvoiceText({
  required String electricianName,
  required String customerName,
  required String date,
  required PricingMode mode,
  required List<CalcItem> items,
  required List<CalcRoom> rooms,
  String invoiceTitle = 'فاتورة أعمال كهرباء',
  String currencySymbol = 'جنيه',
}) {
  final lines = <String>[
    '⚡ $invoiceTitle',
    'النظام: ${mode.title}${mode == PricingMode.old ? ' (متوسط القديم والحالي، والبنود الجديدة بالسعر الحالي)' : ' (السعر الحالي)'}',
    'الكهربائي: ${electricianName.isEmpty ? '—' : electricianName} | العميل: ${customerName.isEmpty ? '—' : customerName} | التاريخ: ${formatDateIso(date)}',
    '——————————',
  ];
  final invoice = invoiceLines(items, rooms, mode);
  if (invoice.isEmpty) {
    lines.add('لسه مفيش بنود في الفاتورة.');
  } else {
    var currentGroup = '';
    for (final line in invoice) {
      if (line.group != currentGroup) {
        currentGroup = line.group;
        // إجمالي المجموعة بيتجمع من سطورها نفسها مش بحث بالاسم — عشان
        // غرفتين بنفس الاسم («حمام» مرتين) ما ياخدوش نفس الإجمالي.
        var groupTotal = 0.0;
        for (final l in invoice) {
          if (l.group == currentGroup) groupTotal += l.total;
        }
        lines.add(
            '🏠 $currentGroup (إجمالي: ${formatMoney(groupTotal, symbol: currencySymbol)})');
      }
      lines.add(
          '· ${line.label}: ${line.qty} × ${formatMoney(line.unitPrice, symbol: currencySymbol)} = ${formatMoney(line.total, symbol: currencySymbol)}');
    }
  }
  lines
    ..add('——————————')
    ..add(
        'الإجمالي النهائي: ${formatMoney(grandTotal(rooms, items, mode), symbol: currencySymbol)}')
    ..add('الأسعار بـ$currencySymbol — $indicativeNote');
  return lines.join('\n');
}

/// تحويل JSON (متسامح: أي بيانات فاسدة ترجع القيمة الافتراضية).
List<CalcItem> calcItemsFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return List<CalcItem>.from(defaultCalcItems);
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    final items = decoded
        .whereType<Map<String, dynamic>>()
        .map(CalcItem.fromJson)
        .where((i) => i.id.isNotEmpty && i.name.isNotEmpty)
        .toList();
    return items.isEmpty
        ? List<CalcItem>.from(defaultCalcItems)
        : items;
  } catch (_) {
    return List<CalcItem>.from(defaultCalcItems);
  }
}

String calcItemsToJson(List<CalcItem> items) =>
    jsonEncode(items.map((i) => i.toJson()).toList());

List<CalcRoom> calcRoomsFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return <CalcRoom>[];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(CalcRoom.fromJson)
        .where((r) => r.id.isNotEmpty && r.name.isNotEmpty)
        .toList();
  } catch (_) {
    return <CalcRoom>[];
  }
}

String calcRoomsToJson(List<CalcRoom> rooms) =>
    jsonEncode(rooms.map((r) => r.toJson()).toList());
