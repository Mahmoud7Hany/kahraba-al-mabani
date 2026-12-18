// ══ billing_page.dart — محاسبة العميل وحساب الشغل ══
// بيعمل إيه: تقدير تكلفة الشغل بالنقط، وتسجيله شغلانة في ملف العميل، وحساب النتيجة لحظياً مع الدفعة المقدمة.
// أهم اللي جواه: BillingPage و_BillingPageState.
// تعدّل إيه فين: حقول التقدير أو طريقة عرض النتيجة: من هنا؛ أسعار النقط من core/billing.dart.
// بيعتمد على: core/billing.dart وcalculator.dart وaccounts.dart وjobs_page.

// تعديل 18/12/2026 (إصلاح عيب): التقدير بقى يتسجل شغلانة في ملف العميل
// (موجود أو جديد) مع رسالة نجاح/خطأ، والنتيجة بتتحسب لحظياً مع الدفعة
// المقدمة وباقي الحقول بدل ما تستنى tab أو ضغطة الزر.
// billing_page.dart — محاسبة العميل وحساب الشغل
// 1) حاسبة النقط: عدد وسعر لكل نوع، وإجمالي المصنعية.
// 2) تكلفة الشغل الكاملة: خامات + مصنعية + إضافات، مع دفعة ومتبقي.
// 3) إزاي تتفق في الشغل: خطوات وبنود اتفاق جاهز ونصائح.
// 4) تنظيم الشغل: رابط لخطط الشغل المحفوظة.
// كل الأسعار استرشادية وبتاريخها، وتتحفظ أول بأول.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/accounts.dart';
import '../../core/counts.dart';
import '../../core/billing.dart';
import '../../core/calculator.dart';
import '../jobs/jobs_page.dart';
import '../../app/ui.dart';

/// صفحة محاسبة العميل.
/// [embedded] = true عندما تكون تبويباً داخل الـ Shell (بلا Scaffold
/// أو AppBar خاصين بها، لأن الـ Shell يوفرهما) — false عند فتحها
/// كصفحة مستقلة من الرئيسية أو من أدوات الشغل.
class BillingPage extends StatefulWidget {
  const BillingPage({super.key, required this.state, this.embedded = false});
  final AppState state;
  final bool embedded;

  @override
  State<BillingPage> createState() => _BillingPageState();
}

class _BillingPageState extends State<BillingPage> {
  final Map<String, TextEditingController> _priceControllers =
      <String, TextEditingController>{};
  late final TextEditingController _materialsController;
  late final TextEditingController _extrasController;
  late final TextEditingController _downController;
  late final TextEditingController _customerController;
  JobCost? _cost;

  @override
  void initState() {
    super.initState();
    for (final type in pointTypes) {
      final saved = widget.state.pointPrices[type.id];
      _priceControllers[type.id] = TextEditingController(
        text: (saved ?? type.defaultPrice).toStringAsFixed(0),
      );
    }
    final form = widget.state.billingForm;
    _materialsController = TextEditingController(
      text: (form['materials'] as num?)?.toString() ?? '',
    );
    _extrasController = TextEditingController(
      text: (form['extras'] as num?)?.toString() ?? '',
    );
    _downController = TextEditingController(
      text: (form['downPayment'] as num?)?.toString() ?? '',
    );
    _customerController = TextEditingController(
      text: form['customerName'] as String? ?? '',
    );
  }

  @override
  void dispose() {
    for (final c in _priceControllers.values) {
      c.dispose();
    }
    _materialsController.dispose();
    _extrasController.dispose();
    _downController.dispose();
    _customerController.dispose();
    super.dispose();
  }

  /// أسعار النقط. الحقل الفاضي = صفر (مش السعر الافتراضي) — قبل كده
  /// كان بيحسب بسعر مش مكتوب على الشاشة فيطلع إجمالي غلط.
  Map<String, double> get _prices {
    final map = <String, double>{};
    for (final type in pointTypes) {
      final text = _priceControllers[type.id]!.text.trim();
      map[type.id] = text.isEmpty ? 0 : (double.tryParse(text) ?? 0);
    }
    return map;
  }

