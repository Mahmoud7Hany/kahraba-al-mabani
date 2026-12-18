// ══ jobs.dart — خطة «شغل جديد» ══
// بيعمل إيه: المستخدم يختار نوع الشغل، والتطبيق يعمل خطة مرتبة لحد التسليم، والخطة تتحفظ عشان يرجع يكمل.
// أهم اللي جواه: JobTypeInfo وjobTypes وJobStage وhandoverChecklist وJobPlan (مع النسبة والتقدم) وjobsToJson.
// تعدّل إيه فين: مراحل أي نوع شغل أو قائمة التسليم: من هنا؛ نص الخطوات بيتعرض زي ما هو في jobs_page.
// بيعتمد على: core/calculator.dart — وبيستخدمه app_state وjobs_page وhome_page.

// jobs.dart — منطق «بدء شغل جديد» (دوال نقية قابلة للاختبار)
// المستخدم يختار هيعمل إيه، والتطبيق يعمل له خطة مرتبة يمشي عليها
// بالترتيب لحد التسليم، زي ما اتفق مع العميل. الخطة تتحفظ
// (SharedPreferences) عشان يرجع للشغلانة ويكملها.
// الاتفاق والسعر من قسم المحاسبة يدخلوا في الخطة تلقائياً.
import 'dart:convert';

import 'calculator.dart';

/// أنواع الشغلانات في «بدء شغل جديد».
class JobTypeInfo {
  const JobTypeInfo({
    required this.id,
    required this.title,
    required this.desc,
    required this.defaultDays,
  });
  final String id;
  final String title;
  final String desc;

  /// المدة التقديرية الافتراضية بالأيام.
  final int defaultDays;
}

/// الأنواع المتاحة.
const List<JobTypeInfo> jobTypes = <JobTypeInfo>[
  JobTypeInfo(
    id: 'found-apt',
    title: 'تأسيس شقة',
    desc: 'تأسيس شقة سكنية من الصفر حتى التسليم.',
    defaultDays: 7,
  ),
  JobTypeInfo(
    id: 'found-house',
    title: 'تأسيس بيت',
    desc: 'تأسيس بيت بأدوار وصواعد ولوحات فرعية.',
    defaultDays: 14,
  ),
  JobTypeInfo(
    id: 'finish',
    title: 'تشطيب',
    desc: 'تشطيب بعد التأسيس: مفاتيح وبرايز ولمبات ولوحة.',
    defaultDays: 3,
  ),
  JobTypeInfo(
    id: 'maint',
    title: 'صيانة',
    desc: 'صيانة وإصلاح عطل أو تحديث دائرة موجودة.',
    defaultDays: 1,
  ),
  JobTypeInfo(
    id: 'panel',
    title: 'تركيب لوحة',
    desc: 'تركيب أو تغيير لوحة توزيع وقواطعها.',
    defaultDays: 2,
  ),
  JobTypeInfo(
    id: 'circuits',
    title: 'إضافة دوائر',
    desc: 'إضافة دوائر جديدة (تكييف، سخان، برايز) للوحة موجودة.',
    defaultDays: 2,
  ),
];

/// مرحلة واحدة في خطة الشغلانة.
class JobStage {
  const JobStage({required this.title, required this.details});
  final String title;
  final String details;
}

/// قائمة التسليم النهائية (اختبار وتشغيل وتسليم للعميل).
const List<String> handoverChecklist = <String>[
  'اختبار كل دائرة: استمرارية وعزل وجهد',
  'تشغيل كل الأحمال قدام العميل',
  'اختبار زر القاطع التفاضلي RCD',
  'قياس مقاومة التأريض والتأكد منها',
  'مراجعة تثبيت الوشوش والغطيان',
  'تسليم مخطط اللوحة وأسماء الدوائر للعميل',
  'شرح مبسط للعميل: القواطع وإزاي يرجّع قاطع فصل',
  'توقيع العميل على الاستلام وتحصيل باقي الحساب',
];

