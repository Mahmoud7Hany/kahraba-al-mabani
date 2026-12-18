// ══ founding_page.dart — معالج التأسيس ══
// بيعمل إيه: ياخد نوع المشروع والغرف والأدوار ويعرض خطة التأسيس كاملة: خطوات، دوائر، خامات، تقدير نقط، وإمكانية الحفظ كمشروع.
// أهم اللي جواه: FoundingPage و_FoundingPageState و_EarthingCard و_StepperRow.
// تعدّل إيه فين: خطوات المعالج وشكل عرض الخطة: من هنا؛ منطق الخطة في core/founding.dart والتكلفة في billing.dart.
// بيعتمد على: founding.dart وbilling.dart وprojects.dart وapp_state.

// founding_page.dart — معالج التأسيس التفاعلي
// المستخدم يختار: تأسيس إيه (شقة/بيت/فيلا/محل)، وعدد الغرف والأدوار،
// والمعالج يولّد خطة كاملة من الصفر: الخطوات بالترتيب، والدوائر،
// والخامات بكميات حسب الاختيار، وتقدير النقط. الاختيار يتحفظ
// (SharedPreferences) ويظبط باقي التطبيق عليه.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/billing.dart';
import '../../core/founding.dart';
import '../../core/projects.dart';
import '../billing/billing_page.dart';
import '../../app/ui.dart';
import '../../core/counts.dart';

/// صفحة معالج التأسيس.
class FoundingPage extends StatefulWidget {
  const FoundingPage({super.key, required this.state});
  final AppState state;

  @override
  State<FoundingPage> createState() => _FoundingPageState();
}

class _FoundingPageState extends State<FoundingPage> {
  String _type = 'apartment';
  int _rooms = 3;
  int _floors = 1;
  // اختيار التأريض: بتوصيل أرضي (الافتراضي) أو من غير أرضي.
  bool _withEarthing = true;
  // اسم المشروع (يُملأ تلقائياً بالاسم المشتق وقابل للتعديل).
  late final TextEditingController _nameController;
  // هل عدّل المستخدم الاسم يدوياً؟ لو لا، يتحدث تلقائياً مع الاختيارات.
  bool _nameEdited = false;
  late FoundingPlan _plan;
  List<bool> _stepsDone = <bool>[];

  static const Map<String, IconData> _typeIcons = <String, IconData>{
    'apartment': Icons.apartment,
    'house': Icons.house,
    'villa': Icons.villa,
    'shop': Icons.store,
  };

