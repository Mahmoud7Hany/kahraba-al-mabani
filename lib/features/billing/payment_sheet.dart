// ══ payment_sheet.dart — تسجيل دفعة وعميل جديد ══
// بيعمل إيه: قائمة سفلية لتسجيل دفعة (اختيار العميل مع بحث، المبلغ، التاريخ، الشغلانة) وحوار عميل جديد.
// أهم اللي جواه: showRecordPaymentSheet وshowNewClientDialog و_RecordPaymentSheetState.
// تعدّل إيه فين: حقول الدفعة أو ترتيبها: من هنا؛ التخزين في app_state وaccounts.dart.
// بيعتمد على: app_state وaccounts.dart وcalculator.dart.

// تعديل 18/12/2026 (إصلاح عيب): ليبل «على أي شغلانة؟» بقى فوق القائمة
// المنسدلة بدل ما يطفو على حدّها ويتقاطع معه في RTL.
// payment_sheet.dart — تسجيل دفعة (قائمة سفلية) + عميل جديد.
// تسجيل الدفعة: اختيار العميل مع بحث، ثم المبلغ والتاريخ
// وطريقة الدفع وملاحظة. عميل جديد: اسم وتليفون وعنوان وملاحظات.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/accounts.dart';
import '../../core/calculator.dart';

/// يفتح ورقة تسجيل دفعة سفلية. يرجع true لو سُجّلت دفعة.
Future<bool> showRecordPaymentSheet(
  BuildContext context,
  AppState state, {
  String? preselectedClientId,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: _RecordPaymentSheet(
        state: state,
        preselectedClientId: preselectedClientId,
      ),
    ),
  );
  return result == true;
}

class _RecordPaymentSheet extends StatefulWidget {
  const _RecordPaymentSheet({
    required this.state,
    this.preselectedClientId,
  });
  final AppState state;
  final String? preselectedClientId;

  @override
  State<_RecordPaymentSheet> createState() => _RecordPaymentSheetState();
}

