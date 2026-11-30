// reports_page.dart — لوحة تقارير قسم الحسابات:
// تقرير شهري (شغلانات الشهر + المحصّل + المتبقي) وتقرير حسب
// العميل (كل شغلاناته ودفعاته ورصيده)، مع فلترة بالشهر والعميل.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/accounts.dart';
import '../../core/calculator.dart';
import 'client_detail_page.dart';

/// صفحة التقارير.
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, required this.state});
  final AppState state;

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  String? _month;
  String? _clientId;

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

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final months = availableMonths(state.accountJobs, state.accountPayments);
    final month = _month ?? (months.isEmpty ? todayIso().substring(0, 7) : months.first);
    final report = monthlyReport(
        state.accountJobs, state.accountPayments, month);
    final monthJobs = state.accountJobs
        .where((j) => j.date.startsWith(month))
        .toList();
    final monthPayments = state.accountPayments
        .where((p) => p.date.startsWith(month))
        .toList();
    final selectedClient = _clientId == null
        ? null
        : state.accountClients
            .where((c) => c.id == _clientId)
            .firstOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('التقارير')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          const Text('التقرير الشهري',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: months.contains(month) ? month : null,
            decoration: const InputDecoration(
              labelText: 'الشهر',
              border: OutlineInputBorder(),
            ),
            items: months
                .map((m) => DropdownMenuItem<String>(
                      value: m,
                      child: Text(_monthLabel(m)),
                    ))
                .toList(),
            onChanged: (value) => setState(() => _month = value),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppColors.primary,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'شغلانات الشهر: ${report.jobCount}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    'المتفق عليه في الشهر: ${formatMoney(report.agreed, symbol: state.currencySymbol)}',
                    style: const TextStyle(color: Colors.white),
                  ),
                  Text(
                    'المحصّل في الشهر: ${formatMoney(report.collected, symbol: state.currencySymbol)}',
                    style: const TextStyle(color: Colors.white),
                  ),
                  Text(
                    'المتبقي على شغلانات الشهر: ${formatMoney(report.remaining, symbol: state.currencySymbol)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (monthJobs.isEmpty && monthPayments.isEmpty)
            const Card(
              child: ListTile(
                title: Text('لا توجد شغلانات أو دفعات في هذا الشهر'),
              ),
            ),
          ...monthJobs.map((job) {
            final client = state.accountClients
                .where((c) => c.id == job.clientId)
                .firstOrNull;
            return Card(
              child: ListTile(
                leading: const Icon(Icons.work, color: AppColors.primary),
                title: Text(job.description),
                subtitle: Text(
                    '${client?.name ?? ''} — ${job.type.title} — ${formatDateIso(job.date)} — ${job.status.title}'),
                trailing: Text(
                  formatMoney(job.agreedPrice,
                      symbol: state.currencySymbol),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            );
          }),
          ...monthPayments.map((payment) {
            final client = state.accountClients
                .where((c) => c.id == payment.clientId)
                .firstOrNull;
            return Card(
              child: ListTile(
                leading: const Icon(Icons.payments, color: AppColors.success),
                title: Text(
                    'دفعة ${formatMoney(payment.amount, symbol: state.currencySymbol)}'),
                subtitle: Text(
                    '${client?.name ?? ''} — ${formatDateIso(payment.date)} — ${payment.method.title}'),
              ),
            );
          }),
          const SizedBox(height: 20),
          const Text('تقرير حسب العميل',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _clientId,
            decoration: const InputDecoration(
              labelText: 'اختار عميلاً',
              border: OutlineInputBorder(),
            ),
            items: state.accountClients
                .map((c) => DropdownMenuItem<String>(
                      value: c.id,
                      child: Text(c.name),
                    ))
                .toList(),
            onChanged: (value) => setState(() => _clientId = value),
          ),
          const SizedBox(height: 12),
          if (selectedClient != null) ...<Widget>[
            Builder(
              builder: (context) {
                final jobs = state.jobsForClient(selectedClient.id);
                final payments =
                    state.paymentsForClient(selectedClient.id);
                final agreed = agreedTotalFor(jobs) +
                    materialsTotalFor(
                        selectedClient.id, state.materialsLists);
                final collected = paidTotalFor(payments);
                final remaining = remainingFor(agreed, collected);
                return Card(
                  color: AppColors.infoBg(context),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          selectedClient.name,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                        Text(
                            'التليفون: ${selectedClient.phone.isEmpty ? '—' : selectedClient.phone}'),
                        if (selectedClient.address.isNotEmpty)
                          Text('العنوان: ${selectedClient.address}'),
                        const Divider(),
                        Text(
                            'عدد الشغلانات: ${jobs.length} • عدد الدفعات: ${payments.length}'),
                        Text(
                            'المتفق عليه: ${formatMoney(agreed, symbol: state.currencySymbol)}'),
                        Text(
                            'المستلم: ${formatMoney(collected, symbol: state.currencySymbol)}'),
                        Text(
                          'المتبقي: ${formatMoney(remaining, symbol: state.currencySymbol)}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ClientDetailPage(
                                    state: state, client: selectedClient),
                              ),
                            ),
                            icon: const Icon(Icons.open_in_new),
                            label: const Text('فتح ملف العميل'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            ...state.jobsForClient(selectedClient.id).map((job) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.work,
                        color: AppColors.primary),
                    title: Text(job.description),
                    subtitle: Text(
                        '${job.type.title} — ${formatDateIso(job.date)} — ${job.status.title}'),
                    trailing: Text(
                      formatMoney(job.agreedPrice,
                          symbol: state.currencySymbol),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                )),
            ...state.paymentsForClient(selectedClient.id).map((payment) =>
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.payments,
                        color: AppColors.success),
                    title: Text(formatMoney(payment.amount,
                        symbol: state.currencySymbol)),
                    subtitle: Text(
                        '${formatDateIso(payment.date)} — ${payment.method.title}'
                        '${payment.note.isNotEmpty ? ' — ${payment.note}' : ''}'),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}
