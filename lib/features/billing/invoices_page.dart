// ══ invoices_page.dart — الفواتير وكشوف الخامات ══
// بيعمل إيه: قائمة الفواتير والكشوف مع تبويبات النوع والفترة والبحث، وسطر ملخص، وصفحة تفصيل لكل فاتورة.
// أهم اللي جواه: InvoicesPage و_InvoiceDetailPageState وInvoiceDetailPage ودوال المشاركة/الطباعة shareInvoicePdfFor وprintMaterialsPdfFor.
// تعدّل إيه فين: أعمدة القائمة أو الفلاتر أو سطر الملخص: من هنا؛ شكل الـPDF في invoice_pdf.dart.
// بيعتمد على: accounts.dart وcalculator.dart وinvoice_pdf وmaterials_page وinvoice_wizard_page.

// تعديل 18/12/2026: تنفيذ التصميم المعتمد لشاشة الفواتير وكشوف
// الخامات — التبويبات بقت شريط كبسولة فوق المحتوى، «الفترة» زرار
// واحد منظّم بدل صناديق التاريخ الفاضية، فلاتر النوع في صف لوحدها،
// سطر ملخص (عدد الفواتير + إجمالي المتبقي)، ولكل فاتورة/كشف صف
// إجراءات واضح (عرض/مشاركة PDF/طباعة/حذف) وزر كبير «فاتورة جديدة»
// أو «كشف خامات جديد» تحت. مفيش حذف لأي بيانات أو وظيفة.
// تعديل 18/12/2026 (إصلاح عيب): وضوح تاب «كشوف الخامات» على الهيدر.
// تعديل 18/12/2026 (إصلاح عيب): في كارت الفاتورة سطر «متبقٍّ» كان
// بيتقاطع مع سطر الإجمالي — اتظبطت المسافة وارتفاع السطر.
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
import '../../app/ui.dart';
import '../../core/accounts.dart';
import '../../core/calculator.dart';
import 'accounts_common.dart';
import 'invoice_pdf.dart';
import 'invoice_wizard_page.dart';
import 'materials_page.dart';
import '../../core/counts.dart';

