// ══ calculators.dart — معادلات الحاسبات الـ15 ══
// بيعمل إيه: دوال نقية لكل حاسبة (أوم، تيار، هبوط جهد، أرضي، إضاءة، معامل قدرة، مقطع السلك...)، وتعاريف الحاسبات وحقولها.
// أهم اللي جواه: CalcField وCalcResult وCalculatorDef، ودوال ohmVoltage / loadCurrentSingle / voltageDropSingle / earthingResistance / lumenRequired / powerFactorKvar، وجداول المقاطع والأمبيرية.
// تعدّل إيه فين: أي معادلة أو جدول قيم: من هنا؛ أي حقل جديد في شاشة الحاسبة يتضاف في تعريف الحاسبة (CalcField) وهنا بس.
// بيعتمد على: dart:math فقط — وبيستخدمه calculators_page وlaws_page والبحث.

// calculators.dart — معادلات الحاسبات الـ15
// كل الدوال هنا دوال نقية قابلة للاختبار، بلا اعتماد على الواجهة.
// مصادر القيم: الكود المصري و IEC، والجداول المذكورة استرشادية.
// تنبيه ثابت: كل نتيجة استرشادية، والاعتماد النهائي على الكود المصري
// والمعايير والمهندس المسؤول عن الموقع.
import 'dart:math' as math;

/// مقاومية النحاس (أوم·مم²/م).
const double rhoCopper = 0.0175;

/// جدول مقاطع الأسلاك النحاسية (مم²) والتيار المسموح به (أمبير)
/// وقطر السلك الخارجي التقريبي (مم) — جداول استرشادية من الكود.
const List<double> wireSections = <double>[1.5, 2.5, 4, 6, 10, 16, 25, 35];
const List<double> wireAmpacity = <double>[16, 21, 28, 36, 50, 66, 88, 110];
const List<double> wireOuterDiameter =
    <double>[3.0, 3.6, 4.2, 5.0, 6.4, 7.6, 9.0, 10.5];

/// أمبيريات القواطع القياسية.
const List<double> breakerRatings =
    <double>[6, 10, 16, 20, 25, 32, 40, 50, 63];

/// مقاسات المواسير (مم) وأقطارها الداخلية التقريبية.
const List<double> conduitSizes = <double>[16, 20, 23, 25, 29, 32];
const List<double> conduitInnerDiameter =
    <double>[13.0, 17.0, 19.6, 21.6, 25.6, 28.6];

// ---------- دوال مرجعية مستقلة (تُستخدم في الاختبارات) ----------

/// قانون أوم: الجهد = التيار × المقاومة.
double ohmVoltage(double current, double resistance) => current * resistance;

/// القدرة: القدرة = الجهد × التيار.
double ohmPower(double voltage, double current) => voltage * current;

/// تيار فاز واحد: I = P / (V × PF).
double loadCurrentSingle(double powerW, double voltage, double pf) =>
    powerW / (voltage * pf);

/// تيار ثلاثة فاز: I = P / (√3 × V × PF).
double loadCurrentThree(double powerW, double voltage, double pf) =>
    powerW / (math.sqrt(3) * voltage * pf);

/// هبوط الجهد فاز واحد: VD = (2 × L × I × ρ) / A.
double voltageDropSingle(double length, double current, double section) =>
    (2 * length * current * rhoCopper) / section;

/// هبوط الجهد ثلاثة فاز: VD = (√3 × L × I × ρ) / A.
double voltageDropThree(double length, double current, double section) =>
    (math.sqrt(3) * length * current * rhoCopper) / section;

/// مقاومة قضيب تأريض واحد: R = (ρ / (2πL)) × (ln(8L/d) − 1).
/// تعديل 18/12/2026 (تصحيح خطأ حسابي): كانت ln(4L/d) — الصيغة الصح
/// لقضيب مدفون رأسي هي ln(8L/d). مثال 3 م و16 مم بمقاومية 100:
/// كانت 29.8 أوم وبقت 33.5 أوم.
double earthingResistance(double rho, double length, double diameterM) =>
    (rho / (2 * math.pi * length)) * (math.log(8 * length / diameterM) - 1);

/// اللومن المطلوب: (المساحة × اللوكس) / (معامل الاستفادة × معامل الصيانة).
double lumenRequired(
        double area, double lux, double utilization, double maintenance) =>
    (area * lux) / (utilization * maintenance);

/// تحسين معامل القدرة: kVAr = P × (tan φ1 − tan φ2).
double powerFactorKvar(double powerKw, double cos1, double cos2) {
  final tan1 = math.sqrt(1 - cos1 * cos1) / cos1;
  final tan2 = math.sqrt(1 - cos2 * cos2) / cos2;
  return powerKw * (tan1 - tan2);
}

// ---------- تعريف الحاسبات للواجهة ----------

/// حقل إدخال في حاسبة: رقمي أو قائمة اختيار.
class CalcField {
  const CalcField({
    required this.key,
    required this.label,
    this.unit = '',
    this.def = 0,
    this.options,
    this.positive = false,
  });
  final String key;
  final String label;
  final String unit;
  final double def;

  /// الحقل لازم يكون أكبر من صفر (مقام في معادلة) — الصفر مرفوض.
  final bool positive;
  /// إن وُجدت فالحقل قائمة اختيار، والقيم هي الأرقام المقابلة للخيارات.
  final List<(String, double)>? options;
}

/// نتيجة حاسبة: سطور النتيجة، وخطوات الحل بالأرقام، وتنبيه السلامة.
class CalcResult {
  const CalcResult({
    required this.lines,
    required this.steps,
    this.warning,
  });
  final List<String> lines;
  final List<String> steps;
  final String? warning;
}

/// تعريف حاسبة كاملة: حقولها ودالة حسابها.
class CalculatorDef {
  const CalculatorDef({
    required this.id,
    required this.title,
    required this.category,
    required this.desc,
    required this.fields,
    required this.compute,
  });
  final String id;
  final String title;
  final String category;
  final String desc;
  final List<CalcField> fields;
  final CalcResult Function(Map<String, double> v) compute;
}

const String _safetyNote =
    'النتيجة استرشادية. الاعتماد النهائي على الكود المصري والمعايير والمهندس المسؤول عن الموقع.';

String _fmt(double v, [int digits = 2]) {
  // أي قيمة غير منتهية (قسمة على صفر أو NaN) تظهر شرطة بدل Infinity.
  if (!v.isFinite) return '—';
  final s = v.toStringAsFixed(digits);
  // تعديل 18/12/2026 (إصلاح عيب عرض): القص كان بيشيل أصفار أي رقم صحيح،
  // فـ 450 واط كانت تظهر «45 واط» و2000 «2». بنقص الأصفار العشرية بس.
  if (!s.contains('.')) return s;
  return s.replaceFirst(RegExp(r'\.?0+$'), '');
}

