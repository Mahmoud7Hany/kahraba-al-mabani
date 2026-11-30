// accounts_home_page.dart — رئيسية قسم الحسابات (تبويب الحاسب).
// كروت ملخص (المتبقي عند العملاء، فواتير الشهر، عدد العملاء،
// الخامات المتبقية)، وكروت «ابدأ بسرعة»، وآخر الفواتير، وتنبيه
// للمتأخرات. حاسب الغرف يُفتح من هنا ومن كروت البدء.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/accounts.dart';
import '../../core/calculator.dart';
import '../billing/billing_page.dart';
import 'accounts_page.dart';
import 'invoice_wizard_page.dart';
import 'invoices_page.dart';
import 'materials_page.dart';
import 'payment_sheet.dart';
import 'reports_page.dart';
import 'room_calculator_page.dart';

/// رئيسية الحسابات (تعيش داخل تبويب الحاسب كرئيسية له).
class AccountsHomePage extends StatefulWidget {
  const AccountsHomePage({super.key, required this.state});
  final AppState state;

  @override
  State<AccountsHomePage> createState() => _AccountsHomePageState();
}

class _AccountsHomePageState extends State<AccountsHomePage> {
  void _openQuickAdd() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.calculate,
                  color: AppColors.primary),
              title: const Text('فاتورة نقاط'),
              subtitle: const Text('غرف ونقاط من حاسب الغرف'),
              onTap: () {
                Navigator.of(context).pop();
                _openWizard('points');
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.list_alt, color: AppColors.primary),
              title: const Text('فاتورة بنود'),
              subtitle: const Text('بنود منفصلة — مثلاً تقفيل لوحة كبند واحد'),
              onTap: () {
                Navigator.of(context).pop();
                _openWizard('items');
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.inventory_2, color: AppColors.primary),
              title: const Text('كشف خامات'),
              subtitle: const Text('للطباعة أو على حسابي'),
              onTap: () {
                Navigator.of(context).pop();
                _openMaterials(null);
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_add, color: AppColors.primary),
              title: const Text('عميل جديد'),
              onTap: () async {
                Navigator.of(context).pop();
                await showNewClientDialog(context, widget.state);
                setState(() {});
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.payments, color: AppColors.primary),
              title: const Text('تسجيل دفعة'),
              onTap: () async {
                Navigator.of(context).pop();
                await showRecordPaymentSheet(context, widget.state);
                setState(() {});
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openWizard(String kind) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            InvoiceWizardPage(state: widget.state, initialKind: kind),
      ),
    );
  }

  void _openMaterials(MaterialsList? existing) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            MaterialsPage(state: widget.state, existing: existing),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
    final latestInvoices = state.invoices.take(5).toList();
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _openQuickAdd,
        tooltip: 'إضافة سريعة',
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          if (overdueClients.isNotEmpty)
            Card(
              color: AppColors.dangerBg(context),
              child: ListTile(
                leading: const Icon(Icons.warning,
                    color: AppColors.danger),
                title: Text(
                  'تنبيه متأخرات: ${overdueClients.length} عميل متأخر في الدفع',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  overdueClients.map((c) => c.name).join('، '),
                ),
                trailing: const Icon(Icons.arrow_back_ios, size: 16),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AccountsPage(state: state),
                  ),
                ),
              ),
            ),
          if (overdueClients.isNotEmpty) const SizedBox(height: 12),
          // كروت الملخص
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.6,
            children: <Widget>[
              _summaryCard(
                context,
                'المتبقي عند العملاء',
                formatMoney(totals.remaining,
                    symbol: state.currencySymbol),
                Icons.account_balance_wallet,
                AppColors.danger,
              ),
              _summaryCard(
                context,
                'فواتير الشهر (${monthInvoices.count})',
                formatMoney(monthInvoices.total,
                    symbol: state.currencySymbol),
                Icons.receipt_long,
                AppColors.primary,
              ),
              _summaryCard(
                context,
                'عدد العملاء',
                '${state.accountClients.length} عميل',
                Icons.people,
                AppColors.success,
              ),
              _summaryCard(
                context,
                'خامات على حساب العملاء',
                formatMoney(materialsTotal,
                    symbol: state.currencySymbol),
                Icons.inventory_2,
                AppColors.amber,
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'ابدأ بسرعة',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.2,
            children: <Widget>[
              _quickCard(
                context,
                'فاتورة بالنقاط',
                'غرف + لوحة + صواعد',
                Icons.calculate,
                () => _openWizard('points'),
              ),
              _quickCard(
                context,
                'فاتورة بنود',
                'بنود منفصلة',
                Icons.list_alt,
                () => _openWizard('items'),
              ),
              _quickCard(
                context,
                'كشف خامات',
                'للطباعة أو على حسابي',
                Icons.inventory_2,
                () => _openMaterials(null),
              ),
              _quickCard(
                context,
                'تسجيل دفعة',
                'نقدي أو تحويل',
                Icons.payments,
                () async {
                  await showRecordPaymentSheet(context, state);
                  setState(() {});
                },
              ),
              _quickCard(
                context,
                'حاسب الغرف',
                'غرف ونقاط وأسعار',
                Icons.home_work,
                () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('حاسب الغرف')),
                      body: RoomCalculatorPage(state: state),
                    ),
                  ),
                ),
              ),
              _quickCard(
                context,
                'حاسبة النقط والتكلفة',
                'مصنعية وتكلفة شغل',
                Icons.request_quote,
                () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BillingPage(state: state),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'آخر الفواتير',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => InvoicesPage(state: state),
                  ),
                ),
                child: const Text('عرض الكل'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (latestInvoices.isEmpty)
            const Card(
              child: ListTile(
                title: Text('لسه مفيش فواتير — ابدأ بفاتورة جديدة من فوق'),
              ),
            ),
          ...latestInvoices.map((invoice) {
            final client = state.accountClients
                .where((c) => c.id == invoice.clientId)
                .firstOrNull;
            final job = invoice.jobId == null
                ? null
                : state.accountJobs
                    .where((j) => j.id == invoice.jobId)
                    .firstOrNull;
            final remaining = job == null
                ? invoice.total
                : jobRemaining(job, state.accountPayments);
            return Card(
              child: ListTile(
                leading: Icon(
                  invoice.kind == 'items'
                      ? Icons.list_alt
                      : Icons.calculate,
                  color: AppColors.primary,
                ),
                title: Text(client?.name ?? 'عميل محذوف'),
                subtitle: Text(
                    '${invoice.kindTitle} — ${formatDateIso(invoice.date)}'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      formatMoney(invoice.total,
                          symbol: state.currencySymbol),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      remaining > 0
                          ? 'متبقٍّ ${formatMoney(remaining, symbol: state.currencySymbol)}'
                          : 'مخلّصة',
                      style: TextStyle(
                        fontSize: 12,
                        color: remaining > 0
                            ? AppColors.danger
                            : AppColors.success,
                      ),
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
          }),
          const SizedBox(height: 20),
          const Text(
            'الأقسام',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.book, color: AppColors.primary),
              title: const Text('نوتة العملاء'),
              subtitle: Text(
                  '${state.accountClients.length} عميل — بحث وفلترة وتقارير'),
              trailing: const Icon(Icons.arrow_back_ios, size: 16),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AccountsPage(state: state),
                ),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading:
                  const Icon(Icons.receipt_long, color: AppColors.primary),
              title: const Text('الفواتير وكشوف الخامات'),
              subtitle: Text(
                  '${state.invoices.length} فاتورة — ${state.materialsLists.length} كشف خامات'),
              trailing: const Icon(Icons.arrow_back_ios, size: 16),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => InvoicesPage(state: state),
                ),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.bar_chart, color: AppColors.primary),
              title: const Text('التقارير'),
              subtitle: const Text('شهري وحسب العميل'),
              trailing: const Icon(Icons.arrow_back_ios, size: 16),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ReportsPage(state: state),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickCard(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: <Widget>[
              Icon(icon, color: AppColors.primary, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(title,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(subtitle,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