/// المتبقي على فاتورة: من شغلانتها المربوطة إن وجدت، وإلا إجماليها.
double _invoiceRemaining(AppState state, Invoice invoice) {
  final job = invoice.jobId == null
      ? null
      : state.accountJobs
          .where((j) => j.id == invoice.jobId)
          .firstOrNull;
  // فاتورة مربوطة بشغلانة اتحذفت: المتبقي مش معروف، فما نعرضهوش
  // (قبل كده كان بيرجع إجمالي الفاتورة كأنه كله متبقي).
  if (invoice.jobId != null && job == null) return 0;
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

/// اسم الشهر بالعربي من صيغة yyyy-MM.
String _monthLabel(String month) {
  final parts = month.split('-');
  if (parts.length != 2) return month;
  const months = <String>[
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];
  final m = int.tryParse(parts[1]) ?? 1;
  return '${months[(m - 1).clamp(0, 11)]} ${parts[0]}';
}

/// مشاركة فاتورة PDF من كارت الفاتورة (نفس منطق صفحة التفصيل).
Future<void> shareInvoicePdfFor(
  BuildContext context,
  AppState state,
  Invoice invoice,
) async {
  final client = _clientOf(state, invoice.clientId);
  final messenger = ScaffoldMessenger.of(context);
  if (client == null) {
    messenger.showSnackBar(
      const SnackBar(content: Text('العميل محذوف — لا يمكن توليد PDF')),
    );
    return;
  }
  final job = invoice.jobId == null
      ? null
      : state.accountJobs.where((j) => j.id == invoice.jobId).firstOrNull;
  final bytes = await buildInvoiceDocumentPdf(
    electricianName: state.professionalName,
    client: client,
    invoice: invoice,
    job: job,
    payments: state.accountPayments,
    invoiceTitle: state.invoiceTitle,
    currencySymbol: state.currencySymbol,
    logoBytes:
        logoBytesFromBase64(state.invoiceLogoBase64, state.showLogoOnInvoice),
  );
  final shared =
      await shareInvoicePdf(bytes, invoiceFileName(state.invoiceTitle, invoice.date));
  if (!shared) {
    messenger.showSnackBar(
      const SnackBar(content: Text('تعذّرت مشاركة الـ PDF — جرّب الطباعة')),
    );
  }
}

/// طباعة فاتورة PDF من كارت الفاتورة.
Future<void> printInvoicePdfFor(
  BuildContext context,
  AppState state,
  Invoice invoice,
) async {
  final client = _clientOf(state, invoice.clientId);
  final messenger = ScaffoldMessenger.of(context);
  if (client == null) {
    messenger.showSnackBar(
      const SnackBar(content: Text('العميل محذوف — لا يمكن توليد PDF')),
    );
    return;
  }
  final job = invoice.jobId == null
      ? null
      : state.accountJobs.where((j) => j.id == invoice.jobId).firstOrNull;
  final bytes = await buildInvoiceDocumentPdf(
    electricianName: state.professionalName,
    client: client,
    invoice: invoice,
    job: job,
    payments: state.accountPayments,
    invoiceTitle: state.invoiceTitle,
    currencySymbol: state.currencySymbol,
    logoBytes:
        logoBytesFromBase64(state.invoiceLogoBase64, state.showLogoOnInvoice),
  );
  final printed = await printInvoicePdf(bytes);
  if (!printed) {
    messenger.showSnackBar(const SnackBar(content: Text('تعذّرت الطباعة')));
  }
}

/// مشاركة كشف خامات PDF من كارت الكشف.
Future<void> shareMaterialsPdfFor(
  BuildContext context,
  AppState state,
  MaterialsList list,
) async {
  final client = list.clientId == null
      ? null
      : _clientOf(state, list.clientId!);
  final messenger = ScaffoldMessenger.of(context);
  final bytes = await buildMaterialsListPdf(
    electricianName: state.professionalName,
    list: list,
    client: client,
    currencySymbol: state.currencySymbol,
    logoBytes:
        logoBytesFromBase64(state.invoiceLogoBase64, state.showLogoOnInvoice),
  );
  final shared =
      await shareInvoicePdf(bytes, 'kashf_khamat_${list.date}.pdf');
  if (!shared) {
    messenger.showSnackBar(
      const SnackBar(content: Text('تعذّرت مشاركة الـ PDF — جرّب الطباعة')),
    );
  }
}

/// طباعة كشف خامات PDF من كارت الكشف.
Future<void> printMaterialsPdfFor(
  BuildContext context,
  AppState state,
  MaterialsList list,
) async {
  final client = list.clientId == null
      ? null
      : _clientOf(state, list.clientId!);
  final messenger = ScaffoldMessenger.of(context);
  final bytes = await buildMaterialsListPdf(
    electricianName: state.professionalName,
    list: list,
    client: client,
    currencySymbol: state.currencySymbol,
    logoBytes:
        logoBytesFromBase64(state.invoiceLogoBase64, state.showLogoOnInvoice),
  );
  final printed = await printInvoicePdf(bytes);
  if (!printed) {
    messenger.showSnackBar(const SnackBar(content: Text('تعذّرت الطباعة')));
  }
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
  String _period = 'all'; // all | yyyy-MM
  String _mode = 'all'; // all | mine | client
  int _tab = 0;
  final PageController _pages = PageController();

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _switchTab(int index) {
    setState(() => _tab = index);
    if (_pages.hasClients) {
      _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// زر «الفترة»: قائمة «كل الفترات» + شهور الفواتير الموجودة.
  Future<void> _pickPeriod(List<String> periods) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'اختار الفترة',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            ListTile(
              title: const Text('كل الفترات'),
              trailing: _period == 'all'
                  ? const Icon(Icons.check, color: AppColors.primary)
                  : null,
              onTap: () => Navigator.of(context).pop('all'),
            ),
            ...periods.map(
              (p) => ListTile(
                title: Text(_monthLabel(p)),
                trailing: _period == p
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.of(context).pop(p),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice != null) setState(() => _period = choice);
  }

  /// زرار صغير داخل كارت (عرض / مشاركة PDF / طباعة).
  Widget _cardAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final dark = Ui.isDark(context);
    return Expanded(
      child: Material(
        color: Ui.soft(context),
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  icon,
                  size: 16,
                  color: dark ? AppColors.primaryLight : AppColors.primary,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: dark
                          ? AppColors.primaryLight
                          : AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _deleteButton({required VoidCallback onTap}) {
    return Material(
      color: AppColors.dangerBg(context),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(Icons.delete_outline,
              size: 19, color: AppColors.dangerText(context)),
        ),
      ),
    );
  }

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
      if (_period != 'all' && !invoice.date.startsWith(_period)) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final materials = state.materialsLists.where((list) {
      if (list.clientId == null) {
        if (query.isNotEmpty) return false;
      } else if (!_matchesQuery(state, list.clientId!, query)) {
        return false;
      }
      if (_mode == 'mine' && !list.isSupplier) return false;
      if (_mode == 'client' && list.isSupplier) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: const BrandAppBar(
        title: 'الفواتير وكشوف الخامات',
        showBack: true,
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: PillTabs(
              labels: const <String>['الفواتير', 'كشوف الخامات'],
              index: _tab,
              onChanged: _switchTab,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: SearchBox(
              hint: 'ابحث باسم العميل أو رقمه أو عنوانه',
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (i) => setState(() => _tab = i),
              children: <Widget>[
                _invoicesTab(state, invoices),
                _materialsTab(state, materials),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _invoicesTab(AppState state, List<Invoice> invoices) {
    final periods = state.invoices
        .map((i) => i.date.length >= 7 ? i.date.substring(0, 7) : '')
        .where((p) => p.isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));
    final totalRemaining = invoices.fold<double>(
      0,
      (sum, invoice) => sum + _invoiceRemaining(state, invoice),
    );
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () => _pickPeriod(periods),
            child: Row(
              children: <Widget>[
                const IconTile(
                  icon: Icons.calendar_month,
                  tone: TileTone.blue,
                  size: 34,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'الفترة: ${_period == 'all' ? 'كل الفترات' : _monthLabel(_period)}',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Ui.isDark(context)
                          ? Colors.white
                          : const Color(0xFF0B1524),
                    ),
                  ),
                ),
                Icon(Icons.keyboard_arrow_down,
                    size: 20, color: Ui.muted(context)),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Row(
            children: <Widget>[
              FilterPill(
                label: 'الكل',
                selected: _filter == 'all',
                onTap: () => setState(() => _filter = 'all'),
              ),
              const SizedBox(width: 8),
              FilterPill(
                label: 'نقاط',
                selected: _filter == 'points',
                onTap: () => setState(() => _filter = 'points'),
              ),
              const SizedBox(width: 8),
              FilterPill(
                label: 'بنود',
                selected: _filter == 'items',
                onTap: () => setState(() => _filter = 'items'),
              ),
              const SizedBox(width: 8),
              FilterPill(
                label: 'عليها متبقي',
                selected: _filter == 'remaining',
                onTap: () => setState(() => _filter = 'remaining'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _countLabel(
                    invoices.length,
                    'فاتورة واحدة معروضة',
                    'فاتورتان معروضتان',
                    'فواتير معروضة',
                  ),
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    color: Ui.muted(context),
                  ),
                ),
              ),
              Text(
                'إجمالي المتبقي ${formatMoney(totalRemaining, symbol: state.currencySymbol)}',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.dangerText(context),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
            children: <Widget>[
              if (invoices.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'لا توجد فواتير مطابقة',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        color: Ui.muted(context),
                      ),
                    ),
                  ),
                )
              else
                ...invoices.map(
                  (invoice) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _invoiceCard(state, invoice),
                  ),
                ),
              const SizedBox(height: 6),
              PrimaryButton(
                label: 'فاتورة جديدة',
                icon: Icons.add,
                onPressed: () => _newInvoice(state),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _countLabel(int n, String one, String two, String many) {
    if (n == 1) return one;
    if (n == 2) return two;
    return '$n $many';
  }


  Widget _invoiceCard(AppState state, Invoice invoice) {
    final client = _clientOf(state, invoice.clientId);
    final remaining = _invoiceRemaining(state, invoice);
    final dark = Ui.isDark(context);
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => InvoiceDetailPage(state: state, invoice: invoice),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              IconTile(
                icon: invoice.kind == 'items'
                    ? Icons.list_alt
                    : Icons.grid_view,
                tone: invoice.kind == 'items'
                    ? TileTone.amber
                    : TileTone.blue,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      client?.name ?? 'عميل محذوف',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: dark ? Colors.white : const Color(0xFF0B1524),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${formatDateIso(invoice.date)} · ${invoice.kindTitle}'
                      ' · ${linesPhrase(invoice.lines.length)}',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        color: Ui.muted(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    formatMoney(invoice.total, symbol: state.currencySymbol),
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: dark ? Colors.white : const Color(0xFF0B1524),
                    ),
                  ),
                  // تعديل 18/12/2026: سطر «متبقٍّ» بمسافة وارتفاع سطر
                  // أوضح عشان التنوين ما يتقاطعش مع سطر الإجمالي.
                  if (remaining > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        'متبقٍّ ${formatMoney(remaining, symbol: state.currencySymbol)}',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          color: AppColors.dangerText(context),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: Ui.line(context)),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              _cardAction(
                icon: Icons.visibility_outlined,
                label: 'عرض',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        InvoiceDetailPage(state: state, invoice: invoice),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _cardAction(
                icon: Icons.ios_share,
                label: 'مشاركة PDF',
                onTap: () => shareInvoicePdfFor(context, state, invoice),
              ),
              const SizedBox(width: 6),
              _cardAction(
                icon: Icons.print_outlined,
                label: 'طباعة',
                onTap: () => printInvoicePdfFor(context, state, invoice),
              ),
              const SizedBox(width: 6),
              _deleteButton(
                onTap: () async {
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
        ],
      ),
    );
  }

  Widget _materialsTab(AppState state, List<MaterialsList> materials) {
    final dark = Ui.isDark(context);
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Row(
            children: <Widget>[
              FilterPill(
                label: 'الكل',
                selected: _mode == 'all',
                onTap: () => setState(() => _mode = 'all'),
              ),
              const SizedBox(width: 8),
              FilterPill(
                label: 'على حسابي',
                selected: _mode == 'mine',
                onTap: () => setState(() => _mode = 'mine'),
              ),
              const SizedBox(width: 8),
              FilterPill(
                label: 'على العميل',
                selected: _mode == 'client',
                onTap: () => setState(() => _mode = 'client'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: <Widget>[
              if (materials.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'لا توجد كشوف خامات مطابقة',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        color: Ui.muted(context),
                      ),
                    ),
                  ),
                )
              else
                ...materials.map(
                  (list) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              MaterialsPage(state: state, existing: list),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const IconTile(
                                icon: Icons.receipt_long,
                                tone: TileTone.green,
                                size: 44,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      list.clientId == null
                                          ? 'بلا عميل'
                                          : (_clientOf(state, list.clientId!)
                                                  ?.name ??
                                              'بلا عميل'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: dark
                                            ? Colors.white
                                            : const Color(0xFF0B1524),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${formatDateIso(list.date)} · ${list.modeTitle}'
                                      ' · ${itemsPhrase(list.items.length)}',
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 11.5,
                                        color: Ui.muted(context),
                                      ),
                                    ),
                                    if (list.note.isNotEmpty) ...<Widget>[
                                      const SizedBox(height: 3),
                                      Text(
                                        list.note,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 11.5,
                                          color: Ui.muted(context),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (list.isSupplier) ...<Widget>[
                                const SizedBox(width: 8),
                                Text(
                                  formatMoney(list.total,
                                      symbol: state.currencySymbol),
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: dark
                                        ? Colors.white
                                        : const Color(0xFF0B1524),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          // جدول الخامات: الاسم في سطر، والكمية × السعر في سطر.
                          if (list.items.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 10),
                            Divider(height: 1, color: Ui.line(context)),
                            const SizedBox(height: 6),
                            ...list.items.take(4).map(
                                  (item) => Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 4),
                                    child: Row(
                                      children: <Widget>[
                                        Expanded(
                                          child: Text(
                                            '· ${item.name}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily: 'Cairo',
                                              fontSize: 12,
                                              color: Ui.isDark(context)
                                                  ? Colors.white
                                                  : const Color(0xFF0B1524),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          list.isSupplier
                                              ? '${item.qty} × ${formatMoney(item.unitPrice ?? 0, symbol: state.currencySymbol)}'
                                              : '${item.qty}',
                                          style: TextStyle(
                                            fontFamily: 'Cairo',
                                            fontSize: 11.5,
                                            color: Ui.muted(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            if (list.items.length > 4)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  '+ ${itemsPhrase(list.items.length - 4)} كمان',
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 11.5,
                                    color: Ui.muted(context),
                                  ),
                                ),
                              ),
                          ],
                          const SizedBox(height: 10),
                          Divider(height: 1, color: Ui.line(context)),
                          const SizedBox(height: 10),
                          Row(
                            children: <Widget>[
                              _cardAction(
                                icon: Icons.copy_all_outlined,
                                label: 'نسخ النص',
                                onTap: () async {
                                  final messenger =
                                      ScaffoldMessenger.of(context);
                                  final text = buildMaterialsListText(
                                    electricianName: state.professionalName,
                                    list: list,
                                    client: list.clientId == null
                                        ? null
                                        : _clientOf(state, list.clientId!),
                                    currencySymbol: state.currencySymbol,
                                  );
                                  await Clipboard.setData(
                                      ClipboardData(text: text));
                                  messenger.showSnackBar(
                                    const SnackBar(
                                        content: Text('نص الكشف اتنسخ')),
                                  );
                                },
                              ),
                              const SizedBox(width: 6),
                              _cardAction(
                                icon: Icons.ios_share,
                                label: 'مشاركة PDF',
                                onTap: () =>
                                    shareMaterialsPdfFor(context, state, list),
                              ),
                              const SizedBox(width: 6),
                              _cardAction(
                                icon: Icons.print_outlined,
                                label: 'طباعة',
                                onTap: () =>
                                    printMaterialsPdfFor(context, state, list),
                              ),
                              const SizedBox(width: 6),
                              _deleteButton(
                                onTap: () async {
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
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              PrimaryButton(
                label: 'كشف خامات جديد',
                icon: Icons.add,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MaterialsPage(state: state),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// «فاتورة جديدة»: اختيار نوع الفاتورة (نقاط/بنود) زي ما كان في
  /// قسم الحسابات — نفس المعالج الموجود، من غير أي منطق جديد.
  Future<void> _newInvoice(AppState state) async {
    // تعديل 18/12/2026 (إصلاح عيب): الشيت بقى فيه مقبض سحب، حواف
    // مدوّرة، وزرار «إلغاء» واضح، ومسافة أمان تحت.
    final kind = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                'فاتورة جديدة',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.grid_view, color: AppColors.primary),
              title: const Text('فاتورة نقاط'),
              onTap: () => Navigator.of(context).pop('points'),
            ),
            ListTile(
              leading: const Icon(Icons.list_alt, color: AppColors.amber),
              title: const Text('فاتورة بنود'),
              onTap: () => Navigator.of(context).pop('items'),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('إلغاء'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (kind == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InvoiceWizardPage(state: state, initialKind: kind),
      ),
    );
    if (mounted) setState(() {});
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
          '· ${line.label}: ${line.qty} × ${formatMoney(line.unitPrice, symbol: symbol)} = ${formatMoney(line.total, symbol: symbol)}'),
      'إجمالي البنود: ${formatMoney(invoice.total, symbol: symbol)}',
      'المتفق عليه: ${formatMoney(agreed, symbol: symbol)}',
      'المستلم: ${formatMoney(received, symbol: symbol)}',
      'المتبقي: ${formatMoney(remainingFor(agreed, received), symbol: symbol)}',
    ];
    return lines;
  }

  Future<void> _sharePdf() =>
      shareInvoicePdfFor(context, widget.state, widget.invoice);

  Future<void> _printPdf() =>
      printInvoicePdfFor(context, widget.state, widget.invoice);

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
      appBar: const BrandAppBar(title: 'تفصيل الفاتورة', showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          Card(
            child: ListTile(
              leading:
                  const Icon(Icons.person, color: AppColors.primary),
              title: Text(client?.name ?? 'عميل محذوف'),
              subtitle: Text(
                '${formatDateIso(invoice.date)} · ${invoice.kindTitle}'
                '${job == null ? '' : ' · ${job.type.title} — ${job.status.title}'}'
                '${client == null ? '' : ' · ${client.phone}'}',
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
