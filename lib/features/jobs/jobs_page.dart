// ══ jobs_page.dart — الشغل والخطة ══
// بيعمل إيه: قائمة الشغلانات، بدء شغل جديد (نوع + تفاصيل)، وصفحة تفصيل بمراحل الشغل والتسليم.
// أهم اللي جواه: JobsPage و_NewJobTypePage و_NewJobFormPage وJobDetailPage.
// تعدّل إيه فين: خطوات شاشة الشغل الجديد أو تفاصيل الشغلانة: من هنا؛ أنواع الشغل ومراحله في core/jobs.dart.
// بيعتمد على: core/jobs.dart وcalculator.dart وapp_state.

// jobs_page.dart — «بدء شغل جديد»
// المستخدم يختار هيعمل إيه، والتطبيق يعمل له خطة مرتبة يمشي عليها
// بالترتيب لحد التسليم، زي ما اتفق مع العميل: بيانات العميل
// والشغلانة، نطاق الشغل، السعر والدفعات، المدة والمواعيد، مراحل
// الشغل مع خانة إتمام لكل مرحلة، وقائمة تسليم نهائية.
// كل البيانات تتحفظ (SharedPreferences) عشان يرجع ويكمل.
// الاتفاق والسعر من قسم المحاسبة يدخلوا في الخطة تلقائياً.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/calculator.dart';
import '../../core/jobs.dart';
import '../../app/ui.dart';
import '../../core/counts.dart';

