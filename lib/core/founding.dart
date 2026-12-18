// ══ founding.dart — منطق معالج التأسيس ══
// بيعمل إيه: يولّد خطة تأسيس كاملة من الصفر حسب نوع المشروع وعدد الغرف والأدوار: خطوات، دوائر، خامات بكميات، وتقدير النقط.
// أهم اللي جواه: ProjectTypeInfo وprojectTypes وFoundingStep وFoundingMaterialItem وCircuitPlan وFoundingPlan.
// تعدّل إيه فين: أنواع المشاريع أو الخطوات أو معاملات حساب الخامات: من هنا؛ الشاشة بتعرض الخطة زي ما الدوال دي بترجّعها.
// بيعتمد على: dart:math — وبيستخدمه founding_page وprojects_page وbilling.dart.

// founding.dart — منطق معالج التأسيس (دوال نقية قابلة للاختبار)
// المعالج يسأل عن نوع المشروع (شقة/بيت/فيلا/محل) وعدد الغرف/الأدوار،
// ويولّد خطة كاملة من الصفر: الخطوات بالترتيب، والدوائر، والخامات
// بكميات تتغير حسب الاختيار، وتقدير عدد النقط لكل نوع.
// دي خطوات عملية عامة للتنفيذ، مش نص فصول الموسوعة.
import 'dart:math' as math;

/// أنواع المشاريع في معالج التأسيس.
class ProjectTypeInfo {
  const ProjectTypeInfo({
    required this.id,
    required this.title,
    required this.desc,
  });
  final String id;
  final String title;
  final String desc;
}

/// الأنواع المتاحة (شقة، بيت، فيلا، محل تجاري).
const List<ProjectTypeInfo> projectTypes = <ProjectTypeInfo>[
  ProjectTypeInfo(
    id: 'apartment',
    title: 'شقة',
    desc: 'تأسيس شقة سكنية من الصفر: غرف وصالة ومطبخ وحمام.',
  ),
  ProjectTypeInfo(
    id: 'house',
    title: 'بيت',
    desc: 'تأسيس بيت من دور أو أكثر: صواعد ولوحة رئيسية وفرعية.',
  ),
  ProjectTypeInfo(
    id: 'villa',
    title: 'فيلا',
    desc: 'تأسيس فيلا: أدوار متعددة وحديقة وسور وأنظمة خارجية.',
  ),
  ProjectTypeInfo(
    id: 'shop',
    title: 'محل تجاري',
    desc: 'تأسيس محل: واجهة وإضاءة عرض وبرايز أحمال وتكييف.',
  ),
];

/// خطوة واحدة في خطة التأسيس.
class FoundingStep {
  const FoundingStep({required this.title, required this.details});
  final String title;
  final String details;
}

/// خامة واحدة في قائمة الخامات (الكمية بالوحدة المكتوبة).
class FoundingMaterialItem {
  const FoundingMaterialItem({
    required this.name,
    required this.unit,
    required this.qty,
    required this.note,
  });
  final String name;
  final String unit;
  final int qty;
  final String note;
}

/// دائرة كهربائية مقترحة في لوحة التوزيع.
class CircuitPlan {
  const CircuitPlan({
    required this.name,
    required this.breaker,
    required this.wire,
  });
  final String name;
  final String breaker;
  final String wire;
}

/// خطة التأسيس الكاملة المولّدة من اختيارات المستخدم.
class FoundingPlan {
  const FoundingPlan({
    required this.type,
    required this.rooms,
    required this.floors,
    required this.steps,
    required this.materials,
    required this.circuits,
    required this.pointEstimate,
  });
  final String type;
  final int rooms;
  final int floors;
  final List<FoundingStep> steps;
  final List<FoundingMaterialItem> materials;
  final List<CircuitPlan> circuits;

  /// تقدير عدد النقط حسب النوع (مفتاح، بريزة، لمبة، مروحة، تكييف...).
  final Map<String, int> pointEstimate;

  /// إجمالي النقط التقديري.
  int get totalPoints =>
      pointEstimate.values.fold<int>(0, (a, b) => a + b);
}

