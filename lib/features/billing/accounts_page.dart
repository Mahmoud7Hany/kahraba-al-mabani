// ══ accounts_page.dart — نوتة العملاء ══
// بيعمل إيه: إجمالي المستحق والمحصّل والخامات، عميل جديد، بحث، كارت عميل، واستعادة نسخة احتياطية، وأرشيف المحذوفات.
// أهم اللي جواه: AccountsPage و_AccountsPageState وTrashPage (أرشيف المحذوفات).
// تعدّل إيه فين: ترتيب الكروت أو بيانات كارت العميل: من build هنا؛ منطق الحذف والاستعادة في accounts_common + app_state.
// بيعتمد على: app_state وaccounts.dart وbackup.dart وclient_detail_page وpayment_sheet وreports_page.

// accounts_page.dart — «نوتة العملاء»: إجمالي المستحق والمحصّل
// والخامات المتبقية، عميل جديد، تصدير نسخة، بحث، كارت عميل
// (تليفون، عدد الحركات، المقدم المستلم)، استعادة نسخة احتياطية،
// وتحذير ظاهر لو لم تُعمل نسخة احتياطية بعد. وأرشيف المحذوفات.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/accounts.dart';
import '../../core/backup.dart';
import '../../core/calculator.dart';
import 'accounts_common.dart';
import 'client_detail_page.dart';
import 'payment_sheet.dart';
import 'reports_page.dart';
import '../../app/ui.dart';
import '../../core/counts.dart';

/// أول 10 حروف من نص تاريخ (yyyy-MM-dd) بلا ما ترمي لو النص أقصر.
String _firstTen(String value) =>
    value.length >= 10 ? value.substring(0, 10) : value;

/// نوتة العملاء.
class AccountsPage extends StatefulWidget {
  const AccountsPage({super.key, required this.state});
  final AppState state;

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  final TextEditingController _searchController = TextEditingController();
  ClientStatus? _statusFilter;

  /// كنترولر حوار الاستيراد بيتكنسل في dispose بتاع الصفحة — مش بعد
  /// await showDialog والحوار لسه بيتقفل (كان بيوقع used after disposed).
  TextEditingController? _importController;

  @override
  void dispose() {
    _searchController.dispose();
    _importController?.dispose();
    super.dispose();
  }

