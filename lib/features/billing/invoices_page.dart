// invoices_page.dart — تبويب الفواتير وكشوف الخامات
// بحث باسم العميل أو رقمه أو عنوانه، فلاتر (الكل/نقاط/بنود/
// عليها متبقي)، تفصيل فاتورة (سطور + المتفق عليه والمستلم
// والمتبقي + PDF/واتساب/نسخ + حذف بتأكيد — الشغلانة والدفعات
// المرتبطة بالفاتورة لا تُمسّ).
// ملاحظة: نصوص أزرار تفصيل الفاتورة ملفوفة بـ IgnorePointer —
// النقر على نص عربي داخل زرار بيوقّع hit-test النص في محرك
// Flutter للويب (layout_fragmenter: clamp بمدى معكوس لفقرة RTL)
// فالضغطة بتضيع. الشرح الكامل في invoice_wizard_page.dart
// عند زرار «التالي».
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/accounts.dart';
import '../../core/calculator.dart';
import 'accounts_common.dart';
import 'invoice_pdf.dart';
import 'materials_page.dart';

/// المتبقي على فاتورة: من شغلانتها المربوطة إن وجدت، وإلا إجماليها.
double _invoiceRemaining(AppState state, Invoice invoice) {
  final job = invoice.jobId == null
      ? null
      : state.accountJobs
          .where((j) => j.id == invoice.jobId)
          .firstOrNull;
  final agreed = job?.agreedPrice ?? invoice.total;
  final received =
      job == null ? 0.0 : jobReceived(job.id, state.accountPayments);
  return remainingFor(agreed, received);
}

AccountClient? _clientOf(AppState state, String clientId) =>
    state.accountClients.where((c) => c.id == clientId).firstOrNull;

bool _matchesQuery(AppState state, String clientId, String query) {
  if (query.isEmpty) return true;
  final client = _clientOf(state, clientId);
  final haystack = <String>[
    client?.name ?? '',
    client?.phone ?? '',
    client?.address ?? '',
  ].join(' ');
  return haystack.contains(query);
}

/// صفحة الفواتير وكشوف الخامات.
class InvoicesPage extends StatefulWidget {
  const InvoicesPage({super.key, required this.state});
  final AppState state;

  @override
  State<InvoicesPage> createState() => _InvoicesPageState();
}