/// خطوات التأسيس بالترتيب، وتتغير حسب نوع المشروع.
/// [withEarthing] false تحذف خطوة التأريض تماماً، وتغيّر تفاصيل
/// تجميع اللوحة (النيوترال فقط بلا أرضي).
List<FoundingStep> foundingSteps(String type, {bool withEarthing = true}) {
  final steps = <FoundingStep>[
    const FoundingStep(
      title: 'المعاينة ورفع المقاسات',
      details:
          'عاين المكان على الطبيعة، وارفع المقاسات، وحدد أماكن الأثاث والأجهزة، واتفق مع الزبون على أماكن كل نقطة قبل أي تكسير.',
    ),
    const FoundingStep(
      title: 'رسم مخطط التوزيع',
      details:
          'ارسم مخطط بسيط: أماكن المفاتيح والبرايز واللمبات واللوحة، ومسارات المواسير، وعدد الدوائر. المخطط ده هو مرجعك طول الشغلانة.',
    ),
    const FoundingStep(
      title: 'تحديد الأحمال ولوحة التوزيع',
      details:
          'احسب الأحمال التقريبية (تكييف، سخان، غسالة...)، وحدد حجم اللوحة وعدد القواطع، ولا تنسَ القاطع التفاضلي RCD — وهو حماية إضافية فقط وليس بديلاً عن التأريض.',
    ),
  ];
  if (type == 'house' || type == 'villa') {
    steps.add(
      const FoundingStep(
        title: 'الصواعد بين الأدوار',
        details:
            'مدّد كابل الصاعد الرئيسي من اللوحة الرئيسية للوحات الفرعية في كل دور، في ماسورة مستقلة، وسيب طول احتياطي عند كل لوحة.',
      ),
    );
  }
  if (type == 'villa') {
    steps.add(
      const FoundingStep(
        title: 'التغذية الخارجية والسور',
        details:
            'جهّز تغذية الحديقة وبوابة السور والإضاءة الخارجية بمواسير وكابلات مقاومة للمياه (IP65)، وقاطع مستقل لها.',
      ),
    );
  }
  if (type == 'shop') {
    steps.add(
      const FoundingStep(
        title: 'تغذية الواجهة والعرض',
        details:
            'خطط لإضاءة الواجهة وواجهة العرض وبرايز أجهزة العرض، بدوائر مستقلة، وراعِ أن المحل قد يحتاج تغذية 3 فاز حسب الأحمال.',
      ),
    );
  }
  steps.addAll(<FoundingStep>[
    const FoundingStep(
      title: 'التكسير وتثبيت المواسير والعلب',
      details:
          'كسّر المسارات حسب المخطط بعمق مناسب، وثبّت المواسير والعلب (مفاتيح وبرايز) بميزان، وغطِّ العلب قبل المحارة.',
    ),
    const FoundingStep(
      title: 'سحب الأسلاك',
      details:
          'اسحب الأسلاك بالمقاطع الصحيحة لكل دائرة (إنارة 1.5 مم²، برايز 2.5 مم²، تكييف وسخان 4 مم²)، والتزم بألوان الأسلاك المصرية، وسيب طول احتياطي عند كل علبة.',
    ),
    const FoundingStep(
      title: 'تركيب المفاتيح والبرايز واللمبات',
      details:
          'ركّب المفاتيح والبرايز والدوايات بعد التشطيب، واربط كل نقطة حسب مخططها، واختبر كل نقطة قبل تقفيل الوشوش.',
    ),
  ]);
  // تجميع اللوحة: من غير أرضي يتربط النيوترال فقط على بارته.
  steps.add(
    FoundingStep(
      title: 'تجميع لوحة التوزيع',
      details: withEarthing
          ? 'جمّع القواطع في اللوحة حسب الدوائر، واربط النيوترال والأرضي على البارات المخصصة، واكتب اسم كل دائرة على اللوحة.'
          : 'جمّع القواطع في اللوحة حسب الدوائر، واربط النيوترال على البارة المخصصة، واكتب اسم كل دائرة على اللوحة.',
    ),
  );
  // خطوة التأريض نفسها تظهر فقط لما المستخدم مختار بتوصيل أرضي.
  if (withEarthing) {
    steps.add(
      const FoundingStep(
        title: 'التأريض',
        details:
            'نفّذ التأريض بقضيب نحاس وسلك أرضي لكل الدوائر، وقِس مقاومته — الأرضي إلزامي لحماية الأجهزة والناس، والتفاضلي وحده لا يكفي.',
      ),
    );
  }
  steps.addAll(<FoundingStep>[
    const FoundingStep(
      title: 'الاختبار والقياس',
      details:
          'اختبر كل دائرة: استمرارية، وعزل، وجهد، وشغّل كل الأحمال، واختبر زر القاطع التفاضلي، وسجّل أي ملاحظة قبل التسليم.',
    ),
    const FoundingStep(
      title: 'التشطيب والتسليم',
      details:
          'قفّل الوشوش والغطيان، ونظّف المكان، وسلّم الزبون مخطط اللوحة وشرح مبسط لاستخدام القواطع، وخلّي معاه نسخة من الاتفاق.',
    ),
  ]);
  return steps;
}

