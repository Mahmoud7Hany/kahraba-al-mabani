// ══ field_kit.dart — عدة الشغل والسلامة والأعطال ══
// بيعمل إيه: بيانات مرجعية عملية للكهربائي: قائمة العدة، قائمة السلامة، جدول المقاسات السريع، دليل الأعطال، وتذكير الصيانة.
// أهم اللي جواه: ToolGroup وtoolGroups وsafetyChecklist وWireRow وwireQuickTable وFaultGuide وMaintenanceReminder.
// تعدّل إيه فين: أي بند يتضاف أو يتعدل في القوائم دي: من هنا (بيانات فقط، مفيش منطق) — والشاشة بتعرضها كما هي.
// بيعتمد على: مستقل — بيستخدمه field_page وreferences_page.

// field_kit.dart — عدة الشغل والسلامة والأعطال (بيانات مرجعية عملية)
// إضافات مفيدة للكهربائي كأداة شغل: قائمة العدة، وقائمة سلامة
// قبل بدء أي شغلانة، وجدول المقاسات السريع، ودليل الأعطال الشائعة،
// وتذكير بالصيانة الدورية. كلها بشرح بسيط ومنظمة في مكانها.

/// فئة عدة مع عناصرها.
class ToolGroup {
  const ToolGroup({required this.title, required this.items});
  final String title;
  final List<String> items;
}

/// قائمة عدة الشغل الأساسية.
const List<ToolGroup> toolGroups = <ToolGroup>[
  ToolGroup(
    title: 'عدة يدوية',
    items: <String>[
      'مفك عادة ومفك صليبة (معزولان)',
      'بنسة (كماشة) وبنسة قص',
      'قشارة أسلاك (ستريبر)',
      'مفتاح فرنساوي',
      'شاكوش وازميل',
      'متر قياس وشريط قياس',
    ],
  ),
  ToolGroup(
    title: 'عدة قياس واختبار',
    items: <String>[
      'أفوميتر (ملتيميتر)',
      'مفك اختبار (تستر)',
      'جهاز قياس التأريض (Earth Tester)',
      'بنسة أمبير (Clamp Meter)',
    ],
  ),
  ToolGroup(
    title: 'عدة تكسير وتثبيت',
    items: <String>[
      'هيلتي (شانيور تكسير)',
      'بنط تكسير وخواشة علب',
      'ميزان مياه صغير',
      'سلك سحب (سوستة)',
    ],
  ),
  ToolGroup(
    title: 'عدة سلامة',
    items: <String>[
      'قفازات عازلة',
      'نظارة حماية',
      'حذاء أمان',
      'كشاف رأس',
    ],
  ),
];

/// قائمة سلامة قبل بدء أي شغلانة (تُحفظ حالتها في التطبيق).
const List<String> safetyChecklist = <String>[
  'افصل التيار عن الدائرة اللي هتشتغل عليها',
  'تأكد بنفسك بعدم وجود جهد بمفك الاختبار أو الأفوميتر',
  'البس القفازات العازلة ونظارة الحماية',
  'تأكد أن العدة المعزولة سليمة ومش متشققة',
  'أبعد المياه والسوائل عن مكان الشغل',
  'عرّف اللي حواليك أنك شغال على الكهرباء',
  'ما تشتغلش وحدك على لوحة رئيسية أو جهد عالي',
  'جهّز طفاية حريق قريبة لو الشغل في مكان مغلق',
];

/// صف في جدول مقاسات الأسلاك والقواطع السريع (استرشادي).
class WireRow {
  const WireRow({
    required this.section,
    required this.amps,
    required this.breaker,
    required this.use,
  });
  final String section;
  final String amps;
  final String breaker;
  final String use;
}

/// جدول المقاسات السريع (استرشادي من الكود).
const List<WireRow> wireQuickTable = <WireRow>[
  WireRow(section: '1.5 مم²', amps: '16 أمبير', breaker: '10A', use: 'إنارة'),
  WireRow(section: '2.5 مم²', amps: '21 أمبير', breaker: '16A', use: 'برايز عامة'),
  WireRow(section: '4 مم²', amps: '28 أمبير', breaker: '20A', use: 'مطبخ / سخان / تكييف'),
  WireRow(section: '6 مم²', amps: '36 أمبير', breaker: '32A', use: 'أحمال متوسطة'),
  WireRow(section: '10 مم²', amps: '50 أمبير', breaker: '40A', use: 'تغذية فرعية'),
  WireRow(section: '16 مم²', amps: '66 أمبير', breaker: '50A', use: 'صاعد / تغذية رئيسية'),
];

/// دليل عطل شائع: الأعراض وخطوات الحل بالترتيب.
class FaultGuide {
  const FaultGuide({
    required this.title,
    required this.symptom,
    required this.steps,
  });
  final String title;
  final String symptom;
  final List<String> steps;
}

