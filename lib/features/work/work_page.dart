// ══ work_page.dart — الشغل ══
// بيعمل إيه: التبويب اللي بيجمع كل حاجات الشغل: العملاء، الفواتير، الكشوف، الدفعات، التقارير، المشاريع، والتأسيس.
// أهم اللي جواه: WorkPage و_WorkPageState.
// تعدّل إيه فين: ترتيب مداخل الشغل أو أي مدخل جديد: من هنا؛ كل مدخل بيفتح صفحته الموجودة أصلاً.
// بيعتمد على: accounts.dart وcalculator.dart، وصفحات billing/founding/jobs/projects.

// work_page.dart — تبويب «الشغل» (كان اسمه «الحاسب» قبل تنظيم القوائم).
// سبب التسمية: «الحاسب» كان بيتلخبط مع «الحاسبات» الـ15، والتبويب ده
// فعلياً محاسبة الشغل: عملاء، فواتير، خامات، تقارير.
// التنظيم الجديد (18/12/2026): 4 ملخصات فوق، 3 أزرار للشغل اليومي،
// وبعدين قائمتين واضحتين: «قوائم» و«شغل ومشاريع». الزرار العايم
// «+» اتشال (كان بيغطي آخر فاتورة) وبدله أزرار ثابتة فوق.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../core/accounts.dart';
import '../../core/calculator.dart';
import '../billing/accounts_page.dart';
import '../billing/invoice_wizard_page.dart';
import '../billing/invoices_page.dart';
import '../billing/materials_page.dart';
import '../billing/payment_sheet.dart';
import '../billing/reports_page.dart';
import '../founding/founding_page.dart';
import '../jobs/jobs_page.dart';
import '../projects/projects_page.dart';

/// رئيسية تبويب الشغل.
class WorkPage extends StatefulWidget {
  const WorkPage({super.key, required this.state});
  final AppState state;

  @override
  State<WorkPage> createState() => _WorkPageState();
}

