// ══ client_detail_page.dart — تفصيل عميل ══
// بيعمل إيه: بيانات العميل وشغلاناته ودفعاته واتفاقاته وكشوف خاماته، وكشف حساب PDF/واتساب، وسجل التغييرات، وحذف العميل بتأكيدين.
// أهم اللي جواه: ClientDetailPage و_ClientDetailPageState.
// تعدّل إيه فين: أقسام صفحة العميل وترتيبها أو بيانات الكارت: من هنا؛ كشف الحساب نفسه في invoice_pdf.dart.
// بيعتمد على: accounts.dart وcalculator.dart وinvoice_pdf وmaterials_page وpayment_sheet.

// client_detail_page.dart — تفصيل عميل: بياناته، شغلاناته
// (جاري/مكتمل) مع ربط تقدير الحاسب، دفعاته، اتفاقاته المؤرخة،
// كشوف خاماته، كشف حساب PDF/واتساب، سجل التغييرات، وحذف
// العميل بتأكيدين وكتابة «حذف» (ينتقل للأرشيف 30 يوماً).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/accounts.dart';
import '../../core/calculator.dart';
import 'accounts_common.dart';
import 'invoice_pdf.dart';
import 'materials_page.dart';
import 'payment_sheet.dart';
import '../../app/ui.dart';
import '../../core/counts.dart';

/// تفصيل عميل.
class ClientDetailPage extends StatefulWidget {
  const ClientDetailPage({
    super.key,
    required this.state,
    required this.client,
  });
  final AppState state;
  final AccountClient client;

  @override
  State<ClientDetailPage> createState() => _ClientDetailPageState();
}