/// منحنى القاطع الموحّد في التطبيق كله (حاسبة القاطع + صفحة القوانين).
/// تعديل 18/12/2026 (توحيد المعلومة): قبل كده كان الإنارة B والسخان C
/// والاستخدام العام C؛ بقى فيه قاعدة واحدة: B للمقاومي (إنارة وسخان)،
/// C للبرايز والاستخدام العام، D للمواتير.
String breakerCurveFor(int typeIndex) => switch (typeIndex) {
      0 => 'B (إنارة وأحمال مقاومية)',
      3 => 'B (سخان — حمل مقاومي)',
      2 => 'D (موتور بتيار بدء عالي)',
      _ => 'C (برايز واستخدام عام)',
    };

/// هل القيمة صالحة كمقام في قسمة؟
bool isPositiveInput(double v) => v.isFinite && v > 0;

/// نتيجة موحّدة لمُدخل خارج النطاق المسموح (19/12/2026): بتقول القاعدة
/// بدل ما الحاسبة تقبل قيمة غلط وتطلع نتيجة غلط.
CalcResult invalidRange(String fieldLabel, String rule) => CalcResult(
      lines: <String>['مش هينفع نحسب — في قيمة خارج النطاق'],
      steps: <String>['الحقل «$fieldLabel»: $rule.'],
      warning: _safetyNote,
    );

/// نتيجة موحّدة لمُدخل غير صالح (بدل Infinity أو NaN أو استثناء).
CalcResult invalidInput(String fieldLabel) => CalcResult(
      lines: const <String>['مش هينفع نحسب — في قيمة لازم تتعدّل'],
      steps: <String>['الحقل «$fieldLabel» لازم يكون أكبر من صفر.'],
      warning: _safetyNote,
    );

