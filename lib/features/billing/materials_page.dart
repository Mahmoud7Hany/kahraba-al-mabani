// ══ materials_page.dart — كشف خامات ══
// بيعمل إيه: إنشاء وتعديل كشف خامات ومعاينته، مربوط بعميل من النوتة، بوضعين (بالأسعار أو بالكميات فقط).
// أهم اللي جواه: MaterialsPage و_MaterialsPageState.
// تعدّل إيه فين: أعمدة الكشف وأزراره (PDF/طباعة/واتساب/نسخ): من هنا؛ نصوص الكشف في invoice_pdf.dart.
// بيعتمد على: accounts.dart وcalculator.dart وinvoice_pdf وaccounts_common.

// تعديل 18/12/2026 (إصلاح عيب): أزرار PDF/طباعة/واتساب/نسخ النص
// بقت صفّين 2×2 بدل صف واحد ضيّق (كانت طالعة دواير بنص مقطّع).
// materials_page.dart — كشف خامات: إنشاء وتعديل ومعاينة.
// بيانات العميل (ربط من النوتة)، ملاحظة اختيارية، وضعان:
// «أنا هجيبها للزبون» (بأسعار — تُسجَّل خامات على حسابه) أو
// «الزبون هيشتريها بنفسه» (بلا أسعار — طباعة/إرسال).
// إضافة خامة (اسم، كمية، ماركة)، معاينة PDF وطباعة، إرسال
// واتساب، نسخ نص، حذف الكشف بتأكيد.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/accounts.dart';
import '../../core/calculator.dart';
import 'accounts_common.dart';
import 'invoice_pdf.dart';
import '../../app/ui.dart';

/// صفحة كشف خامات: إنشاء جديد أو تعديل/عرض موجود.
class MaterialsPage extends StatefulWidget {
  const MaterialsPage({super.key, required this.state, this.existing});
  final AppState state;
  final MaterialsList? existing;

  @override
  State<MaterialsPage> createState() => _MaterialsPageState();
}

class _MaterialsPageState extends State<MaterialsPage> {
  late String _id;
  String? _clientId;
  String _date = '';
  String _mode = 'customer';
  final TextEditingController _noteController = TextEditingController();
  final List<MaterialItem> _items = <MaterialItem>[];