  @override
  void initState() {
    super.initState();
    if (widget.state.projectType.isNotEmpty) {
      _type = widget.state.projectType;
      _rooms = widget.state.rooms;
      _floors = widget.state.floors;
    }
    // اختيار التأريض المحفوظ (الافتراضي: بتوصيل أرضي).
    _withEarthing = widget.state.withEarthing;
    _nameController = TextEditingController(
      text: defaultProjectName(_type, _rooms, DateTime.now()),
    );
    _regenerate();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  /// يحدّث نص حقل الاسم بالاسم المشتق — بس لو المستخدم
  /// ما عدّلش الاسم يدوياً (الاسم المعدَّل ملكه ولا يُمس).
  void _refreshDerivedName() {
    if (!_nameEdited) {
      _nameController.text =
          defaultProjectName(_type, _rooms, DateTime.now());
    }
  }

  void _regenerate() {
    _plan = generateFoundingPlan(
      _type,
      rooms: _rooms,
      floors: _floors,
      withEarthing: _withEarthing,
    );
    _stepsDone = List<bool>.filled(_plan.steps.length, false);
  }

  void _saveProject({bool asNew = false}) {
    // الاسم بعد trim؛ ولو فاضي يُستخدم الاسم المشتق.
    final typed = _nameController.text.trim();
    final name = typed.isEmpty
        ? defaultProjectName(_type, _rooms, DateTime.now())
        : typed;
    // الحفظ ينشّط المشروع: نثبّت نوعه وغرفه وأدواره واختيار
    // التأريض في الحالة أولاً، عشان saveProject يحفظ القيم
    // الحالية (مش القديمة) وكارت الرئيسية يعرضه فوراً.
    widget.state.setProject(_type, _rooms, _floors);
    widget.state.setWithEarthing(_withEarthing);
    final saved = widget.state.saveProject(name: name, asNew: asNew);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم حفظ مشروع «${saved.name}» — الحاسبات والقوائم مظبوطة عليه',
        ),
      ),
    );
  }

  Future<void> _usePointsEstimate() async {
    // أعداد النقط المحفوظة بتتكتب فوق — نأكد الأول.
    if (widget.state.pointCounts.values.any((c) => c > 0)) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('تعبئة عدد النقط من المشروع؟'),
          content: const Text(
              'الأعداد اللي انت كاتبها في حاسبة النقط هتتستبدل بتقدير المشروع.'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('استبدل'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    final estimate = pointsFromProject(_type, _rooms, _floors);
    estimate.forEach((id, count) => widget.state.setPointCount(id, count));
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BillingPage(state: widget.state),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final doneCount = _stepsDone.where((e) => e).length;
    return Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'معالج التأسيس'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          const Text(
            'هتأسس إيه؟',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            // نسبة أعرض قليلاً عشان وصف النوع (سطرين) ما يفيضش —
            // كان بيعمل overflow ‏9.3px عند 390 (نفس عيب شبكة الرئيسية).
            childAspectRatio: 1.35,
            children: projectTypes.map((t) {
              final selected = _type == t.id;
              return Card(
                color: selected ? AppColors.primary : null,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(() {
                    _type = t.id;
                    if (_type == 'apartment' || _type == 'shop') {
                      _floors = 1;
                    }
                    _regenerate();
                    _refreshDerivedName();
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          _typeIcons[t.id] ?? Icons.home,
                          color: selected
                              ? Colors.white
                              : AppColors.primaryText(context),
                          size: 28,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          t.title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: selected ? Colors.white : null,
                          ),
                        ),
                        Text(
                          t.desc,
                          style: TextStyle(
                            fontSize: 11,
                            color: selected
                                ? Colors.white70
                                : Theme.of(context).textTheme.bodySmall?.color,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          _StepperRow(
            label: 'عدد الغرف',
            value: _rooms,
            min: 1,
            max: 12,
            onChanged: (v) => setState(() {
              _rooms = v;
              _regenerate();
              _refreshDerivedName();
            }),
          ),
          if (_type == 'house' || _type == 'villa') ...<Widget>[
            const SizedBox(height: 8),
            _StepperRow(
              label: 'عدد الأدوار',
              value: _floors,
              min: 1,
              max: 5,
              onChanged: (v) => setState(() {
                _floors = v;
                _regenerate();
                _refreshDerivedName();
              }),
            ),
          ],
          const SizedBox(height: 16),
          // اختيار التأريض — بنفس نمط بطاقات الأنواع.
          const Text(
            'التأريض',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: _EarthingCard(
                  selected: _withEarthing,
                  icon: Icons.electrical_services,
                  title: 'بتوصيل أرضي',
                  desc: 'المعيار الآمن — تأريض لكل الدوائر',
                  onTap: () => setState(() {
                    _withEarthing = true;
                    _regenerate();
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _EarthingCard(
                  selected: !_withEarthing,
                  icon: Icons.electrical_services_outlined,
                  title: 'من غير أرضي',
                  desc: 'من غير تأريض — الـ RCD حماية إضافية فقط',
                  onTap: () => setState(() {
                    _withEarthing = false;
                    _regenerate();
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // اسم المشروع — مليان تلقائياً بالاسم المشتق وقابل للتعديل.
          TextField(
            controller: _nameController,
            onChanged: (_) => _nameEdited = true,
            decoration: const InputDecoration(
              labelText: 'اسم المشروع',
              hintText: 'مثال: شقة — 3 غرف — 30/11/2026',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.label_outline),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveProject,
              icon: const Icon(Icons.save),
              label: const Text('احفظ ده كمشروعي'),
            ),
          ),
          const SizedBox(height: 8),
          // نسخة جديدة بنفس المواصفات: الحفظ العادي بيحدّث المشروع
          // النشط، والزرار ده بيعمل مشروع تاني بمعرّف جديد.
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _saveProject(asNew: true),
              icon: const Icon(Icons.copy_all),
              label: const Text('احفظ كنسخة جديدة'),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'خطوات التأسيس بالترتيب',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              // «3 من 11» — صيغة عربية لا تتعكس في RTL.
              Text('$doneCount من ${_plan.steps.length} خطوة'),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: _plan.steps.isEmpty
                ? 0
                : doneCount / _plan.steps.length,
            color: AppColors.amber,
            backgroundColor:
                AppColors.adaptive(context, Colors.grey.shade300, const Color(0xFF3A3A3A)),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 8),
          ..._plan.steps.asMap().entries.map((entry) {
            final index = entry.key;
            final step = entry.value;
            return Card(
              child: CheckboxListTile(
                value: _stepsDone[index],
                onChanged: (v) =>
                    setState(() => _stepsDone[index] = v ?? false),
                title: Text(
                  '${index + 1}. ${step.title}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(step.details),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            );
          }),
          const SizedBox(height: 20),
          const Text(
            'دوائر لوحة التوزيع المقترحة',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ..._plan.circuits.map((c) => Card(
                child: ListTile(
                  leading: const Icon(Icons.electrical_services,
                      color: AppColors.primary),
                  title: Text(c.name),
                  subtitle: Text('قاطع ${c.breaker} · سلك ${c.wire}'),
                ),
              )),
          const SizedBox(height: 20),
          const Text(
            'قائمة الخامات (كميات تقديرية)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ..._plan.materials.map((m) => Card(
                child: ListTile(
                  title: Text(m.name),
                  subtitle: Text(m.note),
                  trailing: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '${m.qty} ${m.unit}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              )),
          const SizedBox(height: 20),
          Card(
            color: AppColors.infoBg(context),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'تقدير النقط لمشروعك: ${pointsPhrase(_plan.totalPoints)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _plan.pointEstimate.entries
                        .map((e) =>
                            '${_pointTitle(e.key)}: ${e.value}')
                        .join(' · '),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _usePointsEstimate,
                      icon: const Icon(Icons.calculate),
                      label: const Text(
                          'استخدم التقدير ده في حاسبة النقط'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppColors.warningBg(context),
            child: ListTile(
              leading: const Icon(Icons.warning, color: AppColors.warning),
              title: const Text(
                'تنبيه سلامة',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              // النص يتغير مع اختيار التأريض — وفي الحالتين: الـ RCD
              // حماية إضافية فقط وليس بديلاً عن الأرضي أبداً.
              subtitle: Text(
                _withEarthing
                    ? 'الأرضي إلزامي في كل دائرة، والقاطع التفاضلي RCD حماية إضافية فقط وليس بديلاً عن الأرضي.'
                    : 'اخترت التوصيل من غير أرضي — انتبه: الأرضي هو المعيار الآمن، والـ RCD حماية إضافية فقط وليس بديلاً عن الأرضي، وجهاز من غير أرضي مش آمن.',
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _pointTitle(String id) => switch (id) {
        'switch' => 'مفتاح',
        'socket' => 'بريزة',
        'lamp' => 'لمبة',
        'fan' => 'مروحة',
        'ac' => 'تكييف',
        'heater' => 'سخان',
        'data' => 'نت (داتا)',
        _ => id,
      };
}

/// بطاقة اختيار التأريض — بنفس نمط بطاقات الأنواع
/// (المختارة بلون primary ونص أبيض).
class _EarthingCard extends StatelessWidget {
  const _EarthingCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.desc,
    required this.onTap,
  });
  final bool selected;
  final IconData icon;
  final String title;
  final String desc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: selected ? AppColors.primary : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                icon,
                color: selected
                    ? Colors.white
                    : AppColors.primaryText(context),
                size: 28,
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: selected ? Colors.white : null,
                ),
              ),
              Text(
                desc,
                style: TextStyle(
                  fontSize: 11,
                  color: selected
                      ? Colors.white70
                      : Theme.of(context).textTheme.bodySmall?.color,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// صف اختيار عددي (زرار - و +).
class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });
  final String label;
  final int value;
  final int min;
  final int max;
  final void Function(int) onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              onPressed:
                  value > min ? () => onChanged(value - 1) : null,
              tooltip: 'تقليل',
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                '$value',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed:
                  value < max ? () => onChanged(value + 1) : null,
              tooltip: 'زيادة',
            ),
          ],
        ),
      ),
    );
  }
}
