// ══ invoice_wizard_page.dart — معالج فاتورة جديدة ══
// بيعمل إيه: فاتورة جديدة في 3 خطوات: العميل، البنود، المراجعة — مع تحقق واضح ورسالة سبب لو حاجة ناقصة.
// أهم اللي جواه: InvoiceWizardPage و_InvoiceWizardPageState.
// تعدّل إيه فين: خطوات المعالج أو حقولها: من هنا؛ حساب الإجمالي في calculator.dart.
// بيعتمد على: app_state وaccounts.dart وcalculator.dart وinvoices_page وpayment_sheet وroom_calculator_page.

// تعديل 18/12/2026 (إصلاح عيب): مسار معالج الفاتورة بقى مقفول من
// غير طريق مسدود — التحقق من العميل محلول من القائمة، وإنشاء الفاتورة
// بيوضّح السبب بدل ما يرجع بصمت.
// invoice_wizard_page.dart — معالج فاتورة جديدة في 3 خطوات:
// 1 العميل، 2 البنود أو الغرف، 3 الحساب.
// تبديل فوق بين «بالنقاط» و«بنود منفصلة»، وشريط إجمالي ثابت
// تحت (إجمالي الشغل وعدد البنود أو الغرف/النقاط) وزر إنشاء.
// الإنشاء يحفظ فاتورة + شغلانة مربوطة (مصدر الحقيقة المالية
// يبقى الشغلانة).
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/accounts.dart';
import '../../core/calculator.dart';
import '../../core/normalize.dart';
import 'invoices_page.dart';
import 'payment_sheet.dart';
import 'room_calculator_page.dart';
import '../../app/ui.dart';
import '../../core/counts.dart';

/// معالج فاتورة جديدة. [initialKind] إما 'points' أو 'items'.
class InvoiceWizardPage extends StatefulWidget {
  const InvoiceWizardPage({
    super.key,
    required this.state,
    required this.initialKind,
  });
  final AppState state;
  final String initialKind;

  @override
  State<InvoiceWizardPage> createState() => _InvoiceWizardPageState();
}

class _InvoiceWizardPageState extends State<InvoiceWizardPage> {
  int _step = 0;
  late String _kind;
  String? _clientId;
  String _invoiceDate = '';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _agreedController = TextEditingController();
  final TextEditingController _jobDescController = TextEditingController();
  Set<String> _selectedRoomIds = <String>{};
  final List<InvoiceLine> _itemLines = <InvoiceLine>[];