  /// مفتاح ثابت لكل صف خامة: بدونه حذف صف بيعمل إزاحة لنصوص الصفوف
  /// اللي بعده (TextFormField بيحفظ حالته بالفهرس).
  final List<String> _itemKeys = <String>[];
  bool _busy = false;
  bool _isNew = true;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing == null) {
      _id = newCalcId('mat');
      _date = todayIso();
    } else {
      _isNew = false;
      _id = existing.id;
      _clientId = existing.clientId;
      _date = existing.date;
      _mode = existing.mode;
      _noteController.text = existing.note;
      _items.addAll(existing.items);
      for (var i = 0; i < existing.items.length; i++) {
        _itemKeys.add(newCalcId('row'));
      }
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  MaterialsList get _current => MaterialsList(
        id: _id,
        clientId: _clientId,
        date: _date,
        note: _noteController.text.trim(),
        mode: _mode,
        items: List<MaterialItem>.from(_items),
        createdAt: widget.existing?.createdAt ??
            DateTime.now().toIso8601String(),
      );

  void _save() {
    if (_isNew) {
      widget.state.addMaterialsList(_current);
    } else {
      widget.state.updateMaterialsList(_current);
    }
    setState(() => _isNew = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ كشف الخامات')),
    );
  }

  Uint8List? get _logoBytes => logoBytesFromBase64(
      widget.state.invoiceLogoBase64, widget.state.showLogoOnInvoice);

  Future<void> _sharePdf() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final state = widget.state;
      final client = _clientId == null
          ? null
          : state.accountClients
              .where((c) => c.id == _clientId)
              .firstOrNull;
      final bytes = await buildMaterialsListPdf(
        electricianName: state.professionalName,
        list: _current,
        client: client,
        currencySymbol: state.currencySymbol,
        logoBytes: _logoBytes,
      );
      final shared =
          await shareInvoicePdf(bytes, 'kashf_khamat_$_date.pdf');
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

  Future<void> _printPdf() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final state = widget.state;
      final client = _clientId == null
          ? null
          : state.accountClients
              .where((c) => c.id == _clientId)
              .firstOrNull;
      final bytes = await buildMaterialsListPdf(
        electricianName: state.professionalName,
        list: _current,
        client: client,
        currencySymbol: state.currencySymbol,
        logoBytes: _logoBytes,
      );
      final printed = await printInvoicePdf(bytes);
      if (!printed && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّرت الطباعة')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareWhatsApp() async {
    final state = widget.state;
    final client = _clientId == null
        ? null
        : state.accountClients
            .where((c) => c.id == _clientId)
            .firstOrNull;
    final text = buildMaterialsListText(
      electricianName: state.professionalName,
      list: _current,
      client: client,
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
    final client = _clientId == null
        ? null
        : state.accountClients
            .where((c) => c.id == _clientId)
            .firstOrNull;
    final total = _current.total;
    return Scaffold(
      appBar: BrandAppBar(showBack: true, title: _isNew ? 'كشف خامات جديد' : 'كشف خامات',
        actions: <Widget>[
          if (!_isNew)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'حذف الكشف',
              onPressed: () async {
                final navigator = Navigator.of(context);
                final confirmed = await confirmSimple(
                  context,
                  'حذف كشف الخامات؟',
                  'سيتم حذف الكشف نهائياً. إن كان على حساب عميل، '
                  'ستُخصم قيمته من حسابه.',
                  confirmLabel: 'حذف',
                );
                if (confirmed && mounted) {
                  state.deleteMaterialsList(_id);
                  navigator.pop();
                }
              },
            ),
        ],),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          // العميل
          const Text('بيانات العميل',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.person, color: AppColors.primary),
              title: Text(client?.name ?? 'بلا عميل — كشف عام'),
              subtitle: Text(client == null
                  ? 'اضغط لربط الكشف بعميل من النوتة'
                  : '${client.phone.isEmpty ? 'بلا تليفون' : client.phone}'
                      '${client.address.isEmpty ? '' : ' — ${client.address}'}'),
              trailing: TextButton(
                onPressed: () => _pickClient(),
                child: Text(client == null ? 'ربط بعميل' : 'تغيير'),
              ),
            ),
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
            maxLines: 2,
          ),
          const SizedBox(height: 16),
          // تلميح أول مرة: يعني إيه كشف خامات (يتقفل ويفضل مقفول).
          TermHint(
            id: 'materials_list',
            alreadySeen: widget.state.hintSeen('materials_list'),
            onSeen: widget.state.markHintSeen,
            text: 'كشف الخامات = قائمة المواد المستخدمة وكمياتها وأسعارها. '
                'لو أنت اللي هتجيبها بتتحسب على حساب العميل، ولو هو '
                'اللي هيشتريها بيتطبع من غير أسعار.',
          ),
          // الوضع
          const Text('مين هيجيب الخامات؟',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const <ButtonSegment<String>>[
              ButtonSegment<String>(
                value: 'supplier',
                icon: Icon(Icons.shopping_bag),
                label: Text('أنا هجيبها للزبون'),
              ),
              ButtonSegment<String>(
                value: 'customer',
                icon: Icon(Icons.store),
                label: Text('الزبون هيشتريها'),
              ),
            ],
            selected: <String>{_mode},
            onSelectionChanged: (selection) =>
                setState(() => _mode = selection.first),
          ),
          const SizedBox(height: 4),
          Text(
            _mode == 'supplier'
                ? 'كل خامة بسعرها، وإجمالي الكشف يُسجَّل خامات على حساب العميل.'
                : 'الكشف بلا أسعار — للطباعة أو الإرسال للزبون يشتريها بنفسه.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          // الخامات
          const Text('الخامات',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (_items.isEmpty)
            const Card(
              child: ListTile(
                title: Text('لسه مفيش خامات — أضف أول خامة من تحت'),
              ),
            ),
          ..._items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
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
                            initialValue: item.name,
                            decoration: const InputDecoration(
                              labelText: 'اسم الخامة',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (value) {
                              // اقرأ البند الحالي من القائمة لا من متغير
                              // الـ closure (بيبقى قديماً بعد أي rebuild،
                              // فكان يكتب الاسم ثم يمحوه تحديث الكمية).
                              final current = _items[index];
                              _items[index] = MaterialItem(
                                name: value,
                                qty: current.qty,
                                brand: current.brand,
                                unitPrice: current.unitPrice,
                              );
                            },
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: AppColors.danger),
                          onPressed: () => setState(() {
                            _items.removeAt(index);
                            _itemKeys.removeAt(index);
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
                                item.qty == 0 ? '' : '${item.qty}',
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'الكمية',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (value) {
                              final qty = int.tryParse(value) ?? 0;
                              final current = _items[index];
                              _items[index] = MaterialItem(
                                name: current.name,
                                qty: qty,
                                brand: current.brand,
                                unitPrice: current.unitPrice,
                              );
                              setState(() {});
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            initialValue: item.brand,
                            decoration: const InputDecoration(
                              labelText: 'الماركة (اختياري)',
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (value) {
                              final current = _items[index];
                              _items[index] = MaterialItem(
                                name: current.name,
                                qty: current.qty,
                                brand: value,
                                unitPrice: current.unitPrice,
                              );
                            },
                          ),
                        ),
                        if (_mode == 'supplier') ...<Widget>[
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              initialValue: item.unitPrice == null ||
                                      item.unitPrice == 0
                                  ? ''
                                  : item.unitPrice!.toStringAsFixed(
                                      item.unitPrice!.truncateToDouble() ==
                                              item.unitPrice
                                          ? 0
                                          : 2),
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText:
                                    'السعر (${state.currencySymbol})',
                                border: const OutlineInputBorder(),
                              ),
                              onChanged: (value) {
                                final price = double.tryParse(value);
                                final current = _items[index];
                                _items[index] = MaterialItem(
                                  name: current.name,
                                  qty: current.qty,
                                  brand: current.brand,
                                  unitPrice: price,
                                );
                                setState(() {});
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (_mode == 'supplier')
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'إجمالي الخامة: ${formatMoney(item.total, symbol: state.currencySymbol)}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold),
                          ),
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
              onPressed: () => setState(() {
                _items.add(MaterialItem(name: '', qty: 1));
                _itemKeys.add(newCalcId('row'));
              }),
              icon: const Icon(Icons.add),
              label: const Text('إضافة خامة'),
            ),
          ),
          if (_mode == 'supplier') ...<Widget>[
            const SizedBox(height: 12),
            Card(
              color: AppColors.primary,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'إجمالي قيمة الخامات: ${formatMoney(total, symbol: state.currencySymbol)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('حفظ الكشف'),
            ),
          ),
          const SizedBox(height: 8),
          // تعديل 18/12/2026 (إصلاح عيب): الأربعة أزرار كانوا في صف واحد
          // على عرض 390 فمكانش النص بيدخل فبقوا دواير بنص مقطّع فوق بعض.
          // بقوا صفّين (2×2) بأيقونة ونص واضح، ونفس الوظائف بالحرف.
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _sharePdf,
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('PDF'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _printPdf,
                  icon: const Icon(Icons.print),
                  label: const Text('طباعة'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _shareWhatsApp,
                  icon: const Icon(Icons.chat),
                  label: const Text('واتساب'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final text = buildMaterialsListText(
                      electricianName: state.professionalName,
                      list: _current,
                      client: client,
                      currencySymbol: state.currencySymbol,
                    );
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(ClipboardData(text: text));
                    if (mounted) {
                      messenger.showSnackBar(
                        const SnackBar(
                            content: Text('نص الكشف اتنسخ')),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('نسخ النص'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickClient() async {
    final state = widget.state;
    final searchController = TextEditingController();
    final picked = await showDialog<Object?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ربط بعميل من النوتة'),
        content: SizedBox(
          width: double.maxFinite,
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              final query = searchController.text.trim();
              final clients = filterClients(
                state.accountClients,
                state.accountJobs,
                state.accountPayments,
                query: query,
                materials: state.materialsLists,
              );
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: searchController,
                    decoration: const InputDecoration(
                      labelText: 'ابحث بالاسم أو التليفون',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setDialogState(() {}),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: <Widget>[
                        ListTile(
                          title: const Text('بلا عميل (إلغاء الربط)'),
                          onTap: () => Navigator.of(context).pop(false),
                        ),
                        ...clients.map((client) => ListTile(
                              title: Text(client.name),
                              subtitle: Text(client.phone),
                              onTap: () =>
                                  Navigator.of(context).pop(client),
                            )),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء'),
          ),
        ],
      ),
    );
    searchController.dispose();
    if (picked is AccountClient) {
      setState(() => _clientId = picked.id);
    } else if (picked == false) {
      setState(() => _clientId = null);
    }
  }
}