class _RecordPaymentSheetState extends State<_RecordPaymentSheet> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  String? _clientId;
  String? _jobId;
  PaymentMethod _method = PaymentMethod.cash;
  String _date = todayIso();

  @override
  void initState() {
    super.initState();
    _clientId = widget.preselectedClientId;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final clients = state.accountClients;
    final selectedClient = _clientId == null
        ? null
        : clients.where((c) => c.id == _clientId).firstOrNull;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: ListView(
            controller: scrollController,
            children: <Widget>[
              const Text(
                'تسجيل دفعة',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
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
                  clients,
                  state.accountJobs,
                  state.accountPayments,
                  query: _searchController.text,
                  materials: state.materialsLists,
                ).map((client) {
                  final jobs = state.jobsForClient(client.id);
                  final payments = state.paymentsForClient(client.id);
                  final remaining = clientRemaining(
                    jobs,
                    payments,
                    materials: state.materialsLists,
                    clientId: client.id,
                  );
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primary,
                        child: Text(
                          client.name.isEmpty ? '؟' : client.name[0],
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      title: Text(client.name),
                      subtitle: Text(client.phone.isEmpty
                          ? 'بلا تليفون'
                          : client.phone),
                      trailing: Text(
                        'متبقٍّ ${formatMoney(remaining, symbol: state.currencySymbol)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onTap: () => setState(() => _clientId = client.id),
                    ),
                  );
                }),
                if (clients.isEmpty)
                  const Card(
                    child: ListTile(
                      title: Text('لا يوجد عملاء بعد — أضف عميلاً جديداً أولاً'),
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
                    subtitle: Text(selectedClient.phone.isEmpty
                        ? 'بلا تليفون'
                        : selectedClient.phone),
                    trailing: TextButton(
                      onPressed: () => setState(() {
                        _clientId = null;
                        _jobId = null;
                      }),
                      child: const Text('تغيير'),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'المبلغ (${state.currencySymbol})',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                // تعديل 18/12/2026 (إصلاح عيب): الليبل فوق القائمة بدل
                // ما يطفو على حدّها ويتقاطع معه في RTL.
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: Text('على أي شغلانة؟'),
                  ),
                ),
                DropdownButtonFormField<String?>(
                  value: _jobId,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  items: <DropdownMenuItem<String?>>[
                    const DropdownMenuItem<String?>(
                      child: Text('دفعة عامة على حساب العميل'),
                    ),
                    ...state
                        .jobsForClient(selectedClient.id)
                        .map((job) => DropdownMenuItem<String?>(
                              value: job.id,
                              child: Text(
                                  '${job.description} — متبقٍّ ${formatMoney(jobRemaining(job, state.paymentsForClient(selectedClient.id)), symbol: state.currencySymbol)}'),
                            )),
                  ],
                  onChanged: (value) => setState(() => _jobId = value),
                ),
                const SizedBox(height: 8),
                SegmentedButton<PaymentMethod>(
                  segments: const <ButtonSegment<PaymentMethod>>[
                    ButtonSegment<PaymentMethod>(
                      value: PaymentMethod.cash,
                      icon: Icon(Icons.money),
                      label: Text('نقدي'),
                    ),
                    ButtonSegment<PaymentMethod>(
                      value: PaymentMethod.transfer,
                      icon: Icon(Icons.account_balance),
                      label: Text('تحويل'),
                    ),
                  ],
                  selected: <PaymentMethod>{_method},
                  onSelectionChanged: (selection) =>
                      setState(() => _method = selection.first),
                ),
                const SizedBox(height: 8),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                  leading: const Icon(Icons.calendar_today),
                  title: Text('التاريخ: ${formatDateIso(_date)}'),
                  trailing: const Icon(Icons.edit, size: 18),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.tryParse(_date) ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setState(() {
                        _date =
                            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                      });
                    }
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _noteController,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظة (اختياري)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final amount =
                          double.tryParse(_amountController.text);
                      if (amount == null || amount <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('اكتب مبلغاً صحيحاً أكبر من صفر')),
                        );
                        return;
                      }
                      state.addAccountPayment(AccountPayment(
                        id: newCalcId('pay'),
                        clientId: selectedClient.id,
                        jobId: _jobId,
                        date: _date,
                        amount: amount,
                        method: _method,
                        note: _noteController.text.trim(),
                      ));
                      Navigator.of(context).pop(true);
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('تسجيل الدفعة'),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// حوار عميل جديد: اسم وتليفون وعنوان وملاحظات، حفظ وإلغاء.
/// يرجع العميل المنشأ أو null لو أُلغي.
Future<AccountClient?> showNewClientDialog(
  BuildContext context,
  AppState state,
) {
  return showDialog<AccountClient>(
    context: context,
    builder: (context) => _NewClientDialog(state: state),
  );
}

/// حوار «عميل جديد» — الكنترولرز مملوكة للـ State نفسه وتتكنسل في
/// dispose بتاعه (بعد ما الحوار يتشال تماماً من الشجرة).
/// ممنوع ترجعها متغيرات محلية في showNewClientDialog وتتكنسل بعد
/// await showDialog — الحوار لسه بيتحرك (exit animation) والحقول لسه
/// مmounted فأي rebuild وقتها (مثلاً فقدان الفوكس) بيقرأ كنترولر
/// متكنسل وبيطلع شاشة خطأ حمرا والحوار بيتعلق مفتوح.
class _NewClientDialog extends StatefulWidget {
  const _NewClientDialog({required this.state});

  final AppState state;

  @override
  State<_NewClientDialog> createState() => _NewClientDialogState();
}

class _NewClientDialogState extends State<_NewClientDialog> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('عميل جديد'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'اسم العميل (مطلوب)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'التليفون',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _addressController,
              decoration: const InputDecoration(
                labelText: 'العنوان',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'ملاحظات',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          onPressed: () {
            final name = _nameController.text.trim();
            if (name.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('اكتب اسم العميل')),
              );
              return;
            }
            final client = AccountClient(
              id: newCalcId('client'),
              name: name,
              phone: _phoneController.text.trim(),
              address: _addressController.text.trim(),
              notes: _notesController.text.trim(),
              createdAt: todayIso(),
              updatedAt: todayIso(),
            );
            widget.state.addAccountClient(client);
            Navigator.of(context).pop(client);
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}