/// دليل الأعطال الشائعة وحلها خطوة بخطوة.
const List<FaultGuide> faultGuides = <FaultGuide>[
  FaultGuide(
    title: 'القاطع بيفصل على طول',
    symptom: 'كل ما ترفع القاطع يفصل فوراً أو بعد ثواني.',
    steps: <String>[
      'افصل كل الأحمال على الدائرة وجرّب ترفع القاطع لوحده.',
      // تعديل 18/12/2026 (تصحيح معلومة): قياس العزل بيتعمل بجهاز قياس
      // العزل (ميجر)، والأفوميتر العادي مش بيقيس العزل.
      'لو فصل من غير حمل: غالباً قصر (شورت) في السلك — قِس العزل بجهاز قياس العزل (ميجر / Insulation tester)، مش بالأفوميتر العادي.',
      'لو فصل مع حمل معين: احسب تيار الحمل وقارنه بأمبيرية القاطع والسلك.',
      'راجع التوصيلات: سلك مفكوك أو ملامس لجسم معدني يعمل قصر.',
      'ما تكبّرش القاطع قبل ما تتأكد أن السلك يتحمل — Ib ≤ In ≤ Iz.',
    ],
  ),
  FaultGuide(
    title: 'اللمبة بتطفي وتنوّر',
    symptom: 'اللمبة بتضعف أو بتطفي وتنور لوحدها.',
    steps: <String>[
      'افصل التيار وشدّ مسامير الدواية والمفتاح — أغلب الحالات سلك مفكوك.',
      'جرّب لمبة تانية سليمة في نفس الدواية.',
      'قِس الجهد عند اللمبة: لو أقل من 200 فولت راجع هبوط الجهد والوصلات.',
      'لو المشكلة في كل اللمبات: راجع النيوترال الرئيسي في اللوحة.',
    ],
  ),
  FaultGuide(
    title: 'بريزة مش شغالة (مفيش كهرباء)',
    symptom: 'بريزة واحدة أو مجموعة برايز مش شغالة.',
    steps: <String>[
      'تأكد أن القاطع بتاع الدائرة مرفوع ومش فاصل.',
      'قِس الجهد في البريزة بالأفوميتر أو مفك الاختبار.',
      'فكّ البريزة وراجع التوصيلات: فاز ونيوترال وأرضي في أماكنهم.',
      'لو مجموعة برايز: راجع أول بريزة في المسار — العطل غالباً فيها.',
    ],
  ),
  FaultGuide(
    title: 'ريحة شياط أو سخونة في بريزة',
    symptom: 'ريحة حرق أو البريزة سخنة عند اللمس.',
    steps: <String>[
      'افصل التيار فوراً وما تشغّلش الحمل تاني.',
      'فكّ البريزة وشوف: سلك محروق أو مسمار مفكوك أو بريزة متآكلة.',
      'غيّر البريزة والسلك التالف، وشدّ المسامير كويس.',
      'لو الحمل تقيل (سخان/تكييف): تأكد أن مقطع السلك والقاطع مناسبين.',
    ],
  ),
  FaultGuide(
    title: 'القاطع التفاضلي RCD بيفصل',
    symptom: 'الـ RCD بيفصل من غير سبب واضح.',
    steps: <String>[
      'افصل كل الأحمال وارفع الـ RCD: لو فصل يبقى العطل في التوصيلات أو الجهاز نفسه.',
      'شغّل الأحمال واحد واحد لحد ما تعرف أنهي جهاز بيفصله.',
      'راجع تسرب العزل: جهاز قديم أو سلك مبلل يسبب تسرب.',
      'تأكد أن النيوترال والأرضي مش متلامسين بعد الـ RCD.',
      'تذكير: الـ RCD حماية إضافية فقط، والأرضي إلزامي ولا يغني عنه.',
    ],
  ),
];

/// تذكير صيانة دورية.
class MaintenanceReminder {
  const MaintenanceReminder({
    required this.id,
    required this.title,
    required this.intervalMonths,
    required this.desc,
  });
  final String id;
  final String title;
  final int intervalMonths;
  final String desc;
}

/// تذكيرات الصيانة الدورية.
const List<MaintenanceReminder> maintenanceReminders =
    <MaintenanceReminder>[
  MaintenanceReminder(
    id: 'rcd-test',
    title: 'اختبار زر الـ RCD',
    intervalMonths: 1,
    desc: 'اضغط زر الاختبار (T) في القاطع التفاضلي كل شهر وتأكد أنه بيفصل ويرجع.',
  ),
  MaintenanceReminder(
    id: 'panel-check',
    title: 'مراجعة اللوحة والقواطع',
    intervalMonths: 6,
    desc: 'شدّ مسامير اللوحة، وراجع حرارة القواطع، وتأكد أن أسماء الدوائر واضحة.',
  ),
  MaintenanceReminder(
    id: 'earth-check',
    title: 'قياس مقاومة التأريض',
    intervalMonths: 12,
    desc: 'قِس مقاومة التأريض سنوياً بجهاز Earth Tester وتأكد أنها في الحدود المقبولة.',
  ),
  MaintenanceReminder(
    id: 'sockets-check',
    title: 'مراجعة البرايز والمفاتيح',
    intervalMonths: 6,
    desc: 'راجع البرايز والمفاتيح: أي سخونة أو صوت طقطقة أو غطاء مكسور يتغيّر فوراً.',
  ),
];
