// ══ calculators_page.dart — الحاسبات ══
// بيعمل إيه: قائمة الحاسبات الـ15 وشاشة كل حاسبة (حقول إدخال، نتيجة، شرح مبسط)، مع ربط بالقوانين والفاتورة.
// أهم اللي جواه: CalculatorsPage وCalculatorScreen و_CalculatorScreenState.
// تعدّل إيه فين: شكل شاشة الحاسبة أو ترتيب الحقول: من هنا؛ المعادلات والحقول في core/calculators.dart (وهي المصدر).
// بيعتمد على: core/calculators.dart وlaws.dart وfounding.dart، وbilling_page وroom_calculator_page.

// calculators_page.dart — الحاسبات الـ15
// شبكة كروت مصنفة، وشاشة لكل حاسبة: حقول إدخال، تحقق، زر حساب،
// نتيجة كبيرة واضحة، وخطوات الحل بالأرقام، وتنبيه سلامة، ونسخ النتيجة.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/calculators.dart';
import '../../core/normalize.dart';
import '../../core/founding.dart';
import '../../core/laws.dart';
import '../laws/laws_page.dart';
import '../billing/billing_page.dart';
import '../billing/room_calculator_page.dart';
import '../../app/ui.dart';
import '../../core/counts.dart';

/// أيقونة لكل حاسبة — تعديل 18/12/2026 (إصلاح عيب): كل الـ15 كانوا
/// بنفس أيقونة الحاسبة فمفيش أي تمييز بينهم في الشبكة.
const Map<String, IconData> _calcIcons = <String, IconData>{
  'ohm': Icons.bolt,
  'load': Icons.power,
  'wire': Icons.cable,
  'vdrop': Icons.show_chart,
  'breaker': Icons.toggle_on,
  'rcd': Icons.shield,
  'conduit': Icons.plumbing,
  'lighting': Icons.lightbulb,
  'ups': Icons.battery_charging_full,
  'solar': Icons.wb_sunny,
  'generator': Icons.electrical_services,
  'earthing': Icons.vertical_align_bottom,
  'pf': Icons.insights,
  'boq': Icons.table_chart,
  'units': Icons.swap_horiz,
};

/// صفحة شبكة الحاسبات مع بحث وتصنيف.
class CalculatorsPage extends StatefulWidget {
  const CalculatorsPage({super.key, required this.state});
  final AppState state;

  @override
  State<CalculatorsPage> createState() => _CalculatorsPageState();
}

class _CalculatorsPageState extends State<CalculatorsPage> {
  String _query = '';
  String _category = 'الكل';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // تعديل 18/12/2026 (تنظيم القوائم): التصنيفات بقت 6 مجموعات بعنوان
  // وعدد، وحاسبات الشغل (غرف / مقايسة / مصنعية) بقت أول مجموعة فوق
  // بدل ما تكون متفرقة بين «الحاسب» و«الأدوات».
  static const List<String> _chips = <String>[
    'الكل',
    'تحميل وحماية',
    'أسلاك',
    'إنارة',
    'احتياطية',
    'تأريض',
  ];

  List<CalculatorDef> _defsIn(String category) => allCalculators
      .where((c) => c.category == category && c.id != 'boq')
      .toList();

  bool _match(CalculatorDef c) {
    if (_query.isEmpty) return true;
    return c.title.contains(_query) || c.desc.contains(_query);
  }