class _InvoicesPageState extends State<InvoicesPage> {
  String _query = '';
  String _filter = 'all'; // all | points | items | remaining

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final query = _query.trim();
    final invoices = state.invoices.where((invoice) {
      if (!_matchesQuery(state, invoice.clientId, query)) return false;
      if (_filter == 'points' && invoice.kind != 'points') return false;
      if (_filter == 'items' && invoice.kind != 'items') return false;
      if (_filter == 'remaining' &&
          _invoiceRemaining(state, invoice) <= 0) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final materials = state.materialsLists.where((list) {
      if (list.clientId == null) return query.isEmpty;
      return _matchesQuery(state, list.clientId!, query);
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الفواتير وكشوف الخامات'),
          bottom: const TabBar(
            tabs: <Widget>[
              Tab(text: 'الفواتير'),
              Tab(text: 'كشوف الخامات'),
            ],
          ),
        ),
        body: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                decoration: const InputDecoration(
                  labelText: 'بحث باسم العميل أو رقمه أو عنوانه',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Wrap(
                spacing: 8,
                children: <Widget>[
                  ChoiceChip(
                    label: const Text('الكل'),
                    selected: _filter == 'all',
                    onSelected: (_) => setState(() => _filter = 'all'),
                  ),
                  ChoiceChip(
                    label: const Text('نقاط'),
                    selected: _filter == 'points',
                    onSelected: (_) => setState(() => _filter = 'points'),
                  ),
                  ChoiceChip(
                    label: const Text('بنود'),
                    selected: _filter == 'items',
                    onSelected: (_) => setState(() => _filter = 'items'),
                  ),
                  ChoiceChip(
                    label: const Text('عليها متبقي'),
                    selected: _filter == 'remaining',
                    onSelected: (_) =>
                        setState(() => _filter = 'remaining'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: <Widget>[
                  _invoicesList(state, invoices),
                  _materialsList(state, materials),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _invoicesList(AppState state, List<Invoice> invoices) {
    if (invoices.isEmpty) {
      return const Center(child: Text('لا توجد فواتير مطابقة'));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: invoices.length,
      itemBuilder: (context, index) {
        final invoice = invoices[index];
        final client = _clientOf(state, invoice.clientId);
        final remaining = _invoiceRemaining(state, invoice);
        return Card(
          child: ListTile(
            leading: Icon(
              invoice.kind == 'items'
                  ? Icons.list_alt
                  : Icons.grid_view,
              color: AppColors.primary,
            ),
            title: Text(client?.name ?? 'عميل محذوف'),
            subtitle: Text(
              '${formatDateIso(invoice.date)} • ${invoice.kindTitle}'
              ' • ${invoice.lines.length} بند',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      formatMoney(invoice.total,
                          symbol: state.currencySymbol),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (remaining > 0)
                      Text(
                        'متبقٍّ ${formatMoney(remaining, symbol: state.currencySymbol)}',
                        style: const TextStyle(
                            color: AppColors.danger, fontSize: 12),
                      ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  tooltip: 'حذف الفاتورة',
                  onPressed: () async {
                    final confirmed = await confirmSimple(
                      context,
                      'حذف الفاتورة؟',
                      'سيتم حذف الفاتورة فقط. الشغلانة والدفعات المرتبطة بها لن تُمسّ.',
                      confirmLabel: 'حذف',
                    );
                    if (confirmed && mounted) {
                      state.deleteInvoice(invoice.id);
                    }
                  },
                ),
              ],
            ),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => InvoiceDetailPage(
                  state: state,
                  invoice: invoice,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _materialsList(AppState state, List<MaterialsList> materials) {
    if (materials.isEmpty) {
      return const Center(child: Text('لا توجد كشوف خامات مطابقة'));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: materials.length,
      itemBuilder: (context, index) {
        final list = materials[index];
        final client = list.clientId == null
            ? null
            : _clientOf(state, list.clientId!);
        return Card(
          child: ListTile(
            leading: const Icon(Icons.inventory_2, color: AppColors.primary),
            title: Text(client?.name ?? 'بلا عميل'),
            subtitle: Text(
              '${formatDateIso(list.date)} • ${list.modeTitle}'
              ' • ${list.items.length} خامة',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (list.isSupplier)
                  Text(
                    formatMoney(list.total, symbol: state.currencySymbol),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  tooltip: 'حذف الكشف',
                  onPressed: () async {
                    final confirmed = await confirmSimple(
                      context,
                      'حذف كشف الخامات؟',
                      'سيتم حذف الكشف نهائياً. إن كان على حساب عميل، '
                      'ستُخصم قيمته من حسابه.',
                      confirmLabel: 'حذف',
                    );
                    if (confirmed && mounted) {
                      state.deleteMaterialsList(list.id);
                    }
                  },
                ),
              ],
            ),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => MaterialsPage(state: state, existing: list),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// تفصيل فاتورة واحدة: سطورها والإجماليات وأزرار PDF/واتساب/نسخ/حذف.
class InvoiceDetailPage extends StatefulWidget {
  const InvoiceDetailPage(
      {super.key, required this.state, required this.invoice});
  final AppState state;
  final Invoice invoice;

  @override
  State<InvoiceDetailPage> createState() => _InvoiceDetailPageState();
}

class _InvoiceDetailPageState extends State<InvoiceDetailPage> {
  /// سطور نص الفاتورة (لواتساب والنسخ) — نفس محتوى فاتورة PDF.
  List<String> _invoiceTextLines() {
    final state = widget.state;
    final invoice = widget.invoice;
    final client = _clientOf(state, invoice.clientId);
    final job = invoice.jobId == null
        ? null
        : state.accountJobs
            .where((j) => j.id == invoice.jobId)
            .firstOrNull;
    final agreed = job?.agreedPrice ?? invoice.total;
    final received =
        job == null ? 0.0 : jobReceived(job.id, state.accountPayments);
    final symbol = state.currencySymbol;
    final lines = <String>[
      '⚡ ${state.invoiceTitle}',
      'العميل: ${client?.name ?? 'عميل محذوف'} | التاريخ: ${formatDateIso(invoice.date)}',
      if (job != null) 'الشغلانة: ${job.description}',
      '——————————',
      ...invoice.lines.map((line) =>
          '• ${line.label}: ${line.qty} × ${formatMoney(line.unitPrice, symbol: symbol)} = ${formatMoney(line.total, symbol: symbol)}'),
      'إجمالي البنود: ${formatMoney(invoice.total, symbol: symbol)}',
      'المتفق عليه: ${formatMoney(agreed, symbol: symbol)}',
      'المستلم: ${formatMoney(received, symbol: symbol)}',
      'المتبقي: ${formatMoney(remainingFor(agreed, received), symbol: symbol)}',
    ];
    return lines;
  }

  Future<void> _sharePdf() async {
    final state = widget.state;
    final invoice = widget.invoice;
    final client = _clientOf(state, invoice.clientId);
    if (client == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('العميل محذوف — لا يمكن توليد PDF')),
      );
      return;
    }
    final job = invoice.jobId == null
        ? null
        : state.accountJobs
            .where((j) => j.id == invoice.jobId)
            .firstOrNull;
    final bytes = await buildInvoiceDocumentPdf(
      electricianName: state.professionalName,
      client: client,
      invoice: invoice,
      job: job,
      payments: state.accountPayments,
      invoiceTitle: state.invoiceTitle,
      currencySymbol: state.currencySymbol,
      logoBytes: logoBytesFromBase64(
          state.invoiceLogoBase64, state.showLogoOnInvoice),
    );
    if (!mounted) return;
    final shared = await shareInvoicePdf(
        bytes, invoiceFileName(state.invoiceTitle, invoice.date));
    if (!shared && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('تعذّرت مشاركة الـ PDF — جرّب الطباعة')),
      );
    }
  }

  Future<void> _printPdf() async {
    final state = widget.state;
    final invoice = widget.invoice;
    final client = _clientOf(state, invoice.clientId);
    if (client == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('العميل محذوف — لا يمكن توليد PDF')),
      );
      return;
    }
    final job = invoice.jobId == null
        ? null
        : state.accountJobs
            .where((j) => j.id == invoice.jobId)
            .firstOrNull;
    final bytes = await buildInvoiceDocumentPdf(
      electricianName: state.professionalName,
      client: client,
      invoice: invoice,
      job: job,
      payments: state.accountPayments,
      invoiceTitle: state.invoiceTitle,
      currencySymbol: state.currencySymbol,
      logoBytes: logoBytesFromBase64(
          state.invoiceLogoBase64, state.showLogoOnInvoice),
    );
    if (!mounted) return;
    final printed = await printInvoicePdf(bytes);
    if (!printed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّرت الطباعة')),
      );
    }
  }

  Future<void> _shareWhatsApp() async {
    final text = _invoiceTextLines().join('\n');
    final messenger = ScaffoldMessenger.of(context);
    final opened = await openWhatsAppInvoice(text);
    if (!mounted) return;
    if (!opened) {
      await Clipboard.setData(ClipboardData(text: text));
      messenger.showSnackBar(
        const SnackBar(
            content: Text('واتساب مش متاح هنا — نص الفاتورة اتنسخ')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final invoice = widget.invoice;
    final client = _clientOf(state, invoice.clientId);
    final job = invoice.jobId == null
        ? null
        : state.accountJobs
            .where((j) => j.id == invoice.jobId)
            .firstOrNull;
    final agreed = job?.agreedPrice ?? invoice.total;
    final received =
        job == null ? 0.0 : jobReceived(job.id, state.accountPayments);
    final remaining = remainingFor(agreed, received);
    final symbol = state.currencySymbol;

    return Scaffold(
      appBar: AppBar(title: const Text('تفصيل الفاتورة')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          Card(
            child: ListTile(
              leading:
                  const Icon(Icons.person, color: AppColors.primary),
              title: Text(client?.name ?? 'عميل محذوف'),
              subtitle: Text(
                '${formatDateIso(invoice.date)} • ${invoice.kindTitle}'
                '${job == null ? '' : ' • ${job.type.title} — ${job.status.title}'}'
                '${client == null ? '' : ' • ${client.phone}'}',
              ),
            ),
          ),
          if (job != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.work, color: AppColors.primary),
                title: Text(job.description),
                subtitle: Text(
                    'المتفق عليه: ${formatMoney(job.agreedPrice, symbol: symbol)}'),
              ),
            ),
          const SizedBox(height: 12),
          const Text('البنود',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (invoice.lines.isEmpty)
            const Card(
              child: ListTile(
                title: Text('لا توجد بنود في هذه الفاتورة.'),
              ),
            )
          else
            Card(
              child: Column(
                children: <Widget>[
                  for (var i = 0; i < invoice.lines.length; i++) ...<Widget>[
                    if (i == 0 || invoice.lines[i].group != invoice.lines[i - 1].group)
                      ListTile(
                        title: Text(
                          '🏠 ${invoice.lines[i].group}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ListTile(
                      title: Text(invoice.lines[i].label),
                      subtitle: Text(
                        '${invoice.lines[i].qty} × ${formatMoney(invoice.lines[i].unitPrice, symbol: symbol)}',
                      ),
                      trailing: Text(
                        formatMoney(invoice.lines[i].total, symbol: symbol),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: <Widget>[
                ListTile(
                  title: const Text('إجمالي البنود'),
                  trailing: Text(formatMoney(invoice.total, symbol: symbol)),
                ),
                ListTile(
                  title: const Text('المتفق عليه'),
                  trailing: Text(formatMoney(agreed, symbol: symbol)),
                ),
                ListTile(
                  title: const Text('المستلم'),
                  trailing: Text(formatMoney(received, symbol: symbol)),
                ),
                ListTile(
                  title: const Text('المتبقي',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  trailing: Text(
                    formatMoney(remaining, symbol: symbol),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: remaining > 0
                          ? AppColors.danger
                          : AppColors.success,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _sharePdf,
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const IgnorePointer(child: Text('مشاركة PDF')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _printPdf,
                  icon: const Icon(Icons.print),
                  label: const IgnorePointer(child: Text('طباعة')),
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
                  label: const IgnorePointer(child: Text('واتساب')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final text = _invoiceTextLines().join('\n');
                    await Clipboard.setData(ClipboardData(text: text));
                    if (mounted) {
                      messenger.showSnackBar(
                        const SnackBar(
                            content: Text('نص الفاتورة اتنسخ')),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy),
                  label: const IgnorePointer(child: Text('نسخ النص')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger),
              onPressed: () async {
                final navigator = Navigator.of(context);
                final confirmed = await confirmSimple(
                  context,
                  'حذف الفاتورة؟',
                  'سيتم حذف الفاتورة فقط. الشغلانة والدفعات المرتبطة بها لن تُمسّ.',
                  confirmLabel: 'حذف',
                );
                if (confirmed && mounted) {
                  state.deleteInvoice(invoice.id);
                  navigator.pop();
                }
              },
              icon: const Icon(Icons.delete_outline),
              label: const IgnorePointer(child: Text('حذف الفاتورة')),
            ),
          ),
        ],
      ),
    );
  }
}