  Future<void> _exportBackup() async {
    final state = widget.state;
    final json = state.fullBackupJsonString();
    await Clipboard.setData(ClipboardData(text: json));
    state.setAccountsBackupAt(DateTime.now().toIso8601String());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('النسخة الاحتياطية الكاملة اتنسخت — احفظها في ملف')),
    );
    setState(() {});
  }

  Future<void> _importBackup() async {
    final state = widget.state;
    final importController = _importController ??= TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('دمج نسخة احتياطية (بتضيف الناقص بس)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'الصق نص النسخة الاحتياطية. الدمج آمن: '
                'تُضاف العناصر غير الموجودة فقط، ولا يُمسح أي عنصر حالي.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: importController,
                decoration: const InputDecoration(
                  labelText: 'نص النسخة الاحتياطية',
                  border: OutlineInputBorder(),
                ),
                maxLines: 6,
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
            child: const Text('دمج'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final parsed = parseAccountsBackup(importController.text);
    if (!mounted) return;
    if (parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('الملف ده مش نسخة احتياطية صحيحة')),
      );
      return;
    }
    // عناصر يتيمة في الملف اللي بيتدمج (بتشاور على عميل أو شغلانة مش
    // موجودة فيه): بنقول للمستخدم بالأرقام وبنسأله. الدمج نفسه مش
    // بيمسح حاجة، بس العنصر اليتيم بيدخل من غير صاحب — فالقرار له.
    var clients = parsed.clients;
    var jobs = parsed.jobs;
    var payments = parsed.payments;
    var invoices = parsed.invoices;
    var materials = parsed.materials;
    final upgraded = upgradeLegacyBackup(importController.text);
    if (upgraded != null) {
      final orphans = countOrphans(upgraded);
      if (orphans.any) {
        final clean = await askPruneOrphans(context, orphans);
        if (!mounted || clean == null) return;
        if (clean) {
          final pruned = pruneOrphans(upgraded);
          clients = pruned.clients;
          jobs = pruned.jobs;
          payments = pruned.payments;
          invoices = pruned.invoices;
          materials = pruned.materials;
        }
      }
    }
    state.importAccountsBackup(
      clients: clients,
      jobs: jobs,
      payments: payments,
      log: parsed.log,
      invoices: invoices,
      materials: materials,
      calcItems: parsed.calcItems,
      calcRooms: parsed.calcRooms,
      calcMode: parsed.calcMode,
      calcMeta: parsed.calcMeta,
      settings: parsed.settings,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تمت استعادة النسخة الاحتياطية')),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final totals = accountsTotals(
      state.accountJobs,
      state.accountPayments,
      materials: state.materialsLists,
    );
    final materialsTotal = supplierMaterialsTotal(state.materialsLists);
    final clients = filterClients(
      state.accountClients,
      state.accountJobs,
      state.accountPayments,
      query: _searchController.text,
      status: _statusFilter,
      materials: state.materialsLists,
    );
    return Scaffold(
      appBar: BrandAppBar(showBack: true, title: 'نوتة العملاء',
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.archive),
            tooltip: 'أرشيف المحذوفات',
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TrashPage(state: state),
                ),
              );
              setState(() {});
            },
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'التقارير',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ReportsPage(state: state),
              ),
            ),
          ),
        ],),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await showNewClientDialog(context, state);
          setState(() {});
        },
        icon: const Icon(Icons.person_add),
        label: const Text('عميل جديد'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          if (state.accountsBackupAt == null)
            Card(
              color: AppColors.warningBg(context),
              child: ListTile(
                leading: const Icon(Icons.warning,
                    color: AppColors.warning),
                title: const Text(
                  'لم يتم إنشاء نسخة احتياطية بعد',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                    'بيانات عملائك محفوظة على جهازك فقط — اعمل نسخة احتياطية الآن لتحميها.'),
                trailing: TextButton(
                  onPressed: _exportBackup,
                  child: const Text('نسخة الآن'),
                ),
              ),
            ),
          if (state.accountsBackupAt == null) const SizedBox(height: 12),
          // الإجماليات
          Card(
            color: AppColors.primary,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'إجمالي المستحق: ${formatMoney(totals.agreed, symbol: state.currencySymbol)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'إجمالي المحصّل: ${formatMoney(totals.collected, symbol: state.currencySymbol)}',
                    style: const TextStyle(color: Colors.white),
                  ),
                  Text(
                    'إجمالي المتبقي: ${formatMoney(totals.remaining, symbol: state.currencySymbol)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                  Text(
                    'الخامات المتبقية على الحساب: ${formatMoney(materialsTotal, symbol: state.currencySymbol)}',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _exportBackup,
                  icon: const Icon(Icons.backup),
                  label: const Text('تصدير نسخة'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _importBackup,
                  icon: const Icon(Icons.restore),
                  label: const Text('دمج نسخة'),
                ),
              ),
            ],
          ),
          if (state.accountsBackupAt != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'آخر نسخة احتياطية: ${formatDateIso(_firstTen(state.accountsBackupAt!))}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              labelText: 'ابحث بالاسم أو التليفون',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                _statusChip(null, 'الكل'),
                _statusChip(ClientStatus.balance, 'له رصيد'),
                _statusChip(ClientStatus.settled, 'مخلّص'),
                _statusChip(ClientStatus.overdue, 'متأخر'),
              ],
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'متأخر: بقاله أكتر من 30 يوم وفيه فلوس لسه متحصّلتش.',
            style: TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 8),
          if (clients.isEmpty)
            const Card(
              child: ListTile(
                title: Text('لا يوجد عملاء مطابقون — أضف عميلاً جديداً'),
              ),
            ),
          ...clients.map((client) {
            final jobs = state.jobsForClient(client.id);
            final payments = state.paymentsForClient(client.id);
            final remaining = clientRemaining(
              jobs,
              payments,
              materials: state.materialsLists,
              clientId: client.id,
            );
            final paid = paidTotalFor(payments);
            final status = clientStatus(jobs, payments,
                materials: state.materialsLists, clientId: client.id);
            final moves = jobs.length + payments.length;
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
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(client.phone.isEmpty ? 'بلا تليفون' : client.phone),
                    Text(
                      'الحركات: $moves · المقدم المستلم: ${formatMoney(paid, symbol: state.currencySymbol)}',
                    ),
                  ],
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      'متبقٍّ ${formatMoney(remaining, symbol: state.currencySymbol)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: remaining > 0
                            ? AppColors.danger
                            : AppColors.success,
                      ),
                    ),
                    Text(
                      status.title,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ClientDetailPage(state: state, client: client),
                    ),
                  );
                  setState(() {});
                },
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _statusChip(ClientStatus? status, String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _statusFilter == status,
        onSelected: (_) => setState(() => _statusFilter = status),
      ),
    );
  }
}

/// أرشيف المحذوفات: عناصر محذوفة قابلة للاستعادة 30 يوماً.
class TrashPage extends StatefulWidget {
  const TrashPage({super.key, required this.state});
  final AppState state;

  @override
  State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final entries = state.accountTrash;
    return Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'أرشيف المحذوفات'),
      body: entries.isEmpty
          ? const Center(
              child: Text('الأرشيف فارغ — لا عناصر محذوفة'),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                final daysLeft = trashDaysLeft(entry.deletedAt);
                final label = entry.kind == 'client'
                    ? () {
                        final c = entry.data['client'];
                        if (c is Map<String, dynamic>) {
                          return 'عميل: ${c['name'] ?? ''}';
                        }
                        return 'عميل محذوف';
                      }()
                    : () {
                        final j = entry.data['job'];
                        if (j is Map<String, dynamic>) {
                          return 'شغلانة: ${j['description'] ?? ''}';
                        }
                        return 'شغلانة محذوفة';
                      }();
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.delete,
                        color: AppColors.danger),
                    title: Text(label),
                    subtitle: Text(
                      'حُذف في ${formatDateIso(_firstTen(entry.deletedAt))} — '
                      'يتبقى ${daysPhrase(daysLeft)} للاستعادة',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        TextButton(
                          onPressed: () async {
                            final ok =
                                state.restoreTrashEntry(entry.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(ok
                                    ? 'تمت الاستعادة'
                                    : 'تعذّرت الاستعادة — العميل الأصلي محذوف أيضاً'),
                              ),
                            );
                            setState(() {});
                          },
                          child: const Text('استعادة'),
                        ),
                        TextButton(
                          onPressed: () async {
                            final confirmed =
                                await confirmDeleteWithTyping(
                              context,
                              title: 'مسح نهائي؟',
                              message:
                                  'سيتم مسح هذا العنصر نهائياً من الأرشيف ولا يمكن استعادته.',
                            );
                            if (confirmed) {
                              state.deleteTrashPermanently(entry.id);
                              setState(() {});
                            }
                          },
                          child: const Text(
                            'مسح نهائي',
                            style: TextStyle(color: AppColors.danger),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