/// مراحل الشغل بالترتيب حسب نوع الشغلانة.
List<JobStage> stagesForJob(String type) {
  switch (type) {
    case 'found-apt':
    case 'found-house':
      return const <JobStage>[
        JobStage(
          title: 'معاينة واتفاق',
          details: 'عاين المكان، واتفق مع العميل كتابةً على النطاق والسعر والدفعات والمدة.',
        ),
        JobStage(
          title: 'مخطط وأحمال',
          details: 'ارسم مخطط النقط والدوائر، وحدد اللوحة والقواطع.',
        ),
        JobStage(
          title: 'تكسير ومواسير وعلب',
          details: 'كسّر المسارات وثبّت المواسير والعلب حسب المخطط.',
        ),
        JobStage(
          title: 'سحب الأسلاك',
          details: 'اسحب الأسلاك بالمقاطع الصحيحة والتزم بألوان الأسلاك.',
        ),
        JobStage(
          title: 'لوحة وقواطع وتأريض',
          details: 'جمّع اللوحة وركّب القواطع ونفّذ التأريض.',
        ),
        JobStage(
          title: 'تشطيب وتركيب',
          details: 'ركّب المفاتيح والبرايز واللمبات بعد التشطيب.',
        ),
        JobStage(
          title: 'اختبار وتسليم',
          details: 'اختبر كل دائرة وشغّل الأحمال وسلّم للعميل.',
        ),
      ];
    case 'finish':
      return const <JobStage>[
        JobStage(
          title: 'مراجعة التأسيس',
          details: 'راجع الأسلاك والعلب قبل التشطيب، وتأكد من سلامة كل مسار.',
        ),
        JobStage(
          title: 'تركيب المفاتيح والبرايز',
          details: 'ركّب المفاتيح والبرايز والدوايات، واربط كل نقطة حسب مخططها.',
        ),
        JobStage(
          title: 'تجميع اللوحة',
          details: 'جمّع القواطع واكتب اسم كل دائرة على اللوحة.',
        ),
        JobStage(
          title: 'اختبار وتسليم',
          details: 'اختبر كل نقطة وشغّل الأحمال وسلّم للعميل.',
        ),
      ];
    case 'maint':
      return const <JobStage>[
        JobStage(
          title: 'تشخيص العطل',
          details: 'اسمع شكوى العميل، وافصل التيار، وحدد مكان العطل بالقياس.',
        ),
        JobStage(
          title: 'الإصلاح',
          details: 'صلّح أو بدّل الجزء التالف بنفس المواصفات أو أحسن.',
        ),
        JobStage(
          title: 'اختبار وتسليم',
          details: 'اختبر الدائرة وشغّل الحمل وسلّم للعميل واشرح اللي اتعمل.',
        ),
      ];
    case 'panel':
      return const <JobStage>[
        JobStage(
          title: 'فصل التيار والتجهيز',
          details: 'افصل التغذية الرئيسية وتأكد بعدم وجود جهد قبل أي شغل.',
        ),
        JobStage(
          title: 'تركيب اللوحة والقواطع',
          details: 'ثبّت اللوحة وجمّع القواطع حسب الدوائر.',
        ),
        JobStage(
          title: 'التوصيل والتأريض',
          details: 'وصّل الدخول والخروج والنيوترال والأرضي على البارات.',
        ),
        JobStage(
          title: 'اختبار وتسليم',
          details: 'اختبر كل قاطع واختبر الـ RCD وسلّم للعميل.',
        ),
      ];
    case 'circuits':
    default:
      return const <JobStage>[
        JobStage(
          title: 'معاينة اللوحة',
          details: 'راجع اللوحة الحالية: هل فيها مكان لقاطع جديد؟ وهل الكابل الرئيسي يتحمل؟',
        ),
        JobStage(
          title: 'تمديد الدائرة',
          details: 'مدّد ماسورة وسلك الدائرة الجديدة بالمقطع الصحيح.',
        ),
        JobStage(
          title: 'تركيب القاطع والتوصيل',
          details: 'ركّب القاطع في اللوحة ووصّل الدائرة الجديدة.',
        ),
        JobStage(
          title: 'اختبار وتسليم',
          details: 'اختبر الدائرة الجديدة وشغّل حملها وسلّم للعميل.',
        ),
      ];
  }
}