/// الدوائر المقترحة للوحة حسب نوع المشروع وعدد الغرف.
List<CircuitPlan> foundingCircuits(String type, int rooms, int floors) {
  final circuits = <CircuitPlan>[
    CircuitPlan(
      name: 'إنارة الغرف ($rooms غرف)',
      breaker: '10A منحنى B',
      wire: '1.5 مم²',
    ),
    const CircuitPlan(
      name: 'برايز عامة',
      breaker: '16A منحنى B',
      wire: '2.5 مم²',
    ),
    const CircuitPlan(
      name: 'برايز مطبخ',
      breaker: '20A منحنى B',
      wire: '4 مم²',
    ),
    const CircuitPlan(
      name: 'سخان',
      breaker: '20A منحنى C',
      wire: '4 مم²',
    ),
    const CircuitPlan(
      name: 'تكييف',
      breaker: '25A منحنى C',
      wire: '4 مم²',
    ),
    const CircuitPlan(
      name: 'غسالة',
      breaker: '16A منحنى C',
      wire: '2.5 مم²',
    ),
  ];
  if (floors > 1) {
    circuits.add(
      CircuitPlan(
        name: 'صاعد الدور ($floors أدوار)',
        breaker: '40A رئيسي فرعي',
        wire: '10 مم²',
      ),
    );
  }
  if (type == 'shop') {
    circuits.add(
      const CircuitPlan(
        name: 'إضاءة واجهة وعرض',
        breaker: '16A منحنى B',
        wire: '2.5 مم²',
      ),
    );
  }
  return circuits;
}

/// تقدير عدد النقط حسب النوع — يربط التأسيس بحاسبة النقط.
Map<String, int> estimatePoints(String type, int rooms, int floors) {
  final perRoom = <String, int>{
    'switch': 2, // مفتاح
    'socket': 4, // بريزة
    'lamp': 2, // لمبة
    'fan': 1, // مروحة
  };
  final points = <String, int>{
    'switch': perRoom['switch']! * rooms,
    'socket': perRoom['socket']! * rooms,
    'lamp': perRoom['lamp']! * rooms,
    'fan': perRoom['fan']! * rooms,
    'ac': rooms, // تكييف: واحد تقريباً لكل غرفة
    'heater': 1,
    'data': 1,
  };
  if (type == 'house' || type == 'villa') {
    points['socket'] = points['socket']! + 4 * floors;
    points['lamp'] = points['lamp']! + 2 * floors;
    points['ac'] = points['ac']! + 1;
  }
  if (type == 'villa') {
    points['lamp'] = points['lamp']! + 4; // إنارة خارجية
    points['socket'] = points['socket']! + 4;
  }
  if (type == 'shop') {
    // المحل بيزيد برايز ولمبات مع كل مساحة/غرفة إضافية بدل رقم ثابت
    // (كان عدد الغرف المختار بيتجاهل تماماً في المحل).
    final extra = (rooms - 1).clamp(0, 11);
    points['switch'] = 4 + extra;
    points['socket'] = 10 + 2 * extra;
    points['lamp'] = 8 + 2 * extra;
    points['fan'] = 2 + extra;
    points['ac'] = 2 + extra;
    points['heater'] = 0;
  }
  return points;
}