class _ClientDetailPageState extends State<ClientDetailPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _notesController;
  bool _busy = false;

  /// كنترولرز الحوارات (شغلانة/اتفاق). بتتعمل هنا وبتتكنسل في dispose
  /// بتاع الصفحة — مش بعد await showDialog، لأن الحوار لسه بيتقفل
  /// بأنيميشن والحقول لسه مربوطة بيها (كانت بتوقع used after disposed).
  final List<TextEditingController> _dialogControllers =
      <TextEditingController>[];

  TextEditingController _own(TextEditingController controller) {
    _dialogControllers.add(controller);
    return controller;
  }

  @override
  void initState() {
    super.initState();
    final c = widget.client;
    _nameController = TextEditingController(text: c.name);
    _phoneController = TextEditingController(text: c.phone);
    _addressController = TextEditingController(text: c.address);
    _notesController = TextEditingController(text: c.notes);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    for (final c in _dialogControllers) {
      c.dispose();
    }
    super.dispose();
  }

  AccountClient get _client {
    // أحدث نسخة من الحالة (قد تتغير بعد عمليات أخرى).
    return widget.state.accountClients
            .where((c) => c.id == widget.client.id)
            .firstOrNull ??
        widget.client;
  }

  void _saveClientFields() {
    final client = _client;
    client.name = _nameController.text.trim();
    client.phone = _phoneController.text.trim();
    client.address = _addressController.text.trim();
    client.notes = _notesController.text.trim();
    client.updatedAt = todayIso();
    widget.state.updateAccountClient(client);
  }

  Uint8List? get _logoBytes => logoBytesFromBase64(
      widget.state.invoiceLogoBase64, widget.state.showLogoOnInvoice);

  Future<void> _shareClientStatement() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final state = widget.state;
      final client = _client;
      final bytes = await buildClientInvoicePdf(
        electricianName: state.professionalName,
        client: client,
        jobs: state.jobsForClient(client.id),
        payments: state.paymentsForClient(client.id),
        materials: state.materialsLists,
        invoiceTitle: state.invoiceTitle,
        currencySymbol: state.currencySymbol,
        logoBytes: _logoBytes,
      );
      final shared = await shareInvoicePdf(
          bytes, invoiceFileName(client.name, todayIso()));
      if (!shared && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('تعذّرت مشاركة الـ PDF — جرّب الطباعة')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareClientWhatsApp() async {
    final state = widget.state;
    final client = _client;
    final text = buildClientInvoiceText(
      electricianName: state.professionalName,
      client: client,
      jobs: state.jobsForClient(client.id),
      payments: state.paymentsForClient(client.id),
      materials: state.materialsLists,
      currencySymbol: state.currencySymbol,
    );
    final messenger = ScaffoldMessenger.of(context);
    final opened = await openWhatsAppInvoice(text);
    if (!mounted) return;
    if (!opened) {
      await Clipboard.setData(ClipboardData(text: text));
      messenger.showSnackBar(
        const SnackBar(
            content: Text('واتساب مش متاح هنا — نص الكشف اتنسخ')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final client = _client;
    final jobs = state.jobsForClient(client.id);
    final payments = state.paymentsForClient(client.id);
    final agreed = agreedTotalFor(jobs) +
        materialsTotalFor(client.id, state.materialsLists);
    final collected = paidTotalFor(payments);
    final remaining = remainingFor(agreed, collected);
    // الزيادة المدفوعة فوق المتفق عليه (كانت بتختفي لأن المتبقي
    // بيتقص عند صفر).
    final overpaid = overpaidFor(agreed, collected);
    final materials = state.materialsLists
        .where((m) => m.clientId == client.id)
        .toList();
    final log = state.logForClient(client.id);
    return Scaffold(
      appBar: BrandAppBar(showBack: true, title: client.name),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          // بيانات العميل
          const Text('بيانات العميل',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'اسم العميل',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _saveClientFields(),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'التليفون',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _saveClientFields(),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _addressController,
            decoration: const InputDecoration(
              labelText: 'العنوان',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _saveClientFields(),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _notesController,
            decoration: const InputDecoration(
              labelText: 'ملاحظات',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
            onChanged: (_) => _saveClientFields(),
          ),
          const SizedBox(height: 16),
          // الحسابات
          Card(
            color: AppColors.primary,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'المتفق عليه: ${formatMoney(agreed, symbol: state.currencySymbol)}',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'المستلم: ${formatMoney(collected, symbol: state.currencySymbol)}',
                    style: const TextStyle(color: Colors.white),
                  ),
                  Text(
                    'المتبقي: ${formatMoney(remaining, symbol: state.currencySymbol)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                  if (overpaid > 0)
                    Text(
                      'مدفوع زيادة: ${formatMoney(overpaid, symbol: state.currencySymbol)}',
                      style: const TextStyle(color: Colors.white),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _shareClientStatement,
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('كشف حساب PDF'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _shareClientWhatsApp,
                  icon: const Icon(Icons.chat),
                  label: const Text('كشف واتساب'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // الشغلانات
          Row(
            children: <Widget>[
              const Expanded(
                child: Text('الشغلانات',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              TextButton.icon(
                onPressed: () async {
                  await _editJobDialog(null);
                  setState(() {});
                },
                icon: const Icon(Icons.add),
                label: const Text('شغلانة جديدة'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (jobs.isEmpty)
            const Card(
              child: ListTile(
                title: Text('لا توجد شغلانات بعد'),
              ),
            ),
          ...jobs.map((job) => _jobCard(job, payments)),
          const SizedBox(height: 20),
          // الدفعات
          Row(
            children: <Widget>[
              const Expanded(
                child: Text('الدفعات',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              TextButton.icon(
                onPressed: () async {
                  await showRecordPaymentSheet(context, state,
                      preselectedClientId: client.id);
                  setState(() {});
                },
                icon: const Icon(Icons.add),
                label: const Text('تسجيل دفعة'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (payments.isEmpty)
            const Card(
              child: ListTile(
                title: Text('لا توجد دفعات مستلمة بعد'),
              ),
            ),
          ...payments.map((payment) => Card(
                child: ListTile(
                  leading: Icon(
                    payment.method == PaymentMethod.cash
                        ? Icons.money
                        : Icons.account_balance,
                    color: AppColors.success,
                  ),
                  title: Text(formatMoney(payment.amount,
                      symbol: state.currencySymbol)),
                  subtitle: Text(
                      '${formatDateIso(payment.date)} — ${payment.method.title}'
                      '${payment.note.isNotEmpty ? ' — ${payment.note}' : ''}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: AppColors.danger),
                    tooltip: 'حذف الدفعة',
                    onPressed: () async {
                      final confirmed = await confirmSimple(
                        context,
                        'حذف الدفعة؟',
                        'سيتم حذف دفعة ${formatMoney(payment.amount, symbol: state.currencySymbol)} بتاريخ ${formatDateIso(payment.date)}. يُسجَّل الحذف في سجل التغييرات.',
                        confirmLabel: 'حذف',
                      );
                      if (confirmed) {
                        state.deleteAccountPayment(payment.id);
                        setState(() {});
                      }
                    },
                  ),
                ),
              )),
          const SizedBox(height: 20),
          // الاتفاقات
          Row(
            children: <Widget>[
              const Expanded(
                child: Text('الاتفاقات',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              TextButton.icon(
                onPressed: () async {
                  await _addAgreementDialog();
                  setState(() {});
                },
                icon: const Icon(Icons.add),
                label: const Text('اتفاق جديد'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (client.agreements.isEmpty)
            const Card(
              child: ListTile(
                title: Text('لا توجد اتفاقات مؤرخة بعد'),
              ),
            ),
          ...client.agreements.map((agreement) => Card(
                child: ListTile(
                  leading: const Icon(Icons.handshake,
                      color: AppColors.primary),
                  title: Text(agreement.text),
                  subtitle: Text(formatDateIso(agreement.date)),
                ),
              )),
          const SizedBox(height: 20),
          // كشوف الخامات
          if (materials.isNotEmpty) ...<Widget>[
            const Text('كشوف الخامات',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...materials.map((list) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.inventory_2,
                        color: AppColors.primary),
                    title: Text(
                        '${list.modeTitle} — ${formatDateIso(list.date)}'),
                    subtitle: Text(itemsPhrase(list.items.length)),
                    trailing: list.isSupplier
                        ? Text(
                            formatMoney(list.total,
                                symbol: state.currencySymbol),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold),
                          )
                        : const Text('بلا أسعار'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            MaterialsPage(state: state, existing: list),
                      ),
                    ),
                  ),
                )),
            const SizedBox(height: 20),
          ],
          // سجل التغييرات
          const Text('سجل التغييرات',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (log.isEmpty)
            const Card(
              child: ListTile(
                title: Text('لا توجد تغييرات مسجلة بعد'),
              ),
            ),
          ...log.take(20).map((entry) => Card(
                child: ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(entry.summary),
                  subtitle: Text(entry.dateTime),
                ),
              )),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger),
              onPressed: () async {
                final navigator = Navigator.of(context);
                final confirmed = await confirmDeleteWithTyping(
                  context,
                  title: 'حذف العميل «${client.name}»؟',
                  message:
                      'سيتم نقل العميل مع كل شغلاناته ودفعاته واتفاقاته إلى أرشيف المحذوفات (قابل للاستعادة 30 يوماً).',
                );
                if (confirmed && mounted) {
                  state.deleteAccountClient(client.id);
                  navigator.pop();
                }
              },
              icon: const Icon(Icons.delete_forever),
              label: const Text('حذف العميل'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _jobCard(ClientJob job, List<AccountPayment> payments) {
    final state = widget.state;
    final received = jobReceived(job.id, payments);
    final remaining = jobRemaining(job, payments);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(job.description,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                Chip(
                  label: Text(job.status.title),
                  backgroundColor: job.status == JobStatus.done
                      ? AppColors.successBg(context)
                      : AppColors.warningBg(context),
                ),
              ],
            ),
            Text(
                '${job.type.title} — ${formatDateIso(job.date)}'),
            Text(
              'متفق ${formatMoney(job.agreedPrice, symbol: state.currencySymbol)} · مستلم ${formatMoney(received, symbol: state.currencySymbol)} · متبقٍّ ${formatMoney(remaining, symbol: state.currencySymbol)}',
            ),
            if (job.linkedPoints > 0)
              Text(
                  'مربوط بتقدير الحاسب: ${pointsPhrase(job.linkedPoints)} — ${formatMoney(job.linkedTotal, symbol: state.currencySymbol)}'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: () async {
                    await _editJobDialog(job);
                    setState(() {});
                  },
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text('تعديل'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final grand = grandTotal(state.calcRooms,
                        state.calcItems, state.calcMode);
                    final points = grandPointsTotal(state.calcRooms);
                    if (points == 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                'حاسب الغرف فارغ — أضف غرفاً ونقاطاً أولاً')),
                      );
                      return;
                    }
                    state.linkJobToCalculator(
                      job.id,
                      points,
                      grand,
                      invoiceLines(state.calcItems, state.calcRooms,
                          state.calcMode),
                    );
                    setState(() {});
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(
                                'تم ربط الشغلانة بتقدير الحاسب: ${pointsPhrase(points)} — ${formatMoney(grand, symbol: state.currencySymbol)}')),
                      );
                    }
                  },
                  icon: const Icon(Icons.link, size: 18),
                  label: const Text('ربط تقدير الحاسب'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final bytes = await buildJobInvoicePdf(
                      electricianName: state.professionalName,
                      client: _client,
                      job: job,
                      payments: state.accountPayments,
                      invoiceTitle: state.invoiceTitle,
                      currencySymbol: state.currencySymbol,
                      logoBytes: _logoBytes,
                    );
                    final shared = await shareInvoicePdf(bytes,
                        invoiceFileName(_client.name, job.date));
                    if (!shared && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                'تعذّرت مشاركة الـ PDF — جرّب الطباعة')),
                      );
                    }
                  },
                  icon: const Icon(Icons.picture_as_pdf, size: 18),
                  label: const Text('فاتورة PDF'),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final text = buildJobInvoiceText(
                      electricianName: state.professionalName,
                      client: _client,
                      job: job,
                      payments: state.accountPayments,
                      currencySymbol: state.currencySymbol,
                    );
                    final messenger = ScaffoldMessenger.of(context);
                    final opened = await openWhatsAppInvoice(text);
                    if (!mounted) return;
                    if (!opened) {
                      await Clipboard.setData(ClipboardData(text: text));
                      messenger.showSnackBar(
                        const SnackBar(
                            content: Text(
                                'واتساب مش متاح هنا — نص الفاتورة اتنسخ')),
                      );
                    }
                  },
                  icon: const Icon(Icons.chat, size: 18),
                  label: const Text('واتساب'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger),
                  onPressed: () async {
                    final confirmed = await confirmSimple(
                      context,
                      'حذف الشغلانة؟',
                      'سيتم نقل الشغلانة «${job.description}» إلى أرشيف المحذوفات (قابلة للاستعادة 30 يوماً). الدفعات اللي كانت متسجلة على الشغلانة دي هتفضل محسوبة على العميل.',
                      confirmLabel: 'حذف',
                    );
                    if (confirmed) {
                      state.deleteClientJob(job.id);
                      setState(() {});
                    }
                  },
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('حذف'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editJobDialog(ClientJob? existing) async {
    final state = widget.state;
    final descController =
        _own(TextEditingController(text: existing?.description ?? ''));
    final priceController = _own(TextEditingController(
        text: existing == null
            ? ''
            : existing.agreedPrice.toStringAsFixed(
                existing.agreedPrice.truncateToDouble() ==
                        existing.agreedPrice
                    ? 0
                    : 2)));
    var date = existing?.date ?? todayIso();
    var type = existing?.type ?? JobType.finishing;
    var status = existing?.status ?? JobStatus.ongoing;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'شغلانة جديدة' : 'تعديل شغلانة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'وصف الشغل (مطلوب)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today),
                  title: Text('التاريخ: ${formatDateIso(date)}'),
                  trailing: const Icon(Icons.edit, size: 18),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.tryParse(date) ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setDialogState(() {
                        date =
                            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                      });
                    }
                  },
                ),
                DropdownButtonFormField<JobType>(
                  value: type,
                  decoration: const InputDecoration(
                    labelText: 'النوع',
                    border: OutlineInputBorder(),
                  ),
                  items: JobType.values
                      .map((t) => DropdownMenuItem<JobType>(
                            value: t,
                            child: Text(t.title),
                          ))
                      .toList(),
                  onChanged: (value) =>
                      setDialogState(() => type = value ?? type),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'السعر المتفق عليه (${state.currencySymbol})',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<JobStatus>(
                  value: status,
                  decoration: const InputDecoration(
                    labelText: 'الحالة',
                    border: OutlineInputBorder(),
                  ),
                  items: JobStatus.values
                      .map((s) => DropdownMenuItem<JobStatus>(
                            value: s,
                            child: Text(s.title),
                          ))
                      .toList(),
                  onChanged: (value) =>
                      setDialogState(() => status = value ?? status),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    final desc = descController.text.trim();
    final price = double.tryParse(priceController.text) ?? 0;
    if (desc.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اكتب وصف الشغلانة')),
        );
      }
      return;
    }
    if (existing == null) {
      state.addClientJob(ClientJob(
        id: newCalcId('job'),
        clientId: _client.id,
        description: desc,
        date: date,
        type: type,
        agreedPrice: price,
        status: status,
      ));
    } else {
      final oldPrice = existing.agreedPrice;
      existing.description = desc;
      existing.date = date;
      existing.type = type;
      existing.agreedPrice = price;
      existing.status = status;
      state.updateClientJob(
        existing,
        changeSummary: oldPrice != price
            ? 'تعديل سعر شغلانة «$desc»: من ${formatMoney(oldPrice, symbol: state.currencySymbol)} إلى ${formatMoney(price, symbol: state.currencySymbol)}'
            : 'تعديل شغلانة «$desc»',
      );
    }
  }

  Future<void> _addAgreementDialog() async {
    final textController = _own(TextEditingController());
    var date = todayIso();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('اتفاق جديد'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today),
                title: Text('التاريخ: ${formatDateIso(date)}'),
                trailing: const Icon(Icons.edit, size: 18),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.tryParse(date) ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) {
                    setDialogState(() {
                      date =
                          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                    });
                  }
                },
              ),
              TextField(
                controller: textController,
                decoration: const InputDecoration(
                  labelText: 'نص الاتفاق',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    final text = textController.text.trim();
    if (saved == true && text.isNotEmpty) {
      widget.state.addClientAgreement(
        _client.id,
        Agreement(date: date, text: text),
      );
    }
  }
}