/// خطة شغلانة كاملة (تتحفظ كـ JSON في SharedPreferences).
class JobPlan {
  JobPlan({
    required this.id,
    required this.type,
    required this.customerName,
    required this.phone,
    required this.address,
    required this.scope,
    required this.totalPrice,
    required this.downPayment,
    required this.startDate,
    required this.durationDays,
    required this.stageDone,
    required this.handoverDone,
    required this.notes,
    required this.createdAt,
  }) {
    // سعر 0 (قديم أو متسجَّل من غير اتفاق) = «غير محدد» مش صفر —
    // عشان العرض ما يقولش «إجمالي 0 جنيه» والمتبقي ما يبانش مدفوعاً.
    if (totalPrice == 0) totalPrice = null;
  }

  factory JobPlan.fromJson(Map<String, dynamic> json) {
    final plan = JobPlan(
      id: json['id'] as String,
      type: json['type'] as String,
      customerName: json['customerName'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      address: json['address'] as String? ?? '',
      scope: json['scope'] as String? ?? '',
      totalPrice: (json['totalPrice'] as num?)?.toDouble(),
      downPayment: (json['downPayment'] as num?)?.toDouble() ?? 0,
      startDate: json['startDate'] as String? ?? '',
      durationDays: (json['durationDays'] as num?)?.toInt() ?? 1,
      stageDone: (json['stageDone'] as List? ?? <dynamic>[])
          .map((e) => e == true)
          .toList(),
      handoverDone: (json['handoverDone'] as List? ?? <dynamic>[])
          .map((e) => e == true)
          .toList(),
      notes: json['notes'] as String? ?? '',
      createdAt: json['createdAt'] as String? ?? '',
    );
    // عدد المراحل بيتغيّر مع النسخ، فبنضبط طول القوائم عشان أي وصول
    // بالفهرس ما يرميش RangeError على خطة محفوظة قديمة.
    plan.stageDone = _fitBools(plan.stageDone, stagesForJob(plan.type).length);
    plan.handoverDone =
        _fitBools(plan.handoverDone, handoverChecklist.length);
    return plan;
  }

  final String id;
  final String type;
  String customerName;
  String phone;
  String address;
  String scope;

  /// السعر المتفق عليه — null يعني «غير محدد» (فاضي عند الإنشاء،
  /// أو شغلانة قديمة بسعر 0).
  double? totalPrice;
  double downPayment;
  String startDate;
  int durationDays;
  List<bool> stageDone;
  List<bool> handoverDone;
  String notes;
  final String createdAt;

  /// عنوان نوع الشغلانة.
  String get typeTitle => jobTypes
      .firstWhere((t) => t.id == type, orElse: () => jobTypes.first)
      .title;

  /// المراحل (تتولد من النوع).
  List<JobStage> get stages => stagesForJob(type);

  /// المتبقي من الحساب — null لما السعر غير محدد (مش 0، عشان
  /// ما يبانش كأنه مدفوع بالكامل).
  double? get remaining =>
      totalPrice == null ? null : (totalPrice! - downPayment).clamp(0, double.infinity);

  /// نص السعر للعرض: «X جنيه» أو «غير محدد».
  String get totalPriceText => totalPriceTextWith('جنيه');

  /// نص السعر برمز العملة اللي المستخدم اختاره من الإعدادات (19/12/2026).
  String totalPriceTextWith(String symbol) => totalPrice == null
      ? 'غير محدد'
      : '${groupDigits(totalPrice!)} $symbol';

  /// نص المتبقي للعرض: «X جنيه» أو «غير محدد».
  String get remainingText => remainingTextWith('جنيه');

  /// نص المتبقي برمز العملة اللي المستخدم اختاره (19/12/2026).
  String remainingTextWith(String symbol) => remaining == null
      ? 'غير محدد'
      : '${groupDigits(remaining!)} $symbol';

  /// نسبة الإتمام للعرض — تقريب واحد في مكان واحد (round)،
  /// عشان كل الشاشات تكتب نفس الرقم.
  int get percent => (progress * 100).round();

  /// نسبة إتمام المراحل.
  double get progress {
    if (stageDone.isEmpty) return 0;
    return stageDone.where((e) => e).length / stageDone.length;
  }

  /// اكتملت كل المراحل؟
  bool get stagesComplete =>
      stageDone.isNotEmpty && stageDone.every((e) => e);

  /// اكتمل التسليم النهائي؟
  bool get handoverComplete =>
      handoverDone.isNotEmpty && handoverDone.every((e) => e);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'type': type,
        'customerName': customerName,
        'phone': phone,
        'address': address,
        'scope': scope,
        'totalPrice': totalPrice,
        'downPayment': downPayment,
        'startDate': startDate,
        'durationDays': durationDays,
        'stageDone': stageDone,
        'handoverDone': handoverDone,
        'notes': notes,
        'createdAt': createdAt,
      };
}

