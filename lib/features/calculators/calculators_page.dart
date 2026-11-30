// calculators_page.dart — الحاسبات الـ15
// شبكة كروت مصنفة، وشاشة لكل حاسبة: حقول إدخال، تحقق، زر حساب،
// نتيجة كبيرة واضحة، وخطوات الحل بالأرقام، وتنبيه سلامة، ونسخ النتيجة.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/calculators.dart';
import '../../core/founding.dart';
import '../../core/laws.dart';
import '../laws/laws_page.dart';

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

  List<String> get _categories {
    final cats = <String>{'الكل'};
    for (final c in allCalculators) {
      cats.add(c.category);
    }
    return cats.toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = allCalculators.where((c) {
      if (_category != 'الكل' && c.category != _category) return false;
      if (_query.isNotEmpty &&
          !c.title.contains(_query) &&
          !c.desc.contains(_query)) {
        return false;
      }
      return true;
    }).toList();
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'ابحث في الحاسبات...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: _categories
                .map((cat) => Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: _category == cat,
                        onSelected: (_) => setState(() => _category = cat),
                      ),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 8),
        // بطاقة قوانين الكهرباء بشرح بسيط (إيه/امتى/ازاي/مثال).
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            color: AppColors.infoBg(context),
            child: ListTile(
              leading: const Icon(Icons.menu_book, color: AppColors.primary),
              title: const Text(
                'قوانين الكهرباء — شرح بسيط',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'كل قانون: المعادلة، وامتى تستخدمه، وازاي، ومثال بأرقام — مع زرار يفتح الحاسبة بالقيم الجاهزة',
              ),
              trailing: const Icon(Icons.arrow_back_ios, size: 16),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LawsPage(state: widget.state),
                ),
              ),
            ),
          ),
        ),
        // بانر المشروع المختار: الحاسبات مظبوطة عليه.
        if (widget.state.projectType.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Card(
              color: AppColors.successBg(context),
              child: ListTile(
                leading:
                    const Icon(Icons.home_work, color: AppColors.success),
                title: Text(
                  'مشروعك: ${projectTypes.firstWhere((p) => p.id == widget.state.projectType, orElse: () => projectTypes.first).title} — ${widget.state.rooms} غرف',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'حاسبة المقايسة (BOQ) تقترح عدد نقط مشروعك تلقائياً',
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            color: AppColors.warningBg(context),
            child: const ListTile(
              leading: Icon(Icons.warning, color: AppColors.warning),
              title: Text(
                'افصل التيار وتأكد بنفسك قبل أي قياس أو شغل',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('اضغط "فهمت" للمتابعة — هذا التحذير يظهر عند أول فتح لأي حاسبة كهربائية'),
            ),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.1,
            ),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final calc = filtered[index];
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          CalculatorScreen(def: calc, state: widget.state),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Icon(Icons.calculate,
                            color: AppColors.primary, size: 28),
                        const SizedBox(height: 8),
                        Text(
                          calc.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          calc.category,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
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

  void _compute() {
    final values = <String, double>{};
    for (final field in widget.def.fields) {
      if (field.options != null) {
        values[field.key] = _selectValues[field.key] ?? field.def;
      } else {
        final parsed = double.tryParse(_controllers[field.key]!.text);
        if (parsed == null) {
          setState(() => _error = 'أدخل رقماً صحيحاً في حقل "${field.label}"');
          return;
        }
        if (parsed < 0) {
          setState(() => _error = 'القيمة في حقل "${field.label}" لا تكون سالبة');
          return;
        }
        values[field.key] = parsed;
      }
    }
    setState(() {
      _error = null;
      _result = widget.def.compute(values);
    });
    // حفظ المدخلات أول بأول — لا تضيع لو التطبيق اتقفل.
    widget.state?.saveCalcInputs(widget.def.id, values);
  }

  @override
  Widget build(BuildContext context) {
    final law = lawForCalculator(widget.def.id);
    return Scaffold(
      appBar: AppBar(title: Text(widget.def.title)),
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
                      child: const Text('شرح القانون كاملاً (إيه/امتى/ازاي)'),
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
                    labelText: field.label,
                    border: const OutlineInputBorder(),
                  ),
                  items: field.options!
                      .map((o) => DropdownMenuItem<double>(
                            value: o.$2,
                            child: Text(o.$1),
                          ))
                      .toList(),
                  onChanged: (value) => setState(
                      () => _selectValues[field.key] = value ?? field.def),
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _controllers[field.key],
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: field.label,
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