class _WorkPageState extends State<WorkPage> {
  void _openWizard(String kind) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            InvoiceWizardPage(state: widget.state, initialKind: kind),
      ),
    );
  }

  void _openMaterials() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MaterialsPage(state: widget.state),
      ),
    );
  }

  void _openInvoices() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InvoicesPage(state: widget.state),
      ),
    );
  }

  void _openClients() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AccountsPage(state: widget.state),
      ),
    );
  }

  void _openReports() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReportsPage(state: widget.state),
      ),
    );
  }

  /// اختيار نوع الفاتورة في شيت صغير بدل 5 اختيارات متكررة.
  void _newInvoiceSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'فاتورة جديدة',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            ListTile(
              leading: const IconTile(
                icon: Icons.calculate,
                tone: TileTone.blue,
                size: 40,
              ),
              title: const Text('فاتورة بالنقاط'),
              subtitle: const Text('غرف + لوحة + صواعد — من حاسب الغرف'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _openWizard('points');
              },
            ),
            ListTile(
              leading: const IconTile(
                icon: Icons.list_alt,
                tone: TileTone.amber,
                size: 40,
              ),
              title: const Text('فاتورة بنود'),
              subtitle: const Text('بنود منفصلة — زي تقفيل لوحة كبند واحد'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _openWizard('items');
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _recordPayment() async {
    await showRecordPaymentSheet(context, widget.state);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // الصفحة بتسمع لكل تغييرات الحالة عشان أرقام الملخصات تتحدث
    // فوراً بعد أي إضافة أو حذف (فاتورة، دفعة، عميل، كشف خامات).
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) => _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final state = widget.state;
    final totals = accountsTotals(
      state.accountJobs,
      state.accountPayments,
      materials: state.materialsLists,
    );
    final month = todayIso().substring(0, 7);
    final monthInvoices = invoicesForMonth(state.invoices, month);
    final materialsTotal = supplierMaterialsTotal(state.materialsLists);
    final overdueClients = state.accountClients.where((client) {
      final jobs = state.jobsForClient(client.id);
      final payments = state.paymentsForClient(client.id);
      return clientStatus(jobs, payments,
              materials: state.materialsLists, clientId: client.id) ==
          ClientStatus.overdue;
    }).toList();
    final latestInvoices = state.invoices.take(3).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: <Widget>[
        if (overdueClients.isNotEmpty) ...<Widget>[
          AppCard(
            color: AppColors.dangerBg(context),
            onTap: _openClients,
            child: Row(
              children: <Widget>[
                const IconTile(
                  icon: Icons.warning_amber_rounded,
                  tone: TileTone.red,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'متأخرات: ${overdueClients.length} عميل لسه مدفعوش',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        overdueClients.map((c) => c.name).join('، '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          color: Ui.muted(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const TrailingChevron(size: 14),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        // الملخصات الأربعة — أهم حاجة بيبص عليها كل يوم.
        Row(
          children: <Widget>[
            Expanded(
              child: _summaryCard(
                context,
                'المتبقي عند العملاء',
                formatMoney(totals.remaining, symbol: state.currencySymbol),
                Icons.account_balance_wallet,
                TileTone.red,
                onTap: _openClients,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _summaryCard(
                context,
                'فواتير الشهر (${monthInvoices.count})',
                formatMoney(monthInvoices.total, symbol: state.currencySymbol),
                Icons.receipt_long,
                TileTone.blue,
                onTap: _openInvoices,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _summaryCard(
                context,
                'عدد العملاء',
                '${state.accountClients.length} عميل',
                Icons.people_alt,
                TileTone.green,
                onTap: _openClients,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _summaryCard(
                context,
                'خامات على العملاء',
                formatMoney(materialsTotal, symbol: state.currencySymbol),
                Icons.inventory_2,
                TileTone.amber,
                onTap: _openMaterials,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        // الأزرار الثلاثة: كل واحد بيعمل حاجة واحدة، بدل 6 كروت
        // «ابدأ بسرعة» + زرار عايم بيعملوا نفس الحاجات.
        Row(
          children: <Widget>[
            Expanded(
              child: _actionButton(
                context,
                label: 'فاتورة جديدة',
                icon: Icons.receipt_long,
                primary: true,
                onTap: _newInvoiceSheet,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _actionButton(
                context,
                label: 'تسجيل دفعة',
                icon: Icons.payments,
                onTap: _recordPayment,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _actionButton(
                context,
                label: 'كشف خامات',
                icon: Icons.inventory_2,
                onTap: _openMaterials,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const SectionHeading(title: 'قوائم'),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Column(
            children: <Widget>[
              _row(
                context,
                icon: Icons.menu_book,
                tone: TileTone.blue,
                title: 'نوتة العملاء',
                subtitle: '${state.accountClients.length} عميل — رصيد وفلترة',
                divider: false,
                onTap: _openClients,
              ),
              _row(
                context,
                icon: Icons.receipt_long,
                tone: TileTone.blue,
                title: 'الفواتير',
                subtitle: '${state.invoices.length} فاتورة — نقاط وبنود',
                onTap: _openInvoices,
              ),
              _row(
                context,
                icon: Icons.inventory_2,
                tone: TileTone.amber,
                title: 'كشوف الخامات',
                subtitle:
                    '${state.materialsLists.length} كشف — للطباعة أو على الحساب',
                onTap: _openMaterials,
              ),
              _row(
                context,
                icon: Icons.bar_chart,
                tone: TileTone.green,
                title: 'التقارير',
                subtitle: 'شهري وحسب العميل',
                onTap: _openReports,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SectionHeading(
          title: 'آخر الفواتير',
          actionLabel: state.invoices.isEmpty ? null : 'عرض الكل',
          onAction: state.invoices.isEmpty ? null : _openInvoices,
        ),
        const SizedBox(height: 10),
        if (latestInvoices.isEmpty)
          AppCard(
            child: Row(
              children: <Widget>[
                const IconTile(
                  icon: Icons.receipt_long,
                  tone: TileTone.blue,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'لسه مفيش فواتير — ابدأ بـ«فاتورة جديدة» من فوق',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      color: Ui.muted(context),
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: <Widget>[
                for (var i = 0; i < latestInvoices.length; i++)
                  _invoiceRow(context, latestInvoices[i],
                      divider: i != latestInvoices.length - 1),
              ],
            ),
          ),
        const SizedBox(height: 22),
        const SectionHeading(title: 'شغل ومشاريع'),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Column(
            children: <Widget>[
              _row(
                context,
                icon: Icons.play_lesson,
                tone: TileTone.blue,
                title: 'شغلاتي الجارية',
                subtitle: state.jobs.isEmpty
                    ? 'خطة مرتبة من الاتفاق لحد التسليم'
                    : '${state.jobs.length} شغلانة — من الاتفاق للتسليم',
                divider: false,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => JobsPage(state: state),
                  ),
                ),
              ),
              _row(
                context,
                icon: Icons.business_center,
                tone: TileTone.amber,
                title: 'مشاريعي',
                subtitle: state.savedProjects.isEmpty
                    ? 'المشاريع المحفوظة بحاسباتها'
                    : '${state.savedProjects.length} مشروع محفوظ',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProjectsPage(state: state),
                  ),
                ),
              ),
              _row(
                context,
                icon: Icons.construction,
                tone: TileTone.green,
                title: 'معالج التأسيس',
                subtitle: 'خطوة بخطوة: علب، سحب، لوحة، اختبار',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => FoundingPage(state: state),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    TileTone tone, {
    VoidCallback? onTap,
  }) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconTile(icon: icon, tone: tone, size: 30),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11.5,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: Ui.muted(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Ui.isDark(context)
                  ? Colors.white
                  : const Color(0xFF0B1524),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(
    BuildContext context, {
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool primary = false,
  }) {
    final dark = Ui.isDark(context);
    final bg = primary
        ? (dark ? const Color(0xFF2C6BE0) : AppColors.primary)
        : Ui.surface(context);
    final fg = primary
        ? Colors.white
        : (dark ? Colors.white : const Color(0xFF0B1524));
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          height: 92,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 24, color: primary ? Colors.white : AppColors.primaryText(context)),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context, {
    required IconData icon,
    required TileTone tone,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool divider = true,
  }) {
    return Column(
      children: <Widget>[
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: <Widget>[
                IconTile(icon: icon, tone: tone, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Ui.isDark(context)
                              ? Colors.white
                              : const Color(0xFF0B1524),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          color: Ui.muted(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const TrailingChevron(size: 14),
              ],
            ),
          ),
        ),
        if (divider) Divider(height: 1, color: Ui.line(context)),
      ],
    );
  }

  Widget _invoiceRow(BuildContext context, Invoice invoice,
      {required bool divider}) {
    final state = widget.state;
    final client = state.accountClients
        .where((c) => c.id == invoice.clientId)
        .firstOrNull;
    final job = invoice.jobId == null
        ? null
        : state.accountJobs.where((j) => j.id == invoice.jobId).firstOrNull;
    final remaining =
        job == null ? invoice.total : jobRemaining(job, state.accountPayments);
    return Column(
      children: <Widget>[
        InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => InvoiceDetailPage(
                state: state,
                invoice: invoice,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: <Widget>[
                IconTile(
                  icon: invoice.kind == 'items'
                      ? Icons.list_alt
                      : Icons.calculate,
                  tone: TileTone.blue,
                  size: 40,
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
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Ui.isDark(context)
                              ? Colors.white
                              : const Color(0xFF0B1524),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${invoice.kindTitle} — ${formatDateIso(invoice.date)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      remaining > 0
                          ? 'متبقٍّ ${formatMoney(remaining, symbol: state.currencySymbol)}'
                          : 'مخلّصة',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11,
                        color: remaining > 0
                            ? AppColors.danger
                            : AppColors.success,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (divider) Divider(height: 1, color: Ui.line(context)),
      ],
    );
  }
}