/// إنشاء خطة جديدة من نوع شغلانة، مع تعبئة السعر تلقائياً
/// من قسم المحاسبة (الاتفاق والسعر يدخلوا في الخطة).
JobPlan newJobPlan({
  required String type,
  String customerName = '',
  String phone = '',
  String address = '',
  String scope = '',
  // null = السعر مش متفق عليه بعد (فاضي في النموذج) → «غير محدد».
  double? totalPrice,
  double downPayment = 0,
  String startDate = '',
}) {
  final stages = stagesForJob(type);
  final days = jobTypes
      .firstWhere((t) => t.id == type, orElse: () => jobTypes.first)
      .defaultDays;
  return JobPlan(
    id: DateTime.now().millisecondsSinceEpoch.toString(),
    type: type,
    customerName: customerName,
    phone: phone,
    address: address,
    scope: scope,
    totalPrice: totalPrice,
    downPayment: downPayment,
    startDate: startDate,
    durationDays: days,
    stageDone: List<bool>.filled(stages.length, false),
    handoverDone: List<bool>.filled(handoverChecklist.length, false),
    notes: '',
    createdAt: DateTime.now().toIso8601String(),
  );
}

/// يضبط طول قائمة علامات على الطول المطلوب (بلا رمي).
List<bool> _fitBools(List<bool> current, int length) {
  if (current.length == length) return current;
  final fixed = List<bool>.filled(length, false);
  for (var i = 0; i < length && i < current.length; i++) {
    fixed[i] = current[i];
  }
  return fixed;
}

/// تحويل قائمة خطط من/إلى JSON للتخزين.
List<JobPlan> jobsFromJson(String raw) {
  // كل خطة بتتحلل لوحدها: خطة واحدة تالفة تتخطى وباقي الخطط بتفضل.
  // (قبل كده عنصر واحد تالف كان يرجع قائمة فاضية وكل الخطط تضيع.)
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return <JobPlan>[];
    final out = <JobPlan>[];
    for (final entry in decoded) {
      if (entry is! Map<String, dynamic>) continue;
      try {
        out.add(JobPlan.fromJson(entry));
      } catch (_) {
        // خطة تالفة — تتخطى.
      }
    }
    return out;
  } catch (_) {
    return <JobPlan>[];
  }
}

String jobsToJson(List<JobPlan> jobs) =>
    jsonEncode(jobs.map((j) => j.toJson()).toList());