/// كل الحاسبات الـ15.
final List<CalculatorDef> allCalculators = <CalculatorDef>[
  // 1 — قانون أوم والقدرة
  CalculatorDef(
    id: 'ohm',
    title: 'حاسبة قانون أوم والقدرة',
    category: 'تحميل وحماية',
    // تعديل 18/12/2026: الوصف بقى كلام مفهوم للي خبرته صفر — الصيغة
    // نفسها موجودة جوه شاشة الحاسبة وفي صفحة القوانين.
    desc: 'بيحسب الفولت والقدرة من التيار والمقاومة',
    fields: const <CalcField>[
      CalcField(key: 'i', label: 'التيار', unit: 'أمبير', def: 10),
      CalcField(key: 'r', label: 'المقاومة', unit: 'أوم', def: 22),
    ],
    compute: (v) {
      final i = v['i']!;
      final r = v['r']!;
      final volt = ohmVoltage(i, r);
      final p = ohmPower(volt, i);
      return CalcResult(
        lines: <String>[
          'الجهد V = ${_fmt(volt)} فولت',
          'القدرة P = ${_fmt(p)} واط',
        ],
        steps: <String>[
          'V = I × R = ${_fmt(i)} × ${_fmt(r)} = ${_fmt(volt)} فولت',
          'P = V × I = ${_fmt(volt)} × ${_fmt(i)} = ${_fmt(p)} واط',
          'P = I² × R = ${_fmt(i)}² × ${_fmt(r)} = ${_fmt(p)} واط',
        ],
        warning: _safetyNote,
      );
    },
  ),
  // 2 — حاسبة أحمال
  CalculatorDef(
    id: 'load',
    title: 'حاسبة الأحمال',
    category: 'تحميل وحماية',
    desc: 'إجمالي الواط والتيار والاستهلاك الشهري والتكلفة التقديرية',
    fields: const <CalcField>[
      CalcField(key: 'lamp', label: 'عدد اللمبات (60 واط)', def: 10),
      CalcField(key: 'ac', label: 'عدد التكييفات (1500 واط تقديري)', def: 1),
      CalcField(key: 'fridge', label: 'عدد الثلاجات (200 واط)', def: 1),
      CalcField(key: 'heater', label: 'عدد السخانات (2000 واط)', def: 1),
      CalcField(key: 'washer', label: 'عدد الغسالات (500 واط)', def: 1),
      CalcField(key: 'fan', label: 'عدد المراوح (75 واط)', def: 2),
      CalcField(
        key: 'phase',
        label: 'الجهد',
        options: <(String, double)>[
          ('220 فولت (فاز واحد)', 220),
          ('380 فولت (ثلاثة فاز)', 380),
        ],
        def: 220,
      ),
      CalcField(key: 'pf', label: 'معامل القدرة', def: 0.9, positive: true),
      CalcField(key: 'hours', label: 'ساعات التشغيل يومياً', def: 8),
      CalcField(key: 'price', label: 'سعر الكيلوواط ساعة (جنيه)', def: 2),
    ],
    compute: (v) {
      final total = v['lamp']! * 60 +
          v['ac']! * 1500 +
          v['fridge']! * 200 +
          v['heater']! * 2000 +
          v['washer']! * 500 +
          v['fan']! * 75;
      final voltage = v['phase']!;
      final pf = v['pf']!;
      if (!isPositiveInput(pf)) return invalidInput('معامل القدرة');
      final current = voltage == 220
          ? loadCurrentSingle(total, voltage, pf)
          : loadCurrentThree(total, voltage, pf);
      final kwhMonth = total * v['hours']! * 30 / 1000;
      final cost = kwhMonth * v['price']!;
      return CalcResult(
        lines: <String>[
          'إجمالي الحمل = ${_fmt(total, 0)} واط',
          'التيار الكلي = ${_fmt(current)} أمبير',
          'الاستهلاك الشهري = ${_fmt(kwhMonth)} كيلوواط ساعة',
          'التكلفة التقديرية = ${_fmt(cost)} جنيه / شهر (استرشادي)',
        ],
        steps: <String>[
          'إجمالي الواط = مجموع (قدرة الجهاز × عدده) = ${_fmt(total, 0)} واط',
          voltage == 220
              ? 'I = P / (V × PF) = ${_fmt(total, 0)} / (220 × $pf) = ${_fmt(current)} أمبير'
              : 'I = P / (√3 × V × PF) = ${_fmt(total, 0)} / (1.73 × 380 × $pf) = ${_fmt(current)} أمبير',
          'كيلوواط ساعة شهرياً = ${_fmt(total, 0)} × ${v['hours']} × 30 / 1000 = ${_fmt(kwhMonth)}',
          'السعر المستخدم ${_fmt(v['price']!)} جنيه للكيلوواط ساعة — السعر استرشادي وبتاريخ اليوم.',
        ],
        warning: _safetyNote,
      );
    },
  ),
  // 3 — اختيار مقطع السلك
  CalculatorDef(
    id: 'wire',
    title: 'حاسبة مقطع السلك',
    category: 'أسلاك',
    desc: 'المقطع المقترح بعد معاملات التصحيح وهبوط الجهد',
    fields: const <CalcField>[
      CalcField(key: 'i', label: 'تيار الحمل', unit: 'أمبير', def: 16),
      CalcField(key: 'len', label: 'طول المسار', unit: 'متر', def: 30),
      CalcField(key: 'vd', label: 'هبوط الجهد المسموح', unit: '%', def: 3),
      CalcField(
        key: 'method',
        label: 'طريقة التركيب',
        options: <(String, double)>[
          ('في مواسير في الحائط', 1.0),
          ('في الهواء', 1.15),
          ('مدفون في الأرض', 0.9),
        ],
        def: 1.0,
      ),
      CalcField(
        key: 'temp',
        label: 'درجة الحرارة المحيطة',
        options: <(String, double)>[
          ('30°م', 1.0),
          ('40°م', 0.87),
          ('50°م', 0.71),
        ],
        def: 1.0,
      ),
      CalcField(
        key: 'group',
        label: 'عدد الدوائر المجمعة',
        options: <(String, double)>[
          ('دائرة واحدة', 1.0),
          ('دائرتان', 0.8),
          ('3 دوائر أو أكثر', 0.7),
        ],
        def: 1.0,
      ),
    ],
    compute: (v) {
      final i = v['i']!;
      final len = v['len']!;
      // تعديل 19/12/2026 (عيب 6): الحقل نسبة % — كان بيقبل 220 ويطلّع
      // مقطع أصغر من غير تحذير. دلوقتي بيترفض برّه النطاق.
      if (!(v['vd']! > 0 && v['vd']! <= 10)) {
        return invalidRange('هبوط الجهد المسموح',
            'نسبة مئوية بين 0.5% و10% (الشائع 3%) — متكتبش 220 هنا');
      }
      final factor = v['method']! * v['temp']! * v['group']!;
      // تعديل 18/12/2026 (تصحيح خطأ): المقطع لازم يحقق الشرطين مع بعض —
      // الأمبيرية بعد التصحيح AND هبوط الجهد المسموح. قبل كده كان
      // بيختار بالأمبيرية بس ويسيب هبوط الجهد تحذير، فمثال 16 أمبير /
      // 30 متر كان بيطلع 2.5 مم² مع إن هبوطه 3.05% (فوق الحد).
      int? chosen;
      for (var k = 0; k < wireSections.length; k++) {
        if (wireAmpacity[k] * factor < i) continue;
        final vdTest = voltageDropSingle(len, i, wireSections[k]);
        if (vdTest / 220 * 100 <= v['vd']!) {
          chosen = k;
          break;
        }
      }
      // التيار أكبر من أكبر مقطع في الجدول أصلاً.
      if (wireAmpacity.last * factor < i) {
        return CalcResult(
          lines: <String>[
            'المقطع مش كافي — التيار ${_fmt(i)} أمبير أكبر من تحمل أكبر مقطع في الجدول (${_fmt(wireSections.last)} مم² = ${_fmt(wireAmpacity.last * factor)} أمبير بعد التصحيح)',
            'الحل: كابل أكبر من الجدول، أو تقسيم الحمل على دوائر بحيث كل دائرة متحملش أكتر من ${_fmt(wireSections.last)} مم² بعد التصحيح',
          ],
          steps: <String>[
            'معامل التصحيح الكلي = ${_fmt(factor)}',
            'أكبر مقطع في الجدول ${_fmt(wireSections.last)} مم² يتحمل ${_fmt(wireAmpacity.last * factor)} أمبير بعد التصحيح',
            'تيار الحمل ${_fmt(i)} أمبير — أكبر من المتاح',
          ],
          warning:
              'ممنوع تشغيل تيار أكبر من تحمل السلك. $_safetyNote',
        );
      }
      if (chosen == null) {
        // الأمبيرية متاحة لكن هبوط الجهد مش بيتحقق بأي مقطع في الجدول.
        return CalcResult(
          lines: <String>[
            'المقطع مش كافي لهبوط الجهد — الطول ${_fmt(len)} متر طويل بالنسبة للتيار ${_fmt(i)} أمبير',
            'الحل: قلّل الطول، أو استخدم كابل أكبر، أو ارفع الجهد',
          ],
          steps: <String>[
            'معامل التصحيح الكلي = ${_fmt(factor)}',
            'حتى أكبر مقطع (${_fmt(wireSections.last)} مم²) هبوطه أكبر من ${_fmt(v['vd']!)}%',
          ],
          warning:
              'هبوط الجهد الزائد بيسخّن السلك ويضعّف تشغيل الأجهزة. $_safetyNote',
        );
      }
      final section = wireSections[chosen];
      final iz = wireAmpacity[chosen] * factor;
      final vdVolt = voltageDropSingle(len, i, section);
      final vdPct = vdVolt / 220 * 100;
      final over = vdPct > v['vd']!;
      return CalcResult(
        lines: <String>[
          'المقطع المقترح = ${_fmt(section)} مم²',
          'التيار المسموح بعد التصحيح = ${_fmt(iz)} أمبير',
          'هبوط الجهد الفعلي = ${_fmt(vdVolt)} فولت (${_fmt(vdPct)}%)',
          if (over) 'تحذير: هبوط الجهد تجاوز الحد المسموح — زوّد المقطع أو قلل الطول',
        ],
        steps: <String>[
          'معامل التصحيح الكلي = ${_fmt(v['method']!)} × ${_fmt(v['temp']!)} × ${_fmt(v['group']!)} = ${_fmt(factor)}',
          'التيار المسموح للمقطع ${_fmt(section)} مم² = ${wireAmpacity[chosen]} × ${_fmt(factor)} = ${_fmt(iz)} أمبير',
          'VD = (2 × $len × ${_fmt(i)} × 0.0175) / ${_fmt(section)} = ${_fmt(vdVolt)} فولت',
          'نسبة الهبوط = ${_fmt(vdVolt)} / 220 × 100 = ${_fmt(vdPct)}% — لازم أقل من ${_fmt(v['vd']!)}%',
        ],
        warning:
            'جداول الأمبيرية استرشادية من الكود. $_safetyNote',
      );
    },
  ),
  // 4 — هبوط الجهد
  CalculatorDef(
    id: 'vdrop',
    title: 'حاسبة هبوط الجهد',
    category: 'أسلاك',
    desc: 'بيحسب الفولت اللي بتضيعه في الكابل على طول المسار',
    fields: const <CalcField>[
      CalcField(key: 'i', label: 'التيار', unit: 'أمبير', def: 16),
      CalcField(key: 'len', label: 'طول المسار', unit: 'متر', def: 30),
      CalcField(
        key: 'section',
        label: 'مقطع السلك',
        options: <(String, double)>[
          ('1.5 مم²', 1.5),
          ('2.5 مم²', 2.5),
          ('4 مم²', 4),
          ('6 مم²', 6),
          ('10 مم²', 10),
          ('16 مم²', 16),
        ],
        def: 2.5,
      ),
      CalcField(
        key: 'phase',
        label: 'النظام',
        options: <(String, double)>[
          ('فاز واحد 220 فولت', 220),
          ('ثلاثة فاز 380 فولت', 380),
        ],
        def: 220,
      ),
    ],
    compute: (v) {
      final i = v['i']!;
      final len = v['len']!;
      final section = v['section']!;
      final voltage = v['phase']!;
      if (!isPositiveInput(i)) return invalidInput('التيار');
      if (!isPositiveInput(section)) return invalidInput('مقطع السلك');
      final vd = voltage == 220
          ? voltageDropSingle(len, i, section)
          : voltageDropThree(len, i, section);
      final pct = vd / voltage * 100;
      // أقصى طول مسموح عند هبوط 3%.
      final maxLen = voltage == 220
          ? (0.03 * voltage * section) / (2 * i * rhoCopper)
          : (0.03 * voltage * section) / (math.sqrt(3) * i * rhoCopper);
      return CalcResult(
        lines: <String>[
          'هبوط الجهد = ${_fmt(vd)} فولت (${_fmt(pct)}%)',
          'أقصى طول مسموح عند 3% = ${_fmt(maxLen)} متر',
        ],
        steps: <String>[
          voltage == 220
              ? 'VD = (2 × $len × ${_fmt(i)} × 0.0175) / ${_fmt(section)} = ${_fmt(vd)} فولت'
              : 'VD = (√3 × $len × ${_fmt(i)} × 0.0175) / ${_fmt(section)} = ${_fmt(vd)} فولت',
          'النسبة = ${_fmt(vd)} / ${_fmt(voltage)} × 100 = ${_fmt(pct)}%',
        ],
        warning: _safetyNote,
      );
    },
  ),
  // 5 — اختيار القاطع
  CalculatorDef(
    id: 'breaker',
    title: 'حاسبة اختيار القاطع',
    category: 'تحميل وحماية',
    desc: 'بيختار أمبيرية القاطع المناسبة للحمل والسلك',
    fields: const <CalcField>[
      CalcField(key: 'ib', label: 'تيار الحمل Ib', unit: 'أمبير', def: 14),
      CalcField(
        key: 'section',
        label: 'مقطع السلك',
        options: <(String, double)>[
          ('1.5 مم²', 1.5),
          ('2.5 مم²', 2.5),
          ('4 مم²', 4),
          ('6 مم²', 6),
          ('10 مم²', 10),
          ('16 مم²', 16),
        ],
        def: 2.5,
      ),
      CalcField(
        key: 'type',
        label: 'نوع الحمل',
        options: <(String, double)>[
          ('إنارة', 0),
          ('برايز / استخدام عام', 1),
          ('موتور', 2),
          ('سخان', 3),
        ],
        def: 1,
      ),
      CalcField(key: 'start', label: 'تيار البدء', unit: 'أمبير', def: 20),
    ],
    compute: (v) {
      final ib = v['ib']!;
      final section = v['section']!;
      final idx = wireSections.indexOf(section);
      final iz = wireAmpacity[idx];
      // أصغر قاطع قياسي أكبر من أو يساوي Ib وأصغر من أو يساوي Iz.
      // تعديل 18/12/2026 (تصحيح خطأ): لو مفيش قاطع قياسي بين الحمل
      // والسلك، ممنوع نعرض رقم — السلك نفسه مش كافي.
      double? chosen;
      for (final r in breakerRatings) {
        if (r >= ib && r <= iz) {
          chosen = r;
          break;
        }
      }
      final curve = breakerCurveFor(v['type']!.toInt());
      if (chosen == null) {
        // مفيش قاطع قياسي يقعد بين الحمل والسلك: المشكلة في السلك نفسه.
        return CalcResult(
          lines: <String>[
            'السلك مش كافي — مفيش قاطع قياسي يناسب الحمل ده على المقطع ${_fmt(section)} مم²',
            'تحمل السلك Iz = ${_fmt(iz, 0)} أمبير وتيار الحمل Ib = ${_fmt(ib)} أمبير',
            'الحل: زوّد مقطع السلك لحد ما يتحمل ${_fmt(ib)} أمبير، '
                'أو قسّم على ${_fmt((ib / iz).ceilToDouble(), 0)} دوائر — '
                'كل دائرة متحملش أكتر من ${_fmt(iz, 0)} أمبير (تحمل المقطع الحالي)',
          ],
          steps: <String>[
            'تيار الحمل Ib = ${_fmt(ib)} أمبير',
            'تحمل السلك ${_fmt(section)} مم² هو Iz = ${_fmt(iz, 0)} أمبير',
            'شرط الاختيار: Ib ≤ In ≤ Iz — ومفيش قاطع قياسي يحقق الشرط ده',
          ],
          warning:
              'ممنوع تركيب قاطع أكبر من تحمل السلك: السلك هيسخن قبل ما القاطع يفصل. $_safetyNote',
        );
      }
      final in0 = chosen;
      final ok = ib <= in0 && in0 <= iz;
      return CalcResult(
        lines: <String>[
          'القاطع المقترح = ${_fmt(in0, 0)} أمبير',
          'المنحنى = $curve',
          ok
              ? 'التحقق سليم: Ib (${_fmt(ib)}) ≤ In (${_fmt(in0, 0)}) ≤ Iz (${_fmt(iz, 0)})'
              : 'تحذير: القاطع أكبر من تحمل السلك — زوّد مقطع السلك أو قلل الحمل',
        ],
        steps: <String>[
          'تيار الحمل Ib = ${_fmt(ib)} أمبير',
          'تحمل السلك ${_fmt(section)} مم² هو Iz = ${_fmt(iz, 0)} أمبير',
          'القاطع القياسي المناسب = ${_fmt(in0, 0)} أمبير',
          'تيار البدء ${_fmt(v['start']!)} أمبير يؤخذ في الاعتبار عند اختيار المنحنى',
        ],
        warning: _safetyNote,
      );
    },
  ),
  // 6 — اختيار RCD
  CalculatorDef(
    id: 'rcd',
    title: 'حاسبة القاطع التفاضلي RCD',
    category: 'تحميل وحماية',
    desc: 'الحساسية والنوع حسب المكان والحمل — مع تنبيه السلامة',
    fields: const <CalcField>[
      CalcField(
        key: 'place',
        label: 'المكان',
        options: <(String, double)>[
          ('حمام أو مطبخ أو برايز', 0),
          ('مسار رئيسي / حماية من الحريق', 1),
          ('غرف عادية', 2),
        ],
        def: 0,
      ),
      CalcField(
        key: 'earth',
        label: 'يوجد أرضي؟',
        options: <(String, double)>[
          ('نعم، يوجد أرضي', 1),
          ('لا، لا يوجد أرضي', 0),
        ],
        def: 1,
      ),
      CalcField(
        key: 'load',
        label: 'نوع الحمل',
        options: <(String, double)>[
          ('أحمال عادية', 0),
          ('إنفرتر أو شاحن', 1),
        ],
        def: 0,
      ),
    ],
    compute: (v) {
      final place = v['place']!.toInt();
      final hasEarth = v['earth']! == 1;
      final sensitivity = place == 1 ? '100 أو 300 مللي أمبير' : '30 مللي أمبير';
      final type = v['load']! == 1 ? 'A (والأدق: A، ولو فيه إنفرتر راجع B)' : 'AC';
      return CalcResult(
        lines: <String>[
          'الحساسية = $sensitivity',
          'النوع = $type',
          place == 0
              ? '30 مللي أمبير إلزامي للحمام والمطبخ والبرايز'
              : '100 أو 300 مللي أمبير لحماية المسارات الرئيسية من الحريق',
          if (!hasEarth)
            'تنبيه مهم: لا يوجد أرضي — أضف الأرضي أولاً، فالـ RCD لا يغني عنه',
        ],
        steps: <String>[
          'الحساسية 30 مللي أمبير لحماية الأفراد، و100 أو 300 للحريق',
          // تعديل 18/12/2026 (تصحيح معلومة): توضيح النوع بدقة.
          'النوع A هو الأدق للأحمال الحديثة (أجهزة فيها إلكترونيات وموتورات بتيار مستمر نابض)',
          'الإنفرترات والـ UPS ممكن تحتاج النوع B حسب كتالوج الجهاز — راجع الكتالوج قبل الشراء',
        ],
        warning:
            'القاطع التفاضلي RCD بيقلل الخطر بس، ومش بديل عن الأرضي أبداً. جهاز من غير أرضي مش آمن حتى مع وجود RCD. $_safetyNote',
      );
    },
  ),
  // 7 — امتلاء المواسير
  CalculatorDef(
    id: 'conduit',
    title: 'حاسبة امتلاء المواسير',
    category: 'أسلاك',
    desc: 'أصغر ماسورة مناسبة بنسبة امتلاء قصوى 40%',
    fields: const <CalcField>[
      CalcField(key: 'count', label: 'عدد الأسلاك', def: 3),
      CalcField(
        key: 'section',
        label: 'مقطع السلك',
        options: <(String, double)>[
          ('1.5 مم²', 1.5),
          ('2.5 مم²', 2.5),
          ('4 مم²', 4),
          ('6 مم²', 6),
          ('10 مم²', 10),
        ],
        def: 2.5,
      ),
    ],
    compute: (v) {
      final count = v['count']!;
      final section = v['section']!;
      final idx = wireSections.indexOf(section);
      final d = wireOuterDiameter[idx];
      final wireArea = math.pi * (d / 2) * (d / 2);
      final totalArea = wireArea * count;
      // المساحة الداخلية المطلوبة = مساحة الأسلاك / 0.40
      final needed = totalArea / 0.40;
      var chosen = conduitSizes.last;
      for (var k = 0; k < conduitSizes.length; k++) {
        final inner = math.pi * (conduitInnerDiameter[k] / 2) * (conduitInnerDiameter[k] / 2);
        if (inner >= needed) {
          chosen = conduitSizes[k];
          break;
        }
      }
      final chosenInner = math.pi *
          (conduitInnerDiameter[conduitSizes.indexOf(chosen)] / 2) *
          (conduitInnerDiameter[conduitSizes.indexOf(chosen)] / 2);
      final fillPct = totalArea / chosenInner * 100;
      // تعديل 18/12/2026 (تصحيح خطأ): لو حتى أكبر ماسورة فوق 40%،
      // ممنوع نعرض 32 كماسورة «مناسبة».
      if (needed > chosenInner) {
        return CalcResult(
          lines: <String>[
            'محتاج ماسورة أكبر من ${_fmt(conduitSizes.last, 0)} مم — نسبة الامتلاء هتعدي 40%',
            'الحل: ${_fmt((needed / chosenInner).ceilToDouble(), 0)} مواسير من مقاس '
                '${_fmt(conduitSizes.last, 0)} مم — كل واحدة فيها ${_fmt(totalArea / (needed / chosenInner).ceilToDouble())} مم² '
                'بامتلاء ${_fmt(totalArea / (needed / chosenInner).ceilToDouble() / chosenInner * 100)}% (تحت الحد 40%)',
          ],
          steps: <String>[
            'مساحة ${count.toInt()} أسلاك = ${_fmt(totalArea)} مم²',
            'المساحة الداخلية المطلوبة (40%) = ${_fmt(needed)} مم²',
            'أكبر ماسورة في الجدول (${_fmt(conduitSizes.last, 0)} مم) مساحتها ${_fmt(chosenInner)} مم² — أقل من المطلوب',
          ],
          warning: 'امتلاء الماسورة فوق 40% بيمنع سحب الأسلاك ويسخّنها. $_safetyNote',
        );
      }
      return CalcResult(
        lines: <String>[
          'أصغر ماسورة مناسبة = ${_fmt(chosen, 0)} مم',
          'نسبة الامتلاء = ${_fmt(fillPct)}% (الحد 40%)',
        ],
        steps: <String>[
          'مساحة سلك واحد = π × (${_fmt(d)} / 2)² = ${_fmt(wireArea)} مم²',
          'مساحة ${count.toInt()} أسلاك = ${_fmt(totalArea)} مم²',
          'المساحة الداخلية المطلوبة = ${_fmt(totalArea)} / 0.40 = ${_fmt(needed)} مم²',
        ],
        warning: _safetyNote,
      );
    },
  ),
  // 8 — حساب الإنارة (طريقة اللومن)
  CalculatorDef(
    id: 'lighting',
    title: 'حاسبة الإنارة (طريقة اللومن)',
    category: 'إنارة',
    desc: 'اللومن المطلوب وعدد الوحدات حسب نوع المكان',
    fields: const <CalcField>[
      CalcField(key: 'area', label: 'مساحة المكان', unit: 'م²', def: 12),
      CalcField(
        key: 'lux',
        label: 'نوع المكان',
        options: <(String, double)>[
          ('غرفة معيشة 100 لوكس', 100),
          ('مطبخ 300 لوكس', 300),
          ('مكتب 500 لوكس', 500),
          ('ورشة 750 لوكس', 750),
        ],
        def: 300,
      ),
      CalcField(
          key: 'efficacy',
          label: 'كفاءة اللمبة',
          unit: 'لومن/واط',
          def: 100,
          positive: true),
      CalcField(key: 'util', label: 'معامل الاستفادة', def: 0.6, positive: true),
      CalcField(key: 'maint', label: 'معامل الصيانة', def: 0.8, positive: true),
    ],
    compute: (v) {
      if (!isPositiveInput(v['util']!) || !isPositiveInput(v['maint']!)) {
        return invalidInput('معامل الاستفادة ومعامل الصيانة');
      }
      if (!isPositiveInput(v['efficacy']!)) {
        return invalidInput('كفاءة اللمبة');
      }
      final lumens = lumenRequired(
          v['area']!, v['lux']!, v['util']!, v['maint']!);
      final units = (lumens / 800).ceil();
      final watts = lumens / v['efficacy']!;
      return CalcResult(
        lines: <String>[
          'اللومن المطلوب = ${_fmt(lumens, 0)} لومن',
          'عدد اللمبات (800 لومن) = $units لمبة',
          'القدرة الكلية التقريبية = ${_fmt(watts)} واط',
        ],
        steps: <String>[
          'اللومن = (المساحة × اللوكس) / (الاستفادة × الصيانة)',
          '= (${_fmt(v['area']!)} × ${_fmt(v['lux']!, 0)}) / (${v['util']} × ${v['maint']}) = ${_fmt(lumens, 0)} لومن',
          'عدد اللمبات = ${_fmt(lumens, 0)} / 800 = $units',
        ],
        warning: _safetyNote,
      );
    },
  ),
  // 9 — حاسبة UPS والبطاريات
  CalculatorDef(
    id: 'ups',
    title: 'حاسبة UPS والبطاريات',
    category: 'أنظمة احتياطية',
    desc: 'سعة البطاريات وعددها وتيار الشحن المقترح',
    fields: const <CalcField>[
      CalcField(key: 'load', label: 'الأحمال', unit: 'واط', def: 500),
      CalcField(key: 'hours', label: 'زمن التشغيل المطلوب', unit: 'ساعة', def: 2),
      CalcField(
        key: 'volt',
        label: 'جهد النظام',
        options: <(String, double)>[
          ('12 فولت', 12),
          ('24 فولت', 24),
          ('48 فولت', 48),
        ],
        def: 24,
      ),
      CalcField(key: 'eff', label: 'كفاءة الإنفرتر', def: 0.85, positive: true),
      CalcField(key: 'dod', label: 'عمق التفريغ', def: 0.5, positive: true),
    ],
    compute: (v) {
      // تعديل 19/12/2026 (عيب 7): كفاءة 1.1 كانت بتتقبل وتطلّع سعة أقل
      // من الحقيقة (110% كفاءة = مستحيل).
      if (!(v['eff']! > 0 && v['eff']! <= 1)) {
        return invalidRange('كفاءة الإنفرتر',
            'رقم بين 0 و1 — 0.85 يعني 85%، ومينفعش تعدّي 100%');
      }
      if (!(v['dod']! > 0 && v['dod']! <= 1)) {
        return invalidRange('عمق التفريغ',
            'رقم بين 0 و1 — 0.5 يعني 50% من سعة البطارية');
      }
      final energy = v['load']! * v['hours']!;
      final ah = energy / (v['volt']! * v['eff']! * v['dod']!);
      final series = (v['volt']! / 12).round();
      final charge = ah / 10;
      return CalcResult(
        lines: <String>[
          'سعة البطاريات = ${_fmt(ah)} أمبير ساعة',
          'عدد البطاريات (12 فولت) = $series على التوالي',
          'لو السعة أكبر من بطارية واحدة: زوّد سلاسل على التوازي بنفس الجهد',
          'تيار الشحن المقترح = ${_fmt(charge)} أمبير',
        ],
        steps: <String>[
          'الطاقة = ${_fmt(v['load']!, 0)} × ${v['hours']} = ${_fmt(energy, 0)} واط ساعة',
          'Ah = الطاقة / (الجهد × الكفاءة × عمق التفريغ) = ${_fmt(ah)}',
          'تيار الشحن ≈ السعة / 10 = ${_fmt(charge)} أمبير',
        ],
        warning:
            'بطاريات ومولدات وطاقة شمسية: التركيب يتعمل مع فني متخصص، وأول مرة تحت إشرافه. $_safetyNote',
      );
    },
  ),
  // 10 — حاسبة الطاقة الشمسية
  CalculatorDef(
    id: 'solar',
    title: 'حاسبة الطاقة الشمسية',
    category: 'أنظمة احتياطية',
    desc: 'قدرة الألواح وعددها وسعة البطاريات ومقاس الإنفرتر',
    fields: const <CalcField>[
      CalcField(key: 'kwh', label: 'الاستهلاك اليومي', unit: 'كيلوواط ساعة', def: 5),
      CalcField(
          key: 'sun',
          label: 'ساعات الشمس الفعلية',
          unit: 'ساعة',
          def: 5,
          positive: true),
      CalcField(key: 'eff', label: 'كفاءة النظام', def: 0.75, positive: true),
      CalcField(
          key: 'panel',
          label: 'قدرة اللوح الواحد',
          unit: 'واط',
          def: 450,
          positive: true),
      // تعديل 18/12/2026 (تصحيح خطأ): الإنفرتر بيتحدد بأقصى حمل متزامن
      // (مش بقدرة الألواح)، والبطارية بجهد النظام اللي المستخدم يختاره.
      CalcField(key: 'maxload', label: 'أقصى حمل متزامن', unit: 'واط', def: 2000),
      CalcField(
        key: 'volt',
        label: 'جهد البطاريات',
        options: <(String, double)>[
          ('12 فولت', 12),
          ('24 فولت', 24),
          ('48 فولت', 48),
        ],
        def: 24,
      ),
    ],
    compute: (v) {
      if (!isPositiveInput(v['sun']!) || !isPositiveInput(v['eff']!)) {
        return invalidInput('ساعات الشمس وكفاءة النظام');
      }
      if (!isPositiveInput(v['panel']!)) {
        return invalidInput('قدرة اللوح الواحد');
      }
      final kwp = v['kwh']! / (v['sun']! * v['eff']!);
      final panels = (kwp * 1000 / v['panel']!).ceil();
      // البطارية على جهد النظام المختار وكفاءة الإنفرتر وعمق تفريغ 50%.
      final batteryAh = (v['kwh']! * 1000) / (v['volt']! * 0.8 * 0.5);
      // الإنفرتر على أقصى حمل متزامن بمعامل قدرة 0.8.
      final inverterKw = v['maxload']! / (1000 * 0.8);
      return CalcResult(
        lines: <String>[
          'القدرة المطلوبة من الألواح = ${_fmt(kwp)} كيلوواط ذروة',
          'عدد الألواح (${_fmt(v['panel']!, 0)} واط) = $panels لوح',
          'سعة البطاريات (${_fmt(v['volt']!, 0)} فولت، تفريغ 50%، كفاءة إنفرتر 80%) ≈ ${_fmt(batteryAh, 0)} أمبير ساعة',
          'مقاس الإنفرتر المقترح ≈ ${_fmt(inverterKw)} كيلوواط (على أقصى حمل متزامن ${_fmt(v['maxload']!, 0)} واط)',
        ],
        steps: <String>[
          'kWp = الاستهلاك اليومي / (ساعات الشمس × الكفاءة) = ${_fmt(kwp)}',
          'عدد الألواح = ${_fmt(kwp * 1000, 0)} / ${_fmt(v['panel']!, 0)} = $panels',
          'Ah = الطاقة اليومية / (جهد البطاريات × كفاءة الإنفرتر × عمق التفريغ) = ${_fmt(batteryAh, 0)}',
          'الإنفرتر = أقصى حمل متزامن / (1000 × 0.8) = ${_fmt(inverterKw)} كيلوواط — مش على قدرة الألواح',
        ],
        warning:
            'بطاريات ومولدات وطاقة شمسية: التركيب يتعمل مع فني متخصص، وأول مرة تحت إشرافه. $_safetyNote',
      );
    },
  ),
  // 11 — حاسبة المولد
  CalculatorDef(
    id: 'generator',
    title: 'حاسبة المولد',
    category: 'أنظمة احتياطية',
    desc: 'قدرة المولد المطلوبة مع هامش 25% وتيار بدء الموتور',
    fields: const <CalcField>[
      CalcField(key: 'kw', label: 'إجمالي الأحمال', unit: 'كيلوواط', def: 10),
      CalcField(key: 'motor', label: 'قدرة أكبر موتور', unit: 'كيلوواط', def: 3),
      CalcField(key: 'start', label: 'معامل تيار البدء', def: 3),
      CalcField(key: 'pf', label: 'معامل القدرة', def: 0.85, positive: true),
    ],
    compute: (v) {
      // تعديل 19/12/2026 (عيب 8): موتور أكبر من إجمالي الأحمال كان
      // بيتقبل ويطلّع رقم أكبر من الحقيقة.
      if (!(v['pf']! > 0 && v['pf']! <= 1)) {
        return invalidRange('معامل القدرة', 'رقم بين 0 و1 (0.85 يعني 85%)');
      }
      if (v['motor']! > v['kw']!) {
        return CalcResult(
          lines: <String>['مش هينفع نحسب — قدرة الموتور أكبر من إجمالي الأحمال'],
          steps: <String>[
            'قدرة أكبر موتور = ${_fmt(v['motor']!)} كيلوواط، وإجمالي الأحمال = ${_fmt(v['kw']!)} كيلوواط',
            'إجمالي الأحمال المفروض يشمل الموتور نفسه — صحّح الرقمين الأول',
          ],
          warning: _safetyNote,
        );
      }
      final base = v['kw']! / v['pf']!;
      final motorExtra =
          v['motor']! * (v['start']! - 1) / v['pf']!;
      final kva = (base + motorExtra) * 1.25;
      return CalcResult(
        lines: <String>[
          'القدرة المطلوبة = ${_fmt(kva)} kVA',
          'شامل هامش 25% وتيار بدء الموتور',
        ],
        steps: <String>[
          'kVA الأساسي = ${_fmt(v['kw']!)} / ${v['pf']} = ${_fmt(base)}',
          'إضافة بدء الموتور = ${_fmt(v['motor']!)} × (${v['start']} − 1) / ${v['pf']} = ${_fmt(motorExtra)}',
          'الإجمالي × 1.25 = ${_fmt(kva)} kVA',
        ],
        warning:
            'بطاريات ومولدات وطاقة شمسية: التركيب يتعمل مع فني متخصص، وأول مرة تحت إشرافه. $_safetyNote',
      );
    },
  ),
  // 12 — حاسبة التأريض
  CalculatorDef(
    id: 'earthing',
    title: 'حاسبة التأريض',
    category: 'تأريض',
    desc: 'مقاومة قضيب التأريض والقضبان المتوازية',
    fields: const <CalcField>[
      CalcField(
          key: 'rho',
          label: 'مقاومية التربة',
          unit: 'أوم·م',
          def: 100,
          positive: true),
      CalcField(
          key: 'len', label: 'طول القضيب', unit: 'متر', def: 3, positive: true),
      CalcField(
          key: 'dia', label: 'قطر القضيب', unit: 'مم', def: 16, positive: true),
      CalcField(
        key: 'count',
        label: 'عدد القضبان',
        options: <(String, double)>[
          ('قضيب واحد', 1),
          ('قضيبان', 2),
          ('3 قضبان', 3),
          ('4 قضبان', 4),
        ],
        def: 1,
      ),
    ],
    compute: (v) {
      if (!isPositiveInput(v['len']!)) return invalidInput('طول القضيب');
      if (!isPositiveInput(v['dia']!)) return invalidInput('قطر القضيب');
      if (!isPositiveInput(v['rho']!)) return invalidInput('مقاومية التربة');
      final single = earthingResistance(v['rho']!, v['len']!, v['dia']! / 1000);
      final factor = switch (v['count']!.toInt()) {
        2 => 0.55,
        3 => 0.4,
        4 => 0.33,
        _ => 1.0,
      };
      final total = single * factor;
      return CalcResult(
        lines: <String>[
          'مقاومة قضيب واحد = ${_fmt(single)} أوم',
          'المقاومة الكلية = ${_fmt(total)} أوم',
          total <= 10
              ? 'الهدف 10 أوم متحقق (توصية وممارسة شائعة، وليست اشتراط كود)'
              : 'فوق 10 أوم — زوّد عدد القضبان أو طولها، والقياس الفعلي هو الحكم',
        ],
        steps: <String>[
          'R = (ρ / (2πL)) × (ln(8L/d) − 1)',
          '= (${v['rho']} / (2 × 3.14 × ${v['len']})) × (ln(8 × ${v['len']} / ${_fmt(v['dia']! / 1000, 3)}) − 1) = ${_fmt(single)} أوم',
          'معامل القضبان المتوازية = $factor، الكلية = ${_fmt(total)} أوم',
        ],
        warning:
            'القياس الفعلي بجهاز Earth Tester هو الحكم النهائي. $_safetyNote',
      );
    },
  ),
  // 13 — تحسين معامل القدرة
  CalculatorDef(
    id: 'pf',
    title: 'حاسبة تحسين معامل القدرة',
    category: 'تحميل وحماية',
    desc: 'بيحسب الكيلوفار المطلوب لتحسين معامل القدرة',
    fields: const <CalcField>[
      CalcField(key: 'kw', label: 'القدرة الفعالة', unit: 'كيلوواط', def: 10),
      CalcField(
          key: 'cos1', label: 'معامل القدرة الحالي', def: 0.8, positive: true),
      CalcField(
          key: 'cos2',
          label: 'معامل القدرة المستهدف',
          def: 0.95,
          positive: true),
    ],
    compute: (v) {
      final c1 = v['cos1']!;
      final c2 = v['cos2']!;
      if (!isPositiveInput(c1) || c1 > 1) {
        return invalidInput('معامل القدرة الحالي (بين 0 و1)');
      }
      if (!isPositiveInput(c2) || c2 > 1) {
        return invalidInput('معامل القدرة المستهدف (بين 0 و1)');
      }
      // تعديل 19/12/2026 (عيب 9): هدف أقل من الحالي كان بيطلّع kVAr سالب.
      if (c2 <= c1) {
        return CalcResult(
          lines: <String>[
            'مش هينفع نحسب — الهدف (${_fmt(c2, 2)}) مش أعلى من الحالي (${_fmt(c1, 2)})',
            'المكثفات بترفع معامل القدرة لفوق، مش بتنزّله',
          ],
          steps: <String>[
            'kVAr = P × (tan φ1 − tan φ2)',
            'لو φ2 أكبر من φ1 الفرق يطلع سالب — يعني الهدف مش تحسين',
            'اختار هدف أعلى من ${_fmt(c1, 2)} — مثل 0.98 لو الحالي 0.95',
          ],
          warning: _safetyNote,
        );
      }
      final kvar = powerFactorKvar(v['kw']!, c1, c2);
      return CalcResult(
        lines: <String>[
          'المكثفات المطلوبة = ${_fmt(kvar)} kVAr',
        ],
        steps: <String>[
          'kVAr = P × (tan φ1 − tan φ2)',
          '= ${_fmt(v['kw']!)} × (tan φ1 − tan φ2) = ${_fmt(kvar)} kVAr',
        ],
        warning: _safetyNote,
      );
    },
  ),
  // 14 — مقايسة سريعة (BOQ)
  CalculatorDef(
    id: 'boq',
    title: 'حاسبة المقايسة',
    category: 'تكاليف',
    desc: 'جدول كميات وتكلفة إجمالية قابلة للتصدير',
    fields: const <CalcField>[
      CalcField(key: 'light', label: 'عدد نقاط الإنارة', def: 20),
      CalcField(key: 'socket', label: 'عدد البرايز', def: 15),
      CalcField(key: 'switch', label: 'عدد المفاتيح', def: 10),
      CalcField(key: 'heavy', label: 'عدد الأجهزة الثقيلة', def: 3),
      CalcField(key: 'pipe', label: 'أطوال المواسير', unit: 'متر', def: 100),
      CalcField(key: 'wire', label: 'أطوال الأسلاك', unit: 'متر', def: 300),
      CalcField(key: 'pointPrice', label: 'سعر النقطة (جنيه)', def: 150),
      CalcField(key: 'meterPrice', label: 'سعر المتر (جنيه)', def: 25),
      CalcField(key: 'waste', label: 'نسبة الهالك والاحتياطي', unit: '%', def: 10),
    ],
    compute: (v) {
      final points = v['light']! + v['socket']! + v['switch']! + v['heavy']!;
      final pointsCost = points * v['pointPrice']!;
      final metersCost =
          (v['pipe']! + v['wire']!) * v['meterPrice']!;
      final subtotal = pointsCost + metersCost;
      final total = subtotal * (1 + v['waste']! / 100);
      return CalcResult(
        lines: <String>[
          'عدد النقاط = ${points.toInt()} نقطة × ${_fmt(v['pointPrice']!, 0)} = ${_fmt(pointsCost, 0)} جنيه',
          'الأطوال = ${_fmt(v['pipe']! + v['wire']!, 0)} متر × ${_fmt(v['meterPrice']!, 0)} = ${_fmt(metersCost, 0)} جنيه',
          'الإجمالي قبل الهالك = ${_fmt(subtotal, 0)} جنيه',
          'الإجمالي بعد هالك ${_fmt(v['waste']!, 0)}% = ${_fmt(total, 0)} جنيه (استرشادي)',
        ],
        steps: <String>[
          'النقاط: إنارة ${v['light']!.toInt()} + برايز ${v['socket']!.toInt()} + مفاتيح ${v['switch']!.toInt()} + ثقيلة ${v['heavy']!.toInt()} = ${points.toInt()}',
          'التكلفة = (النقاط × سعر النقطة) + (الأطوال × سعر المتر)',
          'الأسعار استرشادية وبتاريخ اليوم — راجع الأسعار الفعلية قبل التنفيذ',
        ],
        warning: _safetyNote,
      );
    },
  ),
  // 15 — محول وحدات
  CalculatorDef(
    id: 'units',
    title: 'حاسبة تحويل الوحدات',
    category: 'تكاليف',
    desc: 'تحويل الوحدات: مقطع الكابل، الواط، والحصان',
    fields: const <CalcField>[
      CalcField(
        key: 'section',
        label: 'مقطع السلك',
        options: <(String, double)>[
          ('1.5 مم²', 1.5),
          ('2.5 مم²', 2.5),
          ('4 مم²', 4),
          ('6 مم²', 6),
          ('10 مم²', 10),
          ('16 مم²', 16),
          ('25 مم²', 25),
          ('35 مم²', 35),
        ],
        def: 2.5,
      ),
      CalcField(key: 'watts', label: 'القدرة', unit: 'واط', def: 2200),
      CalcField(key: 'hp', label: 'القدرة', unit: 'حصان', def: 3),
    ],
    compute: (v) {
      final awgMap = <double, String>{
        1.5: '15',
        2.5: '13',
        4: '11',
        6: '9',
        10: '7',
        16: '5',
        25: '3',
        35: '2',
      };
      final kw = v['watts']! / 1000;
      final hpKw = v['hp']! * 0.746;
      return CalcResult(
        lines: <String>[
          '${_fmt(v['section']!)} مم² = AWG ${awgMap[v['section']!] ?? '?'}',
          '${_fmt(v['watts']!, 0)} واط = ${_fmt(kw)} كيلوواط',
          '${_fmt(v['hp']!)} حصان = ${_fmt(hpKw)} كيلوواط',
        ],
        steps: <String>[
          'كيلوواط = واط / 1000',
          'كيلوواط = حصان × 0.746',
        ],
        warning: _safetyNote,
      );
    },
  ),
];
