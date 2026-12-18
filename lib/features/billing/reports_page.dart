// ══ reports_page.dart — التقارير ══
// بيعمل إيه: ملخص الأرقام: المستحق والمحصّل والخامات وحركة الشغل في فترة، بشكل تقرير مقروء.
// أهم اللي جواه: ReportsPage و_ReportsPageState.
// تعدّل إيه فين: أي رقم أو فترة أو شكل تقرير: من هنا؛ الحسابات نفسها من accounts.dart.
// بيعتمد على: accounts.dart وcalculator.dart وapp/ui.dart.

// تعديل 18/12/2026: تنفيذ التصميم المعتمد لشاشة التقارير — اختيار
// الشهر في كارت واحد، أربع بطاقات أرقام في شبكة 2×2 (شغلات الشهر /
// المتفق عليه / المحصل / المتبقي)، «حركة الشهر» كقائمة واحدة،
// و«تقرير حسب العميل» في الآخر. مفيش حذف لأي رقم أو قسم.
// تعديل 18/12/2026 (إصلاح عيب): قائمة «الشهر» بقت بتفتح دايماً —
// كانت بتفتح فاضية لما مفيش شغلانات أو دفعات في البيانات.
// reports_page.dart — لوحة تقارير قسم الحسابات:
// تقرير شهري (شغلانات الشهر + المحصّل + المتبقي) وتقرير حسب
// العميل (كل شغلاناته ودفعاته ورصيده)، مع فلترة بالشهر والعميل.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../app/ui.dart';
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

  /// لون خلفية بطاقة رقم حسب نوعها (فاتح/ليلي).
  Color _toneBg(TileTone tone) {
    final dark = Ui.isDark(context);
    switch (tone) {
      case TileTone.blue:
        return dark ? const Color(0xFF1B2A44) : const Color(0xFFE8EEFA);
      case TileTone.amber:
        return dark ? const Color(0xFF33280D) : const Color(0xFFFDF0D8);
      case TileTone.green:
        return dark ? const Color(0xFF14301D) : const Color(0xFFE7F5EC);
      case TileTone.red:
        return dark ? const Color(0xFF3A1A1A) : const Color(0xFFFDE8E8);
    }
  }

  Color _toneFg(TileTone tone) {
    final dark = Ui.isDark(context);
    switch (tone) {
      case TileTone.blue:
        return dark ? const Color(0xFF7FB0FF) : AppColors.primary;
      case TileTone.amber:
        return dark ? const Color(0xFFFFC94D) : const Color(0xFFB07A00);
      case TileTone.green:
        return dark ? const Color(0xFF6BD48C) : AppColors.success;
      case TileTone.red:
        return dark ? const Color(0xFFF08A8A) : AppColors.danger;
    }
  }

  Widget _statCard({
    required String label,
    required String value,
    required TileTone tone,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _toneBg(tone),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12,
                color: Ui.muted(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: _toneFg(tone),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickMonth(List<String> monthOptions, String month) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'اختار الشهر',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            ...monthOptions.map(
              (m) => ListTile(
                title: Text(_monthLabel(m)),
                trailing: m == month
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.of(context).pop(m),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice != null) setState(() => _month = choice);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final months = availableMonths(state.accountJobs, state.accountPayments);
    // تعديل 18/12/2026 (إصلاح عيب): لو مفيش شغلانات ولا دفعات كانت
    // القائمة بتفتح فاضية تماماً فمكانش فيه أي اختيار — الشهر الحالي
    // بقى موجود دايماً عشان القائمة تفتح وتعرض حاجة.
    final currentMonth = todayIso().substring(0, 7);
    final monthOptions =
        months.isEmpty ? <String>[currentMonth] : months;
    final month = _month ?? monthOptions.first;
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
      appBar: const BrandAppBar(title: 'التقارير', showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          // اختيار الشهر في كارت واحد بدل قائمة منسدلة فاضية.
          AppCard(
            onTap: () => _pickMonth(monthOptions, month),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: <Widget>[
                const IconTile(
                  icon: Icons.calendar_month,
                  tone: TileTone.blue,
                  size: 42,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'التقرير الشهري',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          color: Ui.muted(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _monthLabel(month),
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: Ui.isDark(context)
                              ? Colors.white
                              : const Color(0xFF0B1524),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.keyboard_arrow_down,
                    size: 20, color: Ui.muted(context)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // أربع بطاقات الأرقام في شبكة 2×2.
          Row(
            children: <Widget>[
              _statCard(
                label: 'شغلانات الشهر',
                value: '${report.jobCount}',
                tone: TileTone.blue,
              ),
              const SizedBox(width: 10),
              _statCard(
                label: 'المتفق عليه',
                value: formatMoney(report.agreed,
                    symbol: state.currencySymbol),
                tone: TileTone.amber,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              _statCard(
                label: 'المتبقي على الشهر',
                value: formatMoney(report.remaining,
                    symbol: state.currencySymbol),
                tone: TileTone.red,
              ),
              const SizedBox(width: 10),
              _statCard(
                label: 'المحصل في الشهر',
                value: formatMoney(report.collected,
                    symbol: state.currencySymbol),
                tone: TileTone.green,
              ),
            ],
          ),
          const SizedBox(height: 20),
          const SectionHeading(title: 'حركة الشهر'),
          const SizedBox(height: 10),
          if (monthJobs.isEmpty && monthPayments.isEmpty)
            const AppCard(
              child: Text(
                'لا توجد شغلانات أو دفعات في هذا الشهر',
                style: TextStyle(fontFamily: 'Cairo', fontSize: 13),
              ),
            )
          else
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              child: Column(
                children: <Widget>[
                  ...monthJobs.map((job) {
                    final client = state.accountClients
                        .where((c) => c.id == job.clientId)
                        .firstOrNull;
                    return _movementRow(
                      icon: Icons.work_outline,
                      tone: TileTone.amber,
                      title: job.description,
                      subtitle: '${client?.name ?? ''} · ${job.type.title}'
                          ' · ${job.status.title}',
                      amount: formatMoney(job.agreedPrice,
                          symbol: state.currencySymbol),
                      amountTone: null,
                    );
                  }),
                  ...monthPayments.map((payment) {
                    final client = state.accountClients
                        .where((c) => c.id == payment.clientId)
                        .firstOrNull;
                    return _movementRow(
                      icon: Icons.payments_outlined,
                      tone: TileTone.green,
                      title: 'دفعة',
                      subtitle: '${client?.name ?? ''} · ${payment.method.title}',
                      amount: formatMoney(payment.amount,
                          symbol: state.currencySymbol),
                      amountTone: AppColors.success,
                    );
                  }),
                ],
              ),
            ),
          const SizedBox(height: 20),
          const SectionHeading(title: 'تقرير حسب العميل'),
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: DropdownButtonFormField<String>(
              // العميل المختار ممكن يكون اتحذف من شاشة تانية — ممنوع
              // نمرّر قيمة مش موجودة في العناصر (Flutter بيرمي وقتها).
              value: state.accountClients.any((c) => c.id == _clientId)
                  ? _clientId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                hintText: 'اختار عميلاً لعرض تقريره',
                border: InputBorder.none,
                filled: false,
                prefixIcon: Icon(Icons.group_outlined),
              ),
              items: state.accountClients
                  .map((c) => DropdownMenuItem<String>(
                        value: c.id,
                        child: Text(c.name),
                      ))
                  .toList(),
              onChanged: (value) => setState(() => _clientId = value),
            ),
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
                            'عدد الشغلانات: ${jobs.length} · عدد الدفعات: ${payments.length}'),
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

  /// صف حركة واحدة داخل «حركة الشهر».
  Widget _movementRow({
    required IconData icon,
    required TileTone tone,
    required String title,
    required String subtitle,
    required String amount,
    Color? amountTone,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: <Widget>[
          IconTile(icon: icon, tone: tone, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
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
                    fontSize: 11.5,
                    color: Ui.muted(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            amount,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: amountTone ??
                  (Ui.isDark(context)
                      ? Colors.white
                      : const Color(0xFF0B1524)),
            ),
          ),
        ],
      ),
    );
  }
}