/// قائمة الخامات بكميات تتغير حسب الاختيار.
/// [withEarthing] false تحذف خامات التأريض (السلك الأرضي وقضيب
/// التأريض) من القائمة.
List<FoundingMaterialItem> foundingMaterials(String type, int rooms, int floors,
    Map<String, int> points,
    {bool withEarthing = true}) {
  final switches = points['switch'] ?? 0;
  final sockets = points['socket'] ?? 0;
  final lamps = points['lamp'] ?? 0;
  final floorFactor = math.max(1, floors);
  final materials = <FoundingMaterialItem>[
    FoundingMaterialItem(
      name: 'ماسورة PVC 16 مم',
      unit: 'متر',
      qty: rooms * 18 * floorFactor,
      note: 'مسارات الإنارة والبرايز',
    ),
    FoundingMaterialItem(
      name: 'ماسورة PVC 23 مم',
      unit: 'متر',
      qty: 6 * floorFactor,
      note: 'الصاعد والتغذية الرئيسية',
    ),
    FoundingMaterialItem(
      name: 'سلك نحاس 1.5 مم²',
      unit: 'متر',
      qty: rooms * 40,
      note: 'دوائر الإنارة',
    ),
    FoundingMaterialItem(
      name: 'سلك نحاس 2.5 مم²',
      unit: 'متر',
      qty: rooms * 35,
      note: 'دوائر البرايز',
    ),
    FoundingMaterialItem(
      name: 'سلك نحاس 4 مم²',
      unit: 'متر',
      qty: rooms * 15,
      note: 'تكييف وسخان ومطبخ',
    ),
    FoundingMaterialItem(
      name: 'سلك أرضي أخضر/أصفر 2.5 مم²',
      unit: 'متر',
      qty: rooms * 20,
      note: 'تأريض كل الدوائر',
    ),
    FoundingMaterialItem(
      name: 'علبة ماجيك',
      unit: 'قطعة',
      qty: switches + sockets,
      note: 'علب المفاتيح والبرايز',
    ),
    FoundingMaterialItem(
      name: 'مفتاح إنارة',
      unit: 'قطعة',
      qty: switches,
      note: 'حسب عدد النقط',
    ),
    FoundingMaterialItem(
      name: 'بريزة (مأخذ)',
      unit: 'قطعة',
      qty: sockets,
      note: 'حسب عدد النقط',
    ),
    FoundingMaterialItem(
      name: 'دواية ولمبة',
      unit: 'قطعة',
      qty: lamps,
      note: 'حسب عدد النقط',
    ),
    FoundingMaterialItem(
      name: 'لوحة توزيع',
      unit: 'قطعة',
      qty: floorFactor,
      note: 'لوحة لكل دور في البيت والفيلا',
    ),
    FoundingMaterialItem(
      name: 'قاطع MCB + قاطع تفاضلي RCD',
      unit: 'قطعة',
      qty: 6 + floorFactor,
      note: 'حسب عدد الدوائر',
    ),
    const FoundingMaterialItem(
      name: 'قضيب تأريض نحاس + مشبك',
      unit: 'قطعة',
      qty: 1,
      note: 'التأريض إلزامي',
    ),
  ];
  // من غير أرضي: تُحذف خامات التأريض من القائمة.
  if (!withEarthing) {
    materials.removeWhere((item) =>
        item.name == 'سلك أرضي أخضر/أصفر 2.5 مم²' ||
        item.name == 'قضيب تأريض نحاس + مشبك');
  }
  return materials;
}

/// توليد خطة التأسيس الكاملة من اختيارات المستخدم.
/// [withEarthing] يُمرَّر للخطوات والخامات (افتراضياً بتوصيل أرضي).
FoundingPlan generateFoundingPlan(
  String type, {
  required int rooms,
  required int floors,
  bool withEarthing = true,
}) {
  final safeRooms = rooms.clamp(1, 12);
  final safeFloors = floors.clamp(1, 5);
  final points = estimatePoints(type, safeRooms, safeFloors);
  return FoundingPlan(
    type: type,
    rooms: safeRooms,
    floors: safeFloors,
    steps: foundingSteps(type, withEarthing: withEarthing),
    materials: foundingMaterials(type, safeRooms, safeFloors, points,
        withEarthing: withEarthing),
    circuits: foundingCircuits(type, safeRooms, safeFloors),
    pointEstimate: points,
  );
}