/// صفحة قائمة الشغلانات المحفوظة + بدء شغل جديد.
class JobsPage extends StatelessWidget {
  const JobsPage({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'شغلي'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _NewJobTypePage(state: state),
                ),
              ),
              icon: const Icon(Icons.add),
              // IgnorePointer: النقر على نص عربي داخل زرار يوقّع
              // hit-test النص في محرك Flutter للويب ويبلع الضغطة
              // (عطل 1.4.1) — النص للعرض فقط والزرار يستقبل الضغطة.
              label: const IgnorePointer(
                child: Text('بدء شغل جديد'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (state.jobs.isEmpty)
            Card(
              color: AppColors.infoBg(context),
              child: const ListTile(
                leading: Icon(Icons.play_lesson, color: AppColors.primary),
                title: Text('لا توجد شغلانات محفوظة بعد'),
                subtitle: Text(
                  'اختار نوع الشغلانة وسيب التطبيق يعمل لك خطة مرتبة من الاتفاق لحد التسليم',
                ),
              ),
            )
          else
            ...state.jobs.map((job) => Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: job.progress >= 1
                          ? AppColors.success
                          : AppColors.primary,
                      child: Text(
                        '${job.percent}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      job.customerName.isEmpty
                          ? job.typeTitle
                          : '${job.typeTitle} — ${job.customerName}',
                    ),
                    subtitle: Text(
                      'إجمالي ${job.totalPriceTextWith(state.currencySymbol)} · متبقي ${job.remainingTextWith(state.currencySymbol)}',
                    ),
                    trailing: const TrailingChevron(size: 16),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            JobDetailPage(job: job, state: state),
                      ),
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}

/// اختيار نوع الشغلانة الجديدة.
class _NewJobTypePage extends StatelessWidget {
  const _NewJobTypePage({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'هتعمل إيه؟'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          const Text(
            'اختار نوع الشغلانة الأول، وبعدين هنعمل الخطة:',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 12),
          ...jobTypes.map((type) => Card(
                child: ListTile(
                  leading: const Icon(Icons.work, color: AppColors.primary),
                  title: Text(type.title),
                  subtitle: Text(
                    '${type.desc} · مدة تقديرية ${daysPhrase(type.defaultDays)}',
                  ),
                  trailing: const TrailingChevron(size: 16),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _NewJobFormPage(
                        type: type.id,
                        state: state,
                      ),
                    ),
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

/// نموذج بيانات الشغلانة الجديدة (تُعبأ من قسم المحاسبة تلقائياً).
class _NewJobFormPage extends StatefulWidget {
  const _NewJobFormPage({required this.type, required this.state});
  final String type;
  final AppState state;

  @override
  State<_NewJobFormPage> createState() => _NewJobFormPageState();
}

class _NewJobFormPageState extends State<_NewJobFormPage> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _scope;
  late final TextEditingController _price;
  late final TextEditingController _down;
  late final TextEditingController _start;
  int _days = 7;

  @override
  void initState() {
    super.initState();
    final estimate = widget.state.lastEstimate;
    final typeTitle = jobTypes
        .firstWhere((t) => t.id == widget.type, orElse: () => jobTypes.first)
        .title;
    _name = TextEditingController(
      text: estimate['customerName'] as String? ?? '',
    );
    _phone = TextEditingController();
    _address = TextEditingController();
    _scope = TextEditingController(text: typeTitle);
    _price = TextEditingController(
      text: (estimate['total'] as num?)?.toStringAsFixed(0) ?? '',
    );
    _down = TextEditingController(
      text: (estimate['downPayment'] as num?)?.toStringAsFixed(0) ?? '',
    );
    _start = TextEditingController(
      text: DateTime.now().toIso8601String().substring(0, 10),
    );
    _days = jobTypes
        .firstWhere((t) => t.id == widget.type, orElse: () => jobTypes.first)
        .defaultDays;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _scope.dispose();
    _price.dispose();
    _down.dispose();
    _start.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'بيانات الشغلانة'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          if (widget.state.lastEstimate.isNotEmpty)
            Card(
              color: AppColors.successBg(context),
              child: const ListTile(
                leading: Icon(Icons.check_circle, color: AppColors.success),
                title: Text('السعر متعبّي تلقائياً من قسم المحاسبة'),
                subtitle: Text('تقدر تعدّله هنا قبل إنشاء الخطة'),
              ),
            ),
          const SizedBox(height: 8),
          TextField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'اسم العميل',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'تليفون العميل',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _address,
            decoration: const InputDecoration(
              labelText: 'عنوان الشغلانة',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _scope,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'نطاق الشغل المتفق عليه',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _price,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'السعر المتفق عليه (جنيه)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _down,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'الدفعة المقدمة (جنيه)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          // تاريخ البدء بمنتقي تاريخ بدل نص حر (نص غلط كان بيخفي
          // الشغلانة من التقرير الشهري ومن حساب «متأخر»).
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: Theme.of(context).dividerColor),
            ),
            leading: const Icon(Icons.calendar_today),
            title: Text('تاريخ البدء: ${formatDateIso(_start.text)}'),
            trailing: const Icon(Icons.edit, size: 18),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime.tryParse(_start.text) ?? DateTime.now(),
                firstDate: DateTime(2020),
                lastDate: DateTime(2035),
              );
              if (picked != null && mounted) {
                setState(() {
                  _start.text =
                      '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                });
              }
            },
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'المدة التقديرية (أيام)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: _days > 1
                        ? () => setState(() => _days--)
                        : null,
                  ),
                  Text(
                    '$_days',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => setState(() => _days++),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                // اسم العميل مطلوب: فاضي (حتى بعد التعبئة التلقائية
                // من قسم المحاسبة) يمنع الإنشاء برسالة واضحة.
                if (_name.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('اكتب اسم العميل الأول')),
                  );
                  return;
                }
                final job = newJobPlan(
                  type: widget.type,
                  customerName: _name.text.trim(),
                  phone: _phone.text,
                  address: _address.text,
                  scope: _scope.text,
                  // سعر فاضي أو غير صالح → null = «غير محدد» (مش 0).
                  totalPrice: double.tryParse(_price.text.trim()),
                  downPayment: double.tryParse(_down.text) ?? 0,
                  startDate: _start.text,
                );
                job.durationDays = _days;
                widget.state.addJob(job);
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        JobDetailPage(job: job, state: widget.state),
                  ),
                );
              },
              icon: const Icon(Icons.check),
              // IgnorePointer: النقر على نص عربي داخل زرار يوقّع
              // hit-test النص في محرك Flutter للويب ويبلع الضغطة
              // من غير أي رسالة — فشل حياً 5 مرات (عطل 1.4.1).
              // النص للعرض فقط والزرار نفسه يستقبل الضغطة.
              label: const IgnorePointer(
                child: Text('إنشاء الخطة'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// صفحة تفاصيل شغلانة: المراحل والتسليم والبيانات.
class JobDetailPage extends StatefulWidget {
  const JobDetailPage({super.key, required this.job, required this.state});
  final JobPlan job;
  final AppState state;

  @override
  State<JobDetailPage> createState() => _JobDetailPageState();
}

class _JobDetailPageState extends State<JobDetailPage> {
  late final TextEditingController _notes;
  late final TextEditingController _scope;

  @override
  void initState() {
    super.initState();
    _notes = TextEditingController(text: widget.job.notes);
    _scope = TextEditingController(text: widget.job.scope);
  }

  @override
  void dispose() {
    _notes.dispose();
    _scope.dispose();
    super.dispose();
  }

  void _save() {
    widget.job.notes = _notes.text;
    widget.job.scope = _scope.text;
    widget.state.updateJob(widget.job);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ الشغلانة')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    return Scaffold(
      appBar: BrandAppBar(showBack: true, title: job.typeTitle,
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            tooltip: 'حذف الشغلانة',
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('حذف الشغلانة؟'),
                  content: const Text('سيتم حذف الخطة وكل بياناتها.'),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      // IgnorePointer: نفس عطل hit-test النص العربي
                      // في محرك الويب — النص للعرض فقط.
                      child: const IgnorePointer(
                        child: Text('إلغاء'),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      // IgnorePointer: نفس عطل hit-test النص العربي
                      // في محرك الويب — النص للعرض فقط.
                      child: const IgnorePointer(
                        child: Text('حذف'),
                      ),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                widget.state.deleteJob(job.id);
                if (context.mounted) Navigator.of(context).pop();
              }
            },
          ),
        ],),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          // بيانات العميل والشغلانة
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'بيانات العميل والشغلانة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text('العميل: ${job.customerName.isEmpty ? '—' : job.customerName}'),
                  Text('التليفون: ${job.phone.isEmpty ? '—' : job.phone}'),
                  Text('العنوان: ${job.address.isEmpty ? '—' : job.address}'),
                  Text('البدء: ${job.startDate.isEmpty ? '—' : job.startDate} · المدة: ${daysPhrase(job.durationDays)}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _scope,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'نطاق الشغل المتفق عليه',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _save(),
          ),
          const SizedBox(height: 12),
          // السعر والدفعات
          Card(
            color: AppColors.successBg(context),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'السعر المتفق عليه: ${job.totalPriceTextWith(widget.state.currencySymbol)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                      'الدفعة المقدمة: ${formatMoney(job.downPayment, symbol: widget.state.currencySymbol)}'),
                  Text(
                    'المتبقي عند التسليم: ${job.remainingTextWith(widget.state.currencySymbol)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // مراحل الشغل
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'مراحل الشغل بالترتيب',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Text('${job.stageDone.where((e) => e).length} من ${job.stages.length}'),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: job.progress,
            color: AppColors.amber,
            backgroundColor: AppColors.adaptive(
                context, Colors.grey.shade300, const Color(0xFF3A3A3A)),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 8),
          ...job.stages.asMap().entries.map((entry) {
            final index = entry.key;
            final stage = entry.value;
            final done = index < job.stageDone.length && job.stageDone[index];
            // مرحلة مرتبطة بالتأريض (عنوانها أو تفاصيلها فيها
            // «تأريض») تتبهت وتتعطّل لما المستخدم مختار من غير أرضي.
            final isEarthStage = !widget.state.withEarthing &&
                (stage.title.contains('تأريض') ||
                    stage.details.contains('تأريض'));
            return Opacity(
              opacity: isEarthStage ? 0.45 : 1.0,
              child: Card(
                child: CheckboxListTile(
                  value: done,
                  onChanged: isEarthStage
                      ? null
                      : (value) {
                          setState(() {
                            job.stageDone[index] = value ?? false;
                          });
                          widget.state.updateJob(job);
                        },
                  title: Text(
                    '${index + 1}. ${stage.title}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(isEarthStage
                      ? '${stage.details}\nمش منفّذ — الخطة من غير تأريض'
                      : stage.details),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          // قائمة التسليم النهائية
          const Text(
            'قائمة التسليم النهائية',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...handoverChecklist.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final done =
                index < job.handoverDone.length && job.handoverDone[index];
            // بند التأريض في قائمة التسليم يتبهت ويتعطّل لما
            // المستخدم مختار من غير أرضي (بدل ما يتمسح).
            final isEarthItem =
                !widget.state.withEarthing && item.contains('تأريض');
            return Opacity(
              opacity: isEarthItem ? 0.45 : 1.0,
              child: Card(
                child: CheckboxListTile(
                  value: done,
                  onChanged: isEarthItem
                      ? null
                      : (value) {
                          setState(() {
                            job.handoverDone[index] = value ?? false;
                          });
                          widget.state.updateJob(job);
                        },
                  title: Text(item),
                  subtitle: isEarthItem
                      ? const Text('مش منفّذ — الخطة من غير تأريض')
                      : null,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          TextField(
            controller: _notes,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'ملاحظات على الشغلانة',
              hintText: 'اكتب أي ملاحظة…',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _save(),
          ),
          const SizedBox(height: 16),
          if (job.stagesComplete && job.handoverComplete)
            Card(
              color: AppColors.successBg(context),
              child: const ListTile(
                leading: Icon(Icons.emoji_events, color: AppColors.success),
                title: Text(
                  'الشغلانة مكتملة ومسلّمة — مبروك!',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('كل المراحل والتسليم النهائي مكتملين.'),
              ),
            ),
        ],
      ),
    );
  }
}
