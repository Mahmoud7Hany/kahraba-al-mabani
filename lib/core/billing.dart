// ══ billing.dart — محاسبة الزبون وحساب الشغل ══
// بيعمل إيه: أنواع النقط وأسعارها الاسترشادية، وتكلفة الشغلانة، وخطوات الاتفاق مع الزبون.
// أهم اللي جواه: PointType وpointTypes وJobCost وpointsTotal وagreementSteps وpriceDate.
// تعدّل إيه فين: أسعار النقط وتاريخها من هنا (الأسعار استرشادية وقابلة للتعديل، والتطبيق مايفرضش سعر)؛ نص خطوات الاتفاق هنا كمان.
// بيعتمد على: core/founding.dart — وبيستخدمه billing_page وfounding_page وinvoice_pdf.

// billing.dart — منطق محاسبة الزبون وحساب الشغل (دوال نقية)
// قاعدة ثابتة: كل الأسعار هنا استرشادية وبتاريخها، وقابلة للتعديل
// من المستخدم. التطبيق لا يفرض سعراً على أحد.
import 'founding.dart';

/// تاريخ الأسعار الافتراضية المعروضة في التطبيق.
const String priceDate = 'نوفمبر 2026';

/// ملحوظة الأسعار الاسترشادية (تظهر مع كل سعر في القسم).
const String indicativeNote =
    'أسعار استرشادية — $priceDate — قابلة للتعديل حسب المنطقة والاتفاق.';

/// نوع نقطة واحد في حاسبة النقط.
class PointType {
  const PointType({
    required this.id,
    required this.title,
    required this.defaultPrice,
  });
  final String id;
  final String title;

  /// سعر النقطة الافتراضي بالجنيه (استرشادي — نوفمبر 2026).
  final double defaultPrice;
}

/// أنواع النقط في حاسبة المصنعية (النقطة = وحدة شغل واحدة).
const List<PointType> pointTypes = <PointType>[
  PointType(id: 'switch', title: 'مفتاح إنارة', defaultPrice: 120),
  PointType(id: 'socket', title: 'بريزة / مأخذ', defaultPrice: 150),
  PointType(id: 'lamp', title: 'لمبة / نقطة إنارة', defaultPrice: 100),
  PointType(id: 'fan', title: 'مروحة سقف', defaultPrice: 180),
  PointType(id: 'ac', title: 'تكييف', defaultPrice: 350),
  PointType(id: 'heater', title: 'سخان', defaultPrice: 250),
  PointType(id: 'washer', title: 'غسالة', defaultPrice: 180),
  PointType(id: 'dish', title: 'نقطة دش / ستالايت', defaultPrice: 150),
  PointType(id: 'data', title: 'نقطة نت / داتا', defaultPrice: 150),
  PointType(id: 'bell', title: 'جرس / إنتركم', defaultPrice: 200),
];

/// إجمالي مصنعية النقط = مجموع (عدد × سعر) لكل نوع.
double pointsTotal(
    Map<String, int> counts, Map<String, double> prices) {
  var total = 0.0;
  for (final type in pointTypes) {
    final count = counts[type.id] ?? 0;
    final price = prices[type.id] ?? type.defaultPrice;
    total += count * price;
  }
  return total;
}

/// إجمالي عدد النقط.
int pointsCountTotal(Map<String, int> counts) =>
    counts.values.fold<int>(0, (a, b) => a + b);

/// تكلفة الشغلانة الكاملة: خامات + مصنعية + إضافات.
class JobCost {
  const JobCost({
    required this.materials,
    required this.labor,
    required this.extras,
    required this.downPayment,
  });
  final double materials;
  final double labor;
  final double extras;
  final double downPayment;

  /// الإجمالي الكامل.
  double get total => materials + labor + extras;

  /// المتبقي بعد الدفعة المقدمة (لا يقل عن صفر).
  double get remaining =>
      (total - downPayment).clamp(0, double.infinity);
}

/// حساب تكلفة الشغلانة من المدخلات.
JobCost jobCost({
  required double materials,
  required double labor,
  required double extras,
  required double downPayment,
}) =>
    JobCost(
      materials: materials,
      labor: labor,
      extras: extras,
      downPayment: downPayment,
    );

/// عدد النقط التقديري من معالج التأسيس، جاهز لحاسبة النقط.
Map<String, int> pointsFromProject(String type, int rooms, int floors) {
  final estimate = estimatePoints(type, rooms, floors);
  return <String, int>{
    'switch': estimate['switch'] ?? 0,
    'socket': estimate['socket'] ?? 0,
    'lamp': estimate['lamp'] ?? 0,
    'fan': estimate['fan'] ?? 0,
    'ac': estimate['ac'] ?? 0,
    'heater': estimate['heater'] ?? 0,
    'washer': 1,
    'dish': 1,
    'data': estimate['data'] ?? 0,
    'bell': 1,
  };
}

/// خطوات الاتفاق مع الزبون (تظهر في قسم المحاسبة).
const List<String> agreementSteps = <String>[
  'اسمع الزبون الأول: إيه اللي عايزه بالظبط، وفين أماكن النقط، وإيه الأجهزة اللي عنده.',
  'اعمل معاينة وارفع المقاسات، واكتب كل نقطة في ورقة قبل ما تقول سعر.',
  'حدد نطاق الشغل كتابةً: إيه داخل في السعر وإيه خارج عنه (تكسير؟ محارة؟ تشطيب؟).',
  'اتفق على الخامات: على مين؟ لو على الزبون، اكتب الماركات والمقاسات المتفق عليها.',
  'حدد السعر والدفعات والمدة كتابةً، وخد دفعة مقدمة قبل بدء الشغل.',
  'اتفق على الضمان: مدة الضمان وإيه اللي يغطيه (مصنعية فقط، ولا خامات كمان).',
  'سلّم الشغل باختبار قدام الزبون، وخد باقي الحساب عند التسليم.',
];

/// بنود اتفاق مكتوب جاهز (ينسخها المستخدم ويعدّلها).
const List<String> agreementTerms = <String>[
  'نطاق الشغل: تأسيس/تشطيب/صيانة كما هو موضح في المخطط المتفق عليه.',
  'الخامات: على الزبون / على الفني (يُحدد عند الاتفاق) بالماركات المتفق عليها.',
  'السعر: يُحدد كتابةً قبل بدء الشغل، وأي إضافة خارج النطاق بسعر متفق عليه.',
  'الدفعات: دفعة مقدمة عند البدء، ودفعة عند منتصف الشغل، والباقي عند التسليم.',
  'المدة: تُحدد كتابةً، وأي تأخير بسبب الزبون أو ظروف خارجة يُمدد المدة.',
  'الضمان: ضمان مصنعية لمدة يحددها الاتفاق، ولا يشمل سوء الاستخدام.',
  'التسليم: باختبار كل الدوائر وتشغيل كل الأحمال قدام الزبون.',
];

/// نصائح سريعة للاتفاق.
const List<String> agreementTips = <String>[
  'ما تبدأش شغل من غير اتفاق مكتوب — حتى لو الزبون قريبك.',
  'صوّر الشغل قبل وبعد كل مرحلة، عشان تحمي نفسك وتحمي الزبون.',
  'لو الزبون غيّر حاجة في النص، اكتب التغيير وسعره قبل ما تنفذه.',
  'خد دفعة مقدمة تغطي يومياتك، وما تشتريش خامات من جيبك.',
];