  /// مفتاح ثابت لكل بند منفصل: بدون كده حذف صف بيعمل إزاحة لنصوص
  /// الصفوف اللي بعده (TextFormField بيحفظ حالته بالفهرس).
  final List<String> _itemKeys = <String>[];
  JobType _jobType = JobType.finishing;
  bool _agreedEdited = false;
  bool _jobDescEdited = false;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind == 'items' ? 'items' : 'points';
    _invoiceDate = todayIso();
    // 19/12/2026 (قرار حوده): الفاتورة الجديدة تبدأ فاضية — مفيش غرفة
    // متعلمة صح، ومفيش أي حاجة بتتعدى من فاتورة للي بعدها.
    _selectedRoomIds = <String>{};
    // القيم الافتراضية بتتحسب بعد أول إطار — ممنوع نكتب في كنترولر
    // أثناء build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncAgreedDefault();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _agreedController.dispose();
    _jobDescController.dispose();
    super.dispose();
  }

  List<InvoiceLine> get _lines {
    if (_kind == 'points') {
      final rooms = widget.state.calcRooms
          .where((r) => _selectedRoomIds.contains(r.id))
          .toList();
      return invoiceLines(
          widget.state.calcItems, rooms, widget.state.calcMode);
    }
    return _itemLines;
  }

  double get _linesTotal => invoiceTotal(_lines);

  int get _pointsCount {
    if (_kind != 'points') return 0;
    final rooms = widget.state.calcRooms
        .where((r) => _selectedRoomIds.contains(r.id))
        .toList();
    return grandPointsTotal(rooms);
  }

  int get _roomsCount => _kind == 'points'
      ? widget.state.calcRooms
          .where((r) => _selectedRoomIds.contains(r.id))
          .length
      : 0;

  void _syncAgreedDefault() {
    if (!_agreedEdited) {
      _agreedController.text = _linesTotal.toStringAsFixed(
          _linesTotal.truncateToDouble() == _linesTotal ? 0 : 2);
    }
    // الوصف الافتراضي يتحدّث مع البنود طالما المستخدم لم يعدّله بنفسه
    // (قبل الإصلاح كان يتثبّت على «0 غرفة، 0 نقطة» من الخطوة 0
    // لأنه كان يُكتب مرة واحدة فقط عندما يكون الحقل فارغاً).
    if (!_jobDescEdited) {
      _jobDescController.text = _kind == 'points'
          ? 'فاتورة نقاط — ${roomsPhrase(_roomsCount)}، ${pointsPhrase(_pointsCount)}'
          : 'فاتورة بنود — ${linesPhrase(_itemLines.length)}';
    }
  }

  Future<void> _createInvoice() async {
    final state = widget.state;
    final client = _clientId == null
        ? null
        : state.accountClients
            .where((c) => c.id == _clientId)
            .firstOrNull;
    if (client == null) {
      // تعديل 18/12/2026 (إصلاح عيب): كان بيرجع بصمت — الزر مبيعملش
      // أي حاجة ولا رسالة، فالمسار يبان مقفول. بقى بيقول السبب.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('اختار عميلاً أولاً أو أضف عميلاً جديداً')),
      );
      return;
    }
    // تعديل 19/12/2026 (عيب 1): السعر المتفق عليه بيتقري بالعربي والإنجليزي،
    // ومينفعش يبقى صفر والبنود ليها قيمة — ده كان بيخلي الفاتورة «مخلّصة»
    // والفلوس مش بتدخل رصيد العميل.
    final agreed = parseNumber(_agreedController.text) ?? _linesTotal;
    if (agreed <= 0 && _linesTotal > 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'السعر المتفق عليه لازم يكون أكبر من صفر — الإجمالي مش صفر')),
      );
      return;
    }
    if (_agreedEdited && (agreed - _linesTotal).abs() > 0.01) {
      final sure = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('السعر المتفق عليه مختلف عن البنود'),
          content: Text(
            'البنود بإجمالي ${formatMoney(_linesTotal, symbol: state.currencySymbol)}، '
            'وأنت كتبت ${formatMoney(agreed, symbol: state.currencySymbol)}.\n'
            'المتبقي على العميل هيتحسب على الرقم اللي كتبته.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('رجوع أعدّله'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('متأكد، كمّل'),
            ),
          ],
        ),
      );
      if (sure != true) return;
    }
    final desc = _jobDescController.text.trim().isEmpty
        ? 'فاتورة ${_kind == 'points' ? 'نقاط' : 'بنود'}'
        : _jobDescController.text.trim();
    final job = ClientJob(
      id: newCalcId('job'),
      clientId: client.id,
      description: desc,
      date: _invoiceDate,
      type: _jobType,
      agreedPrice: agreed,
      status: JobStatus.ongoing,
      linkedPoints: _pointsCount,
      linkedTotal: _linesTotal,
      linkedLines: List<InvoiceLine>.from(_lines),
      linkedAt: todayIso(),
    );
    state.addClientJob(job);
    final invoice = Invoice(
      id: newCalcId('inv'),
      clientId: client.id,
      jobId: job.id,
      date: _invoiceDate,
      kind: _kind,
      lines: List<InvoiceLine>.from(_lines),
      total: _linesTotal,
      createdAt: DateTime.now().toIso8601String(),
    );
    state.addInvoice(invoice);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => InvoiceDetailPage(state: state, invoice: invoice),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'فاتورة جديدة'),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              top: BorderSide(color: Theme.of(context).dividerColor),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // نص الإجمالي للعرض فقط — IgnorePointer حتى لا يمر hit-test
              // على فقرة عربية في الويب (نفس عطل محرك Flutter المذكور
              // تحت عند أزرار التالي/رجوع).
              IgnorePointer(
                child: Text(
                  // تعديل 18/12/2026 (إصلاح عيب): خطوة ١ مكانت
                  // بتعرض إجمالي ولا بنود قبل ما تختار حاجة — كانت
                  // بتقرا من حاسب الغرف فتظهر أرقام مالهاش معنى هنا.
                  // 19/12/2026 (عيب 2): النص كان بيفضل يقول «اختار العميل»
                  // حتى بعد ما يختاره. بقى بيوضّح الحالة الحقيقية.
                  _step == 0
                      ? (_clientId == null
                          ? 'اختار العميل، وبعدها الإجمالي هيظهر هنا'
                          : 'العميل متختار — دوس «التالي» عشان البنود')
                      : _kind == 'points'
                          ? 'إجمالي الشغل: ${formatMoney(_linesTotal, symbol: state.currencySymbol)} · '
                              'الغرف المختارة: $_roomsCount · النقاط: $_pointsCount'
                              '${_skippedInvoicedCount == 0 ? '' : ' · ${invoicedRoomsPhrase(_skippedInvoicedCount)} مش داخلة الحساب'}'
                          : 'إجمالي الشغل: ${formatMoney(_linesTotal, symbol: state.currencySymbol)} · البنود: ${_itemLines.length}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  if (_step > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _step--),
                        // نفس عطل محرك الويب المذكور تحت عند زرار «التالي»:
                        // نص الزرار ملفوف بـ IgnorePointer حتى لا يمر
                        // hit-test على الفقرة العربية نفسها.
                        child: const IgnorePointer(child: Text('رجوع')),
                      ),
                    ),
                  if (_step > 0) const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _step < 2
                          ? () {
                              // تعديل 18/12/2026 (إصلاح عيب): التحقق بقى
                              // على العميل المحلول من القائمة مش على المعرّف
                              // وحده — لو المعرّف قديم/العميل اتحذف بنعتبره
                              // غير مختار ونوضّح، فمفيش «العميل مختار والزر
                              // بيقول اختار عميل».
                              final selected = _clientId == null
                                  ? null
                                  : widget.state.accountClients
                                      .where((c) => c.id == _clientId)
                                      .firstOrNull;
                              if (_step == 0 && selected == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'اختار عميلاً أولاً أو أضف عميلاً جديداً')),
                                );
                                return;
                              }
                              if (_step == 1 && _lines.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'أضف بنداً واحداً على الأقل')),
                                );
                                return;
                              }
                              // تعديل 19/12/2026 (عيب 1): السعر المتفق
                              // عليه كان بيتظبط على الإجمالي قبل ما البنود
                              // تتكتب، فيفضل صفر. بنزامنه كل ما ننتقل خطوة
                              // (وطالما المستخدم ما عدّلوش بنفسه).
                              setState(() {
                                _step++;
                                _syncAgreedDefault();
                              });
                            }
                          : _createInvoice,
                      // عطل محرك Flutter للويب (HTML renderer) — لا تلمس:
                      // النقر على نص عربي داخل الزرار بيوقّع hit-test النص
                      // في المحرك (layout_fragmenter.dart:
                      // ‏_getClosestCharacterInRange — clamp بمدى معكوس
                      // لفقرة RTL) فيرمي «Invalid argument: 297.2...»
                      // والضغطة بتضيع من غير أي رسالة ولا انتقال للخطوة
                      // التالية. لفّ النص بـ IgnorePointer بيمنع الـ hit-test
                      // على الفقرة نفسها، والزرار نفسه لسه بيستقبل الضغطة
                      // عادي (الـ InkWell فوق النص في الشجرة) — فالزرار
                      // بيشتغل في كل الخطوات الثلاث.
                      child: IgnorePointer(
                        child: Text(
                            _step < 2 ? 'التالي' : 'إنشاء الفاتورة'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          SegmentedButton<String>(
            segments: const <ButtonSegment<String>>[
              ButtonSegment<String>(
                value: 'points',
                icon: Icon(Icons.calculate),
                label: Text('بالنقاط'),
              ),
              ButtonSegment<String>(
                value: 'items',
                icon: Icon(Icons.list_alt),
                label: Text('بنود منفصلة'),
              ),
            ],
            selected: <String>{_kind},
            onSelectionChanged: (selection) =>
                setState(() => _kind = selection.first),
          ),
          const SizedBox(height: 16),
          _stepIndicator(),
          const SizedBox(height: 16),
          if (_step == 0) _clientStep(),
          if (_step == 1) _linesStep(),
          if (_step == 2) _accountStep(),
        ],
      ),
    );
  }

  Widget _stepIndicator() {
    const titles = <String>['العميل', 'البنود', 'الحساب'];
    return Row(
      children: List<Widget>.generate(3, (i) {
        final active = i == _step;
        final done = i < _step;
        return Expanded(
          child: Row(
            children: <Widget>[
              CircleAvatar(
                radius: 14,
                backgroundColor: active || done
                    ? AppColors.primary
                    : Theme.of(context).disabledColor,
                child: Text(
                  '${i + 1}',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 12),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  titles[i],
                  style: TextStyle(
                    fontWeight: active ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _clientStep() {
    final state = widget.state;
    final selectedClient = _clientId == null
        ? null
        : state.accountClients
            .where((c) => c.id == _clientId)
            .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text('1 — العميل',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        if (selectedClient == null) ...<Widget>[
          TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              labelText: 'ابحث عن عميل بالاسم أو التليفون',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          ...filterClients(
            state.accountClients,
            state.accountJobs,
            state.accountPayments,
            query: _searchController.text,
            materials: state.materialsLists,
          ).map((client) => Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primary,
                    child: Text(
                      client.name.isEmpty ? '؟' : client.name[0],
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(client.name),
                  subtitle: Text(
                      '${client.phone.isEmpty ? 'بلا تليفون' : client.phone}'
                      '${client.address.isEmpty ? '' : ' — ${client.address}'}'),
                  onTap: () => setState(() => _clientId = client.id),
                ),
              )),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                final created =
                    await showNewClientDialog(context, state);
                if (created != null) {
                  setState(() => _clientId = created.id);
                }
              },
              icon: const Icon(Icons.person_add),
              label: const IgnorePointer(child: Text('عميل جديد')),
            ),
          ),
        ] else ...<Widget>[
          Card(
            color: AppColors.infoBg(context),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.primary,
                child: Text(
                  selectedClient.name.isEmpty
                      ? '؟'
                      : selectedClient.name[0],
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              title: Text(selectedClient.name),
              subtitle: Text(
                  '${selectedClient.phone.isEmpty ? 'بلا تليفون' : selectedClient.phone}'
                  '${selectedClient.address.isEmpty ? '' : ' — ${selectedClient.address}'}'),
              trailing: TextButton(
                onPressed: () => setState(() => _clientId = null),
                child: const Text('تغيير'),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Theme.of(context).dividerColor),
          ),
          leading: const Icon(Icons.calendar_today),
          title: Text('تاريخ الفاتورة: ${formatDateIso(_invoiceDate)}'),
          trailing: const Icon(Icons.edit, size: 18),
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: DateTime.tryParse(_invoiceDate) ?? DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime(2035),
            );
            if (picked != null) {
              setState(() {
                _invoiceDate =
                    '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
              });
            }
          },
        ),
      ],
    );
  }

  /// أسماء الغرف اللي اتفحصت فعلاً في فواتير محفوظة (19/12/2026).
  /// بتتعرض في الشاشة بعلامة «متفوتَرة» وما بتتحسبش غير لو المستخدم
  /// علّم عليها بنفسه.
  /// عدد الغرف المتفوتَرة اللي المستخدم لسه ما علّمش عليها.
  int get _skippedInvoicedCount {
    if (_kind != 'points') return 0;
    final names = _invoicedRoomNames;
    return widget.state.calcRooms
        .where((r) =>
            names.contains(r.name.trim()) &&
            !_selectedRoomIds.contains(r.id))
        .length;
  }

  Set<String> get _invoicedRoomNames {
    final names = <String>{};
    for (final inv in widget.state.invoices) {
      for (final line in inv.lines) {
        if (line.group.trim().isNotEmpty) names.add(line.group.trim());
      }
    }
    return names;
  }

  Widget _linesStep() {
    final state = widget.state;
    if (_kind == 'points') {
      final rooms = state.calcRooms;
      final invoicedNames = _invoicedRoomNames;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('2 — الغرف والنقاط',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
            'من حاسب الغرف — النظام الحالي: ${state.calcMode.title}. '
            'علّم على الغرف الداخلة في هذه الفاتورة.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          if (rooms.isEmpty)
            const Card(
              child: ListTile(
                title: Text(
                    'لسه مفيش غرف في حاسب الغرف — أضف غرفاً ونقاطاً من هناك أولاً'),
              ),
            ),
          ...rooms.map((room) {
            final selected = _selectedRoomIds.contains(room.id);
            final invoiced = invoicedNames.contains(room.name.trim());
            return CheckboxListTile(
              value: selected,
              title: Row(
                children: <Widget>[
                  Flexible(child: Text(room.name)),
                  if (invoiced) ...<Widget>[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.amber.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'متفوتَرة',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              subtitle: Text(
                  'إجمالي الغرفة: ${formatMoney(roomTotal(room, state.calcItems, state.calcMode), symbol: state.currencySymbol)} — ${pointsPhrase(room.counts.values.fold<int>(0, (a, b) => a + b))}'
                  '${invoiced ? ' · متفوترة قبل كده — هتتحسب بس لو علّمت عليها' : ''}'),
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    _selectedRoomIds.add(room.id);
                  } else {
                    _selectedRoomIds.remove(room.id);
                  }
                });
              },
            );
          }),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: const BrandAppBar(showBack: true, title: 'حاسب الغرف'),
                    body: RoomCalculatorPage(state: state),
                  ),
                ),
              ).then((_) {
                if (!mounted) return;
                // مفيش تعليم تلقائي لأي غرفة جديدة — المستخدم هو اللي يختار.
                setState(() {});
                _syncAgreedDefault();
              }),
              icon: const Icon(Icons.home_work),
              label: const IgnorePointer(child: Text('فتح حاسب الغرف للتعديل')),
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text('2 — البنود المنفصلة',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text(
            'بنود مستقلة — مثلاً «تقفيل لوحة» كبند واحد بسعره.'),
        const SizedBox(height: 12),
        ..._itemLines.asMap().entries.map((entry) {
          final index = entry.key;
          final line = entry.value;
          return Card(
            key: ValueKey<String>(_itemKeys[index]),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextFormField(
                          initialValue: line.label,
                          decoration: const InputDecoration(
                            labelText: 'اسم البند',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            // تعديل 19/12/2026 (عيب 2): بنقرا القيم
                            // الحالية من القائمة نفسها، مش من نسخة البناء
                            // القديمة — عشان الاسم ما يتمسحش لما تعدّل
                            // العدد أو السعر بعده.
                            _itemLines[index] = InvoiceLine(
                              group: '',
                              label: value,
                              qty: _itemLines[index].qty,
                              unitPrice: _itemLines[index].unitPrice,
                            );
                            setState(() {});
                          },
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: AppColors.danger),
                        onPressed: () => setState(() {
                          _itemLines.removeAt(index);
                          _itemKeys.removeAt(index);
                          _syncAgreedDefault();
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextFormField(
                          initialValue:
                              line.qty == 0 ? '' : '${line.qty}',
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'العدد',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            final qty = parseNumber(value)?.round() ?? 0;
                            _itemLines[index] = InvoiceLine(
                              group: '',
                              label: _itemLines[index].label,
                              qty: qty,
                              unitPrice: _itemLines[index].unitPrice,
                            );
                            setState(() {});
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          initialValue: line.unitPrice == 0
                              ? ''
                              : line.unitPrice.toStringAsFixed(
                                  line.unitPrice.truncateToDouble() ==
                                          line.unitPrice
                                      ? 0
                                      : 2),
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText:
                                'سعر الوحدة (${state.currencySymbol})',
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: (value) {
                            final price = parseNumber(value) ?? 0;
                            _itemLines[index] = InvoiceLine(
                              group: '',
                              label: _itemLines[index].label,
                              qty: _itemLines[index].qty,
                              unitPrice: price,
                            );
                            setState(() {});
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'إجمالي البند: ${formatMoney(line.total, symbol: state.currencySymbol)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            // تعديل 19/12/2026 (عيب 2 — سبب إضافي): إضافة بند كانت
            // بتضيف السطر من غير ما تضيف مفتاحه في _itemKeys، فالبناء
            // بيرمي RangeError عند أول بند.
            onPressed: () => setState(() {
                  _itemLines.add(InvoiceLine(
                    group: '',
                    label: '',
                    qty: 1,
                    unitPrice: 0,
                  ));
                  _itemKeys.add(newCalcId('line'));
                }),
            icon: const Icon(Icons.add),
            label: const IgnorePointer(child: Text('إضافة بند')),
          ),
        ),
      ],
    );
  }

  Widget _accountStep() {
    final state = widget.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text('3 — الحساب',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'إجمالي البنود: ${formatMoney(_linesTotal, symbol: state.currencySymbol)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
                if (_kind == 'points')
                  Text(
                      'الغرف: $_roomsCount · النقاط: $_pointsCount · النظام: ${state.calcMode.title}'),
                if (_kind == 'items')
                  Text('عدد البنود: ${_itemLines.length}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _agreedController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'السعر المتفق عليه (${state.currencySymbol})',
            border: const OutlineInputBorder(),
          ),
          onChanged: (_) => _agreedEdited = true,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _jobDescController,
          decoration: const InputDecoration(
            labelText: 'وصف الشغلانة',
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => _jobDescEdited = true,
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<JobType>(
          value: _jobType,
          decoration: const InputDecoration(
            labelText: 'نوع الشغلانة',
            border: OutlineInputBorder(),
          ),
          items: JobType.values
              .map((t) => DropdownMenuItem<JobType>(
                    value: t,
                    child: Text(t.title),
                  ))
              .toList(),
          onChanged: (value) =>
              setState(() => _jobType = value ?? JobType.finishing),
        ),
        const SizedBox(height: 8),
        const Text(
          'سيتم إنشاء الفاتورة مع شغلانة مربوطة بنفس السعر المتفق عليه، '
          'وتظهر في نوتة العميل وفي التقارير.',
        ),
      ],
    );
  }
}