  /// في سعر نقطة فاضي؟ (بيتعرض تنبيه تحت الجدول).
  bool get _hasEmptyPrice => pointTypes.any(
      (t) => _priceControllers[t.id]!.text.trim().isEmpty);

  double get _laborTotal =>
      pointsTotal(widget.state.pointCounts, _prices);

  Future<void> _useProjectEstimate() async {
    if (widget.state.projectType.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('اختار مشروعك الأول من معالج التأسيس'),
        ),
      );
      return;
    }
    // أعداد النقط المحفوظة بتتكتب فوق — نأكد الأول (كانت بتتمسح
    // بضغطة واحدة من غير ما المستخدم ياخد باله).
    final existing = widget.state.pointCounts.values.any((c) => c > 0);
    if (existing) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('تعبئة عدد النقط من المشروع؟'),
          content: const Text(
              'الأعداد اللي انت كاتبها هتتستبدل بتقدير المشروع.'),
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
    final estimate = pointsFromProject(
      widget.state.projectType,
      widget.state.rooms,
      widget.state.floors,
    );
    setState(() {
      estimate.forEach((id, count) => widget.state.setPointCount(id, count));
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم تعبئة عدد النقط من تقدير مشروعك')),
    );
  }

  /// تعديل 18/12/2026 (إصلاح عيب): حساب من المدخلات الحالية — يُستخدم
  /// للحساب الحيّ مع كل تغيير وللزر.
  JobCost _costFromInputs() {
    final materials = double.tryParse(_materialsController.text) ?? 0;
    final extras = double.tryParse(_extrasController.text) ?? 0;
    final down = double.tryParse(_downController.text) ?? 0;
    return jobCost(
      materials: materials,
      labor: _laborTotal,
      extras: extras,
      downPayment: down,
    );
  }

  /// تعديل 18/12/2026 (إصلاح عيب): النتيجة (والمتبقي) بتتحسب لحظياً مع
  /// كل تغيير في الخامات/الإضافات/الدفعة المقدمة — قبل كده الدفعة
  /// المقدمة كانت بتتقبل الكتابة لكن الحساب بيتجاهلها لحد ما تعمل tab.
  void _recalcLive() {
    setState(() => _cost = _costFromInputs());
  }

  /// شغلانة التقدير اللي اتحفظت من الزر — بنحدّثها بدل ما نكرّرها.
  String? _savedJobId;

  /// تعديل 18/12/2026 (إصلاح عيب): الزر كان بيعرض الإجمالي وبس — مفيش
  /// شغلانة كانت بتتسجل ولا رسالة نجاح/خطأ. بقى بيحفظ التقدير شغلانة
  /// في ملف العميل: باسم عميل موجود أو باسم جديد (بيعمل العميل)،
  /// وبيعرض رسالة نجاح، ورسالة خطأ لو الاسم فاضي.
  Future<void> _computeCost() async {
    final cost = _costFromInputs();
    final name = _customerController.text.trim();
    setState(() => _cost = cost);
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('اكتب اسم العميل الأول — التقدير بيتحفظ في ملفه'),
        ),
      );
      return;
    }
    final state = widget.state;
    var client = state.accountClients
        .where((c) => c.name.trim() == name)
        .firstOrNull;
    final isNewClient = client == null;
    if (client == null) {
      final created = AccountClient(
        id: newCalcId('client'),
        name: name,
        createdAt: todayIso(),
        updatedAt: todayIso(),
      );
      state.addAccountClient(created);
      client = created;
    }
    final points = pointsCountTotal(state.pointCounts);
    final existing = _savedJobId == null
        ? null
        : state.accountJobs.where((j) => j.id == _savedJobId).firstOrNull;
    if (existing != null && existing.clientId == client.id) {
      existing
        ..agreedPrice = cost.total
        ..linkedPoints = points
        ..linkedTotal = cost.total
        ..linkedAt = todayIso();
      state.updateClientJob(
        existing,
        changeSummary:
            'تحديث تقدير محاسبة العميل: ${formatMoney(cost.total, symbol: state.currencySymbol)}',
      );
    } else {
      final job = ClientJob(
        id: newCalcId('job'),
        clientId: client.id,
        description: 'تقدير تكلفة — محاسبة العميل',
        date: todayIso(),
        type: JobType.finishing,
        agreedPrice: cost.total,
        status: JobStatus.ongoing,
        linkedPoints: points,
        linkedTotal: cost.total,
        linkedAt: todayIso(),
      );
      state.addClientJob(job);
      _savedJobId = job.id;
    }
    state.saveBillingForm(<String, dynamic>{
      'materials': cost.materials,
      'extras': cost.extras,
      'downPayment': cost.downPayment,
      'customerName': name,
      'labor': _laborTotal,
      'total': cost.total,
    });
    state.setLastEstimate(<String, dynamic>{
      'labor': _laborTotal,
      'materials': cost.materials,
      'extras': cost.extras,
      'total': cost.total,
      'downPayment': cost.downPayment,
      'customerName': name,
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'اتحفظ التقدير في ملف «${client.name}»'
          '${isNewClient ? ' (عميل جديد)' : ''}'
          ' — شغلانة ${formatMoney(cost.total, symbol: state.currencySymbol)}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final totalPoints = pointsCountTotal(state.pointCounts);
    final body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          Card(
            color: AppColors.warningBg(context),
            child: const ListTile(
              leading: Icon(Icons.warning, color: AppColors.warning),
              title: Text(
                'كل الأسعار هنا استرشادية',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(indicativeNote),
            ),
          ),
          const SizedBox(height: 16),
          // تعديل 18/12/2026 (إصلاح عيب): العنوان كان متزاحم مع لينك
          // «من مشروعي» على نفس السطر — بقوا سطرين منفصلين.
          const Text(
            'حاسبة النقط (المصنعية)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: _useProjectEstimate,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: const Size(0, 34),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.home_work, size: 18),
              label: const Text('من مشروعي'),
            ),
          ),
          // تلميح أول مرة: يعني إيه نقطة ومصنعية (يتقفل ويفضل مقفول).
          TermHint(
            id: 'points_labor',
            alreadySeen: state.hintSeen('points_labor'),
            onSeen: state.markHintSeen,
            text: 'النقطة = وحدة شغل (لمبة/بريزة/مفتاح). '
                'المصنعية = تكلفة شغلك اليدوي (عدد النقط × سعر النقطة) '
                'قبل الخامات. «من مشروعي» بيجيب الغرف والنقط المسجلة '
                'في مشروعك بدل ما تدخلها بإيدك.',
          ),
          const SizedBox(height: 8),
          ...pointTypes.map((type) {
            final count = state.pointCounts[type.id] ?? 0;
            return Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            type.title,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'سعر النقطة الافتراضي ${type.defaultPrice.toStringAsFixed(0)} جنيه (استرشادي — $priceDate)',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: count > 0
                          ? () =>
                              state.setPointCount(type.id, count - 1)
                          : null,
                      tooltip: 'تقليل',
                    ),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        '$count',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: () =>
                          state.setPointCount(type.id, count + 1),
                      tooltip: 'زيادة',
                    ),
                    // تعديل 18/12/2026 (إصلاح عيب): labelText الطافي كان
                    // بيرسم فوق حد الخانة في RTL والنص بيقطع الخط. بقى
                    // ليبل عادي فوق الخانة.
                    SizedBox(
                      width: 84,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            'السعر',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 11,
                              color: Ui.muted(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          TextField(
                        controller: _priceControllers[type.id],
                        keyboardType: TextInputType.number,
                        style: const TextStyle(
                            fontFamily: 'Cairo', fontSize: 13),
                        decoration: const InputDecoration(
                          hintText: '0',
                          suffixText: 'جنيه',
                          suffixStyle: TextStyle(fontSize: 11),
                          isDense: true,
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 8, vertical: 10),
                        ),
                        onChanged: (value) {
                          final price = double.tryParse(value);
                          if (price != null) {
                            state.setPointPrice(type.id, price);
                          }
                          setState(() {});
                        },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          Card(
            color: AppColors.primary,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'إجمالي النقط: ${pointsPhrase(totalPoints)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'إجمالي المصنعية: ${_laborTotal.toStringAsFixed(0)} جنيه (استرشادي)',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  if (_hasEmptyPrice) ...<Widget>[
                    const SizedBox(height: 6),
                    const Text(
                      'في سعر نقطة فاضي — بيتحسب صفر. اكتب سعر كل نوع.',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          // 2) تكلفة الشغل الكاملة
          const Text(
            'تكلفة الشغل الكاملة',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _customerController,
            decoration: const InputDecoration(
              labelText: 'اسم العميل (اختياري)',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _recalcLive(),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _materialsController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'تكلفة الخامات (جنيه)',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _recalcLive(),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _extrasController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'إضافات (نقل / عدة / أخرى) (جنيه)',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _recalcLive(),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _downController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'الدفعة المقدمة (جنيه)',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _recalcLive(),
          ),
          const SizedBox(height: 8),
          Text(
            'المصنعية من حاسبة النقط: ${_laborTotal.toStringAsFixed(0)} جنيه',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _computeCost,
              icon: const Icon(Icons.calculate),
              label: const Text('احسب التكلفة الكاملة واحفظ التقدير'),
            ),
          ),
          if (_cost != null) ...<Widget>[
            const SizedBox(height: 12),
            Card(
              color: AppColors.successBg(context),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'الإجمالي: ${_cost!.total.toStringAsFixed(0)} جنيه',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      'خامات ${_cost!.materials.toStringAsFixed(0)} + مصنعية ${_cost!.labor.toStringAsFixed(0)} + إضافات ${_cost!.extras.toStringAsFixed(0)}',
                    ),
                    Text(
                      'المتبقي بعد الدفعة: ${_cost!.remaining.toStringAsFixed(0)} جنيه',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const Text(
                      'الأرقام استرشادية وبتاريخ $priceDate — راجع الأسعار الفعلية قبل الاتفاق.',
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          // 3) إزاي تتفق في الشغل
          const Text(
            'إزاي تتفق في الشغل',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...agreementSteps.asMap().entries.map((entry) => Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primary,
                    child: Text(
                      '${entry.key + 1}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(entry.value),
                ),
              )),
          const SizedBox(height: 12),
          Card(
            color: AppColors.infoBg(context),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'بنود اتفاق مكتوب جاهز',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  ...agreementTerms.map((t) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text('· $t', style: const TextStyle(height: 1.5)),
                      )),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        final text = <String>[
                          'اتفاق شغل — كهرباء مباني',
                          ...agreementTerms,
                        ].join('\n');
                        Clipboard.setData(ClipboardData(text: text));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('تم نسخ بنود الاتفاق'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy),
                      label: const Text('نسخ بنود الاتفاق'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'نصائح للاتفاق',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...agreementTips.map((t) => Card(
                child: ListTile(
                  leading: const Icon(Icons.lightbulb,
                      color: AppColors.amber),
                  title: Text(t),
                ),
              )),
          const SizedBox(height: 20),
          // 4) تنظيم الشغل
          const Text(
            'تنظيم الشغل',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.play_lesson,
                  color: AppColors.primary),
              title: const Text('خطط الشغل المحفوظة'),
              subtitle: Text(
                state.jobs.isEmpty
                    ? 'لا توجد شغلانات محفوظة بعد — ابدأ شغل جديد بخطة مرتبة'
                    : '${state.jobs.length} شغلانة محفوظة — اضغط للمتابعة',
              ),
              trailing: const TrailingChevron(size: 16),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => JobsPage(state: state),
                ),
              ),
            ),
          ),
        ],
      );
    if (widget.embedded) return body;
    return Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'محاسبة العميل وحساب الشغل'),
      body: body,
    );
  }
}