  void _push(Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  void _openCalc(CalculatorDef def) {
    _push(CalculatorScreen(def: def, state: widget.state));
  }

  void _openRoomCalculator() {
    _push(Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'حاسب الغرف'),
      body: RoomCalculatorPage(state: widget.state),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final boq = allCalculators.where((c) => c.id == 'boq').firstOrNull;

    final groups = <(String, String, List<CalculatorDef>)>[
      ('تحميل وحماية', 'تحميل وحماية', _defsIn('تحميل وحماية')),
      ('أسلاك', 'أسلاك', _defsIn('أسلاك')),
      ('إنارة', 'إنارة', _defsIn('إنارة')),
      ('أنظمة احتياطية', 'احتياطية', _defsIn('أنظمة احتياطية')),
      (
        'تأريض وتكاليف',
        'تأريض',
        <CalculatorDef>[..._defsIn('تأريض'), ..._defsIn('تكاليف')],
      ),
    ];

    final showWork = _category == 'الكل';
    // صفوف حاسبات الشغل بتتفلتر بالبحث برضه، والمجموعة بتختفي لو مفيش
    // نتيجة — بدل ما تفضل ظاهرة مع رسالة «مفيش نتائج» تحتها.
    final workRows = <(IconData, String, String, VoidCallback)>[
      (
        Icons.home_work,
        'حاسب الغرف',
        'غرف ونقاط وأسعار — يطلع فاتورة',
        _openRoomCalculator,
      ),
      if (boq != null)
        (
          Icons.table_chart,
          'مقايسة سريعة',
          'كميات وتكلفة تقديرية للمشروع',
          () => _openCalc(boq),
        ),
      (
        Icons.handyman,
        'حاسبة المصنعية',
        'تكلفة الشغل والاتفاق مع العميل',
        () => _push(BillingPage(state: widget.state)),
      ),
    ].where((r) => _query.isEmpty || r.$2.contains(_query) || r.$3.contains(_query)).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: <Widget>[
        SearchBox(
          controller: _searchCtrl,
          hint: 'ابحث في ${allCalculators.length} حاسبة…',
          onChanged: (v) => setState(() => _query = v.trim()),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _chips
                .map((cat) => Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: FilterPill(
                        label: cat,
                        selected: _category == cat,
                        onTap: () => setState(() => _category = cat),
                      ),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 14),
        // قوانين الكهرباء بشرح بسيط — مدخل واحد بدل ما تكون متفرقة.
        AppCard(
          color: AppColors.infoBg(context),
          onTap: () => _push(LawsPage(state: widget.state)),
          child: Row(
            children: <Widget>[
              const IconTile(
                icon: Icons.menu_book,
                tone: TileTone.amber,
                size: 42,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'قوانين الكهرباء بشرح بسيط',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Ui.isDark(context)
                            ? Colors.white
                            : const Color(0xFF0B1524),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'المعادلة وامتى تستخدمها ومثال — وزراير تفتح الحاسبة جاهزة',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        height: 1.4,
                        color: Ui.muted(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const TrailingChevron(size: 14),
            ],
          ),
        ),
        if (widget.state.projectType.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          AppCard(
            color: AppColors.successBg(context),
            child: Row(
              children: <Widget>[
                const IconTile(
                  icon: Icons.home_work,
                  tone: TileTone.green,
                  size: 38,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'مشروعك: ${projectTypes.firstWhere((p) => p.id == widget.state.projectType, orElse: () => projectTypes.first).title} — ${roomsPhrase(widget.state.rooms)}. المقايسة بتقترح نقط مشروعك تلقائياً.',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      height: 1.45,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        // تحذير السلامة: شريط رفيع بدل كارت كبير واخد نص الشاشة.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: AppColors.warningBg(context),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: <Widget>[
              const Icon(Icons.warning_amber_rounded,
                  size: 18, color: AppColors.warning),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'افصل التيار وتأكد بنفسك قبل أي قياس أو شغل',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Ui.isDark(context)
                        ? const Color(0xFFFFD98A)
                        : const Color(0xFF8A6100),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showWork && workRows.isNotEmpty) ...<Widget>[
          const SizedBox(height: 20),
          _sectionHeader(context, 'حاسبات الشغل', workRows.length),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: <Widget>[
                for (var i = 0; i < workRows.length; i++)
                  _calcRow(
                    context,
                    icon: workRows[i].$1,
                    title: workRows[i].$2,
                    subtitle: workRows[i].$3,
                    onTap: workRows[i].$4,
                    divider: i != workRows.length - 1,
                  ),
              ],
            ),
          ),
        ],
        for (final (title, chip, defs) in groups)
          if (_category == 'الكل' || _category == chip)
            ...<Widget>[
              const SizedBox(height: 20),
              Builder(builder: (context) {
                final visible = defs.where(_match).toList();
                if (visible.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _sectionHeader(context, title, visible.length),
                    const SizedBox(height: 8),
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 2),
                      child: Column(
                        children: <Widget>[
                          for (var i = 0; i < visible.length; i++)
                            _calcRow(
                              context,
                              icon: _calcIcons[visible[i].id] ??
                                  Icons.calculate,
                              title: visible[i].title,
                              subtitle: visible[i].desc,
                              onTap: () => _openCalc(visible[i]),
                              divider: i != visible.length - 1,
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              }),
            ],
        if (_query.isNotEmpty && !allCalculators.any(_match))
          Padding(
            padding: const EdgeInsets.only(top: 28),
            child: Column(
              children: <Widget>[
                Icon(Icons.search_off, size: 40, color: Ui.muted(context)),
                const SizedBox(height: 10),
                Text(
                  'مفيش حاسبة اسمها «$_query»',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Ui.muted(context),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: 200,
                  child: PrimaryButton(
                    label: 'اعرض كل الحاسبات',
                    icon: Icons.refresh,
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() {
                        _query = '';
                        _category = 'الكل';
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _sectionHeader(BuildContext context, String title, int count) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Ui.isDark(context)
                  ? Colors.white
                  : const Color(0xFF0B1524),
            ),
          ),
        ),
        Text(
          '$count حاسبة',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 11.5,
            color: Ui.muted(context),
          ),
        ),
      ],
    );
  }

  Widget _calcRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required bool divider,
  }) {
    return Column(
      children: <Widget>[
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: <Widget>[
                IconTile(icon: icon, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Ui.isDark(context)
                              ? Colors.white
                              : const Color(0xFF0B1524),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11.5,
                          color: Ui.muted(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const TrailingChevron(size: 14),
              ],
            ),
          ),
        ),
        if (divider) Divider(height: 1, color: Ui.line(context)),
      ],
    );
  }
}

/// شاشة حاسبة واحدة: حقول، زر حساب، نتيجة، خطوات، تنبيه، نسخ.
/// تقبل قيماً جاهزة (من صفحة القوانين)، وتحفظ مدخلاتها تلقائياً
/// (SharedPreferences) فتظهر كما تركها المستخدم عند إعادة الفتح.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({
    super.key,
    required this.def,
    this.initialValues,
    this.state,
  });
  final CalculatorDef def;

  /// قيم جاهزة من صفحة القوانين (لها أولوية على المحفوظ).
  final Map<String, double>? initialValues;

  /// حالة التطبيق لحفظ المدخلات (اختياري).
  final AppState? state;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final Map<String, TextEditingController> _controllers =
      <String, TextEditingController>{};
  final Map<String, double> _selectValues = <String, double>{};
  CalcResult? _result;

  /// رمز العملة من الإعدادات: الحاسبات بتكتب «جنيه» جوه نصوصها الثابتة،
  /// فبنبدّله برمز المستخدم عشان الليبلات والأرقام تتبعه (19/12/2026).
  String _money(String text) {
    final symbol = widget.state?.currencySymbol ?? 'جنيه';
    if (symbol.isEmpty || symbol == 'جنيه') return text;
    return text.replaceAll('جنيه', symbol);
  }

  /// نفس التبديل على نتيجة الحساب كاملة.
  CalcResult _moneyResult(CalcResult r) => CalcResult(
        lines: r.lines.map(_money).toList(),
        steps: r.steps.map(_money).toList(),
        warning: r.warning == null ? null : _money(r.warning!),
      );
  String? _error;
  bool _understood = false;

  @override
  void initState() {
    super.initState();
    // القيم الجاهزة أولاً، ثم المحفوظة، ثم الافتراضية.
    final saved = widget.state?.calcInputsFor(widget.def.id) ??
        <String, double>{};
    for (final field in widget.def.fields) {
      var value = widget.initialValues?[field.key] ??
          saved[field.key] ??
          field.def;
      // حاسبة RCD: مدخل «يوجد أرضي؟» يتملي تلقائياً من اختيار
      // المستخدم في الإعدادات — بس لو المستخدم لم يغيّره يدوياً
      // من قبل (أي مفيش قيمة محفوظة له). القيمة المحفوظة أو الجاهزة
      // من صفحة القوانين لها أولوية، والمدخل يفضل قابلاً للتعديل
      // يدوياً بعد كده.
      if (widget.def.id == 'rcd' &&
          field.key == 'earth' &&
          widget.initialValues?[field.key] == null &&
          !saved.containsKey(field.key)) {
        value = (widget.state?.withEarthing ?? true) ? 1.0 : 0.0;
      }
      if (field.options != null) {
        _selectValues[field.key] = value;
      } else {
        _controllers[field.key] =
            TextEditingController(text: value.toString());
      }
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// أي تغيير في المدخلات يلغي نتيجة قديمة كانت معروضة (كانت تفضل
  /// مكتوبة كأنها نتيجة المدخلات الجديدة).
  void _invalidateResult() {
    if (_error == null && _result == null) return;
    setState(() {
      _error = null;
      _result = null;
    });
  }

  void _compute() {
    final values = <String, double>{};
    for (final field in widget.def.fields) {
      if (field.options != null) {
        values[field.key] = _selectValues[field.key] ?? field.def;
      } else {
        // 19/12/2026 (عيب 11): الأرقام العربية «٥» كانت بترفض — parseNumber
        // بيفهم العربي والإنجليزي مع بعض.
        final parsed = parseNumber(_controllers[field.key]!.text.trim());
        // NaN وInfinity بيعدّوا من tryParse — ممنوعين في أي حساب.
        if (parsed == null || !parsed.isFinite) {
          setState(() => _error = 'أدخل رقماً صحيحاً في حقل "${field.label}"');
          return;
        }
        if (parsed < 0) {
          setState(() => _error = 'القيمة في حقل "${field.label}" لا تكون سالبة');
          return;
        }
        // الحقول اللي بتتقسم عليها لازم تكون أكبر من صفر وإلا النتيجة
        // بتبقى Infinity أو الحاسبة بتقع.
        if (field.positive && parsed <= 0) {
          setState(() =>
              _error = 'الحقل "${field.label}" لازم يكون أكبر من صفر');
          return;
        }
        values[field.key] = parsed;
      }
    }
    setState(() {
      _error = null;
      _result = _moneyResult(widget.def.compute(values));
    });
    // حفظ المدخلات أول بأول — لا تضيع لو التطبيق اتقفل.
    widget.state?.saveCalcInputs(widget.def.id, values);
  }

  @override
  Widget build(BuildContext context) {
    final law = lawForCalculator(widget.def.id);
    return Scaffold(
      appBar: BrandAppBar(showBack: true, title: widget.def.title),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          Text(widget.def.desc, style: Theme.of(context).textTheme.bodyMedium),
          // بطاقة شرح القانون بنفس الأسلوب البسيط (إيه/امتى/مثال).
          if (law != null) ...<Widget>[
            const SizedBox(height: 12),
            Card(
              color: AppColors.infoBg(context),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'القانون باختصار',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        law.equation,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryText(context),
                        ),
                      ),
                    ),
                    Text(law.what),
                    Text('مثال: ${law.example} — ${law.exampleResult}'),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => LawsPage(state: widget.state),
                        ),
                      ),
                      child: const Text('شرح القانون كاملاً (إيه/امتى/إزاي)'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (!_understood)
            Card(
              color: AppColors.warningBg(context),
              child: ListTile(
                leading: const Icon(Icons.warning, color: AppColors.warning),
                title: const Text('افصل التيار وتأكد بنفسك قبل أي قياس أو شغل'),
                trailing: ElevatedButton(
                  onPressed: () => setState(() => _understood = true),
                  child: const Text('فهمت'),
                ),
              ),
            ),
          ...widget.def.fields.map((field) {
            if (field.options != null) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<double>(
                  value: _selectValues[field.key],
                  decoration: InputDecoration(
                    labelText: _money(field.label),
                    border: const OutlineInputBorder(),
                  ),
                  items: field.options!
                      .map((o) => DropdownMenuItem<double>(
                            value: o.$2,
                            child: Text(o.$1),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setState(() => _selectValues[field.key] = value ?? field.def);
                    _invalidateResult();
                  },
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _controllers[field.key],
                keyboardType: TextInputType.number,
                onChanged: (_) => _invalidateResult(),
                decoration: InputDecoration(
                  labelText: _money(field.label),
                  suffixText: field.unit,
                  border: const OutlineInputBorder(),
                ),
              ),
            );
          }),
          if (_error != null)
            Card(
              color: AppColors.dangerBg(context),
              child: ListTile(
                leading: const Icon(Icons.error, color: AppColors.danger),
                title: Text(_error!),
              ),
            ),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed: _compute,
            icon: const Icon(Icons.calculate),
            label: const Text('احسب'),
          ),
          if (_result != null) ...<Widget>[
            const SizedBox(height: 16),
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              child: Card(
                color: AppColors.primary,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _result!.lines
                        .map((line) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(
                                line,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text('إزاي طلعت النتيجة',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ..._result!.steps.map((step) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.arrow_back,
                        color: AppColors.primary, size: 18),
                    title: Text(step, textDirection: TextDirection.rtl),
                  ),
                )),
            if (_result!.warning != null) ...<Widget>[
              const SizedBox(height: 8),
              Card(
                color: AppColors.warningBg(context),
                child: ListTile(
                  leading:
                      const Icon(Icons.warning, color: AppColors.warning),
                  title: Text(_result!.warning!),
                ),
              ),
            ],
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                final text = <String>[
                  widget.def.title,
                  ..._result!.lines,
                  ..._result!.steps,
                ].join('\n');
                Clipboard.setData(ClipboardData(text: text));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم نسخ النتيجة')),
                );
              },
              icon: const Icon(Icons.copy),
              label: const Text('نسخ النتيجة'),
            ),
          ],
        ],
      ),
    );
  }
}
