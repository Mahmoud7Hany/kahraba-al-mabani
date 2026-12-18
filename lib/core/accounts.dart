// ══ accounts.dart — الطبقة المالية (عملاء وشغلانات ودفعات) ══
// بيعمل إيه: النماذج والدوال النقية للحسابات: عميل ← شغلانات ← دفعات، والمتبقي = المتفق عليه − المستلم (مايقلّش عن صفر).
// أهم اللي جواه: AccountClient وClientJob وAccountPayment وInvoice وMaterialsList وTrashEntry وChangeLogEntry، ودوال الحساب (agreedTotalFor / paidTotalFor / remainingFor) ودوال JSON.
// تعدّل إيه فين: أي حقل جديد في العميل أو الشغلانة أو الدفعة: هنا في الموديل + دوال toJson/fromJson + core/backup.dart؛ أي قاعدة حساب جديدة تتكتب هنا كدالة نقية عشان تتختبر.
// بيعتمد على: core/calculator.dart وnormalize.dart، وبيستخدمه app_state وبكل شاشات lib/features/billing.

// accounts.dart — قسم «الحسابات»: الطبقة المالية فوق حاسب الغرف
// (دوال نقية قابلة للاختبار).
// عميل -> شغلانات (تأسيس/تشطيب/صيانة) -> دفعات (نقدي/تحويل).
// المتبقي = المتفق عليه - المستلم (لا يقل عن صفر أبداً).
// كل شيء محلي وأوفلاين؛ لا فايربيز ولا سيرفر.
// قاعدة الحفظ الدائم: حذف العميل ينقله لأرشيف محذوفات 30 يوماً
// قابل للاستعادة، وكل تغيير في مبلغ أو اتفاق يُسجَّل في سجل
// التغييرات. لا تُمسح بيانات مستخدم أبداً إلا بهذه الآلية.
import 'dart:convert';
import 'calculator.dart';
import 'normalize.dart';

/// مدة الأرشيف: المحذوفات قابلة للاستعادة 30 يوماً ثم تُمسح نهائياً.
const int trashRetentionDays = 30;

/// قاعدة التطبيق لتعريف «متأخر» (ليست معلومة خارجية):
/// عميل عليه متبقٍّ، وله شغلانة بمتبقٍّ مرّ على تاريخها أكثر من
/// 30 يوماً. تُعرض هذه القاعدة في الواجهة بجانب الفلتر.
const int overdueAfterDays = 30;

/// نوع الشغلانة.
enum JobType {
  founding,
  finishing,
  maintenance,
}

extension JobTypeId on JobType {
  String get id => switch (this) {
        JobType.founding => 'founding',
        JobType.finishing => 'finishing',
        JobType.maintenance => 'maintenance',
      };

  String get title => switch (this) {
        JobType.founding => 'تأسيس',
        JobType.finishing => 'تشطيب',
        JobType.maintenance => 'صيانة',
      };
}

JobType jobTypeFromId(String? id) => switch (id) {
      'finishing' => JobType.finishing,
      'maintenance' => JobType.maintenance,
      _ => JobType.founding,
    };

/// حالة الشغلانة.
enum JobStatus {
  ongoing,
  done,
}

extension JobStatusId on JobStatus {
  String get id => switch (this) {
        JobStatus.ongoing => 'ongoing',
        JobStatus.done => 'done',
      };

  String get title => switch (this) {
        JobStatus.ongoing => 'جاري',
        JobStatus.done => 'مكتمل',
      };
}

JobStatus jobStatusFromId(String? id) =>
    id == 'done' ? JobStatus.done : JobStatus.ongoing;

/// طريقة الدفع.
enum PaymentMethod {
  cash,
  transfer,
}

extension PaymentMethodId on PaymentMethod {
  String get id => switch (this) {
        PaymentMethod.cash => 'cash',
        PaymentMethod.transfer => 'transfer',
      };

  String get title => switch (this) {
        PaymentMethod.cash => 'نقدي',
        PaymentMethod.transfer => 'تحويل',
      };
}

PaymentMethod paymentMethodFromId(String? id) =>
    id == 'transfer' ? PaymentMethod.transfer : PaymentMethod.cash;

/// حالة العميل المالية (للفلترة).
enum ClientStatus {
  settled,
  balance,
  overdue,
}

extension ClientStatusTitle on ClientStatus {
  String get title => switch (this) {
        ClientStatus.settled => 'مخلّص',
        ClientStatus.balance => 'له رصيد',
        ClientStatus.overdue => 'متأخر',
      };
}

/// اتفاق مؤرخ مع العميل (نص الاتفاق + تاريخه).
class Agreement {
  Agreement({required this.date, required this.text});

  factory Agreement.fromJson(Map<String, dynamic> json) => Agreement(
        date: json['date'] as String? ?? '',
        text: json['text'] as String? ?? '',
      );

  /// التاريخ بصيغة ISO (yyyy-MM-dd).
  final String date;
  final String text;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'date': date,
        'text': text,
      };
}

/// عميل في قسم الحسابات.
class AccountClient {
  AccountClient({
    required this.id,
    required this.name,
    this.phone = '',
    this.address = '',
    this.notes = '',
    List<Agreement>? agreements,
    required this.createdAt,
    required this.updatedAt,
  }) : agreements = agreements ?? <Agreement>[];

  factory AccountClient.fromJson(Map<String, dynamic> json) =>
      AccountClient(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        address: json['address'] as String? ?? '',
        notes: json['notes'] as String? ?? '',
        agreements: (json['agreements'] as List? ?? <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(Agreement.fromJson)
            .toList(),
        createdAt: json['createdAt'] as String? ?? '',
        updatedAt: json['updatedAt'] as String? ?? '',
      );

  final String id;
  String name;
  String phone;
  String address;
  String notes;
  final List<Agreement> agreements;
  final String createdAt;
  String updatedAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'phone': phone,
        'address': address,
        'notes': notes,
        'agreements': agreements.map((a) => a.toJson()).toList(),
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };
}

/// شغلانة واحدة لعميل: وصفها وتاريخها ونوعها وسعرها المتفق عليه
/// وحالتها، مع ربط اختياري بتقدير حاسب الغرف (عدد النقاط والسعر
/// وسطور الفاتورة لقطةً وقت الربط).
class ClientJob {
  ClientJob({
    required this.id,
    required this.clientId,
    required this.description,
    required this.date,
    required this.type,
    required this.agreedPrice,
    required this.status,
    this.linkedPoints = 0,
    this.linkedTotal = 0,
    List<InvoiceLine>? linkedLines,
    this.linkedAt = '',
  }) : linkedLines = linkedLines ?? <InvoiceLine>[];

  factory ClientJob.fromJson(Map<String, dynamic> json) => ClientJob(
        id: json['id'] as String? ?? '',
        clientId: json['clientId'] as String? ?? '',
        description: json['description'] as String? ?? '',
        date: json['date'] as String? ?? '',
        type: jobTypeFromId(json['type'] as String?),
        agreedPrice: toSafeMoney(json['agreedPrice']),
        status: jobStatusFromId(json['status'] as String?),
        linkedPoints: toSafeQty(json['linkedPoints']),
        linkedTotal: toSafeMoney(json['linkedTotal']),
        linkedLines: (json['linkedLines'] as List? ?? <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(InvoiceLine.fromJson)
            .toList(),
        linkedAt: json['linkedAt'] as String? ?? '',
      );

  final String id;
  final String clientId;
  String description;

  /// تاريخ الشغلانة بصيغة ISO (yyyy-MM-dd).
  String date;
  JobType type;

  /// السعر المتفق عليه بالجنيه.
  double agreedPrice;
  JobStatus status;

  /// الربط بحاسب الغرف: عدد النقاط وإجمالي التقدير وسطور الفاتورة.
  int linkedPoints;
  double linkedTotal;
  final List<InvoiceLine> linkedLines;
  String linkedAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'clientId': clientId,
        'description': description,
        'date': date,
        'type': type.id,
        'agreedPrice': agreedPrice,
        'status': status.id,
        'linkedPoints': linkedPoints,
        'linkedTotal': linkedTotal,
        'linkedLines': linkedLines.map((l) => l.toJson()).toList(),
        'linkedAt': linkedAt,
      };
}

/// دفعة مستلمة من عميل. [jobId] اختياري: إن وُجد تُخصم من
/// متبقي تلك الشغلانة، وإلا فهي دفعة عامة على حساب العميل.
class AccountPayment {
  AccountPayment({
    required this.id,
    required this.clientId,
    this.jobId,
    required this.date,
    required this.amount,
    required this.method,
    this.note = '',
  });

  factory AccountPayment.fromJson(Map<String, dynamic> json) =>
      AccountPayment(
        id: json['id'] as String? ?? '',
        clientId: json['clientId'] as String? ?? '',
        jobId: json['jobId'] as String?,
        date: json['date'] as String? ?? '',
        amount: toSafeMoney(json['amount']),
        method: paymentMethodFromId(json['method'] as String?),
        note: json['note'] as String? ?? '',
      );

  final String id;
  final String clientId;
  final String? jobId;

  /// تاريخ الدفعة بصيغة ISO (yyyy-MM-dd).
  final String date;
  final double amount;
  final PaymentMethod method;
  final String note;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'clientId': clientId,
        'jobId': jobId,
        'date': date,
        'amount': amount,
        'method': method.id,
        'note': note,
      };
}

/// قيد واحد في سجل تغييرات الحسابات (مبالغ واتفاقات وحذف).
class ChangeLogEntry {
  ChangeLogEntry({
    required this.id,
    required this.clientId,
    required this.dateTime,
    required this.summary,
  });

  factory ChangeLogEntry.fromJson(Map<String, dynamic> json) =>
      ChangeLogEntry(
        id: json['id'] as String? ?? '',
        clientId: json['clientId'] as String? ?? '',
        dateTime: json['dateTime'] as String? ?? '',
        summary: json['summary'] as String? ?? '',
      );

  final String id;
  final String clientId;

  /// وقت القيد بصيغة ISO (yyyy-MM-ddTHH:mm).
  final String dateTime;
  final String summary;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'clientId': clientId,
        'dateTime': dateTime,
        'summary': summary,
      };
}

/// عنصر محذوف في الأرشيف (عميل مع شغلاناته ودفعاته، أو شغلانة).
class TrashEntry {
  TrashEntry({
    required this.id,
    required this.kind,
    required this.data,
    required this.deletedAt,
  });

  factory TrashEntry.fromJson(Map<String, dynamic> json) => TrashEntry(
        id: json['id'] as String? ?? '',
        kind: json['kind'] as String? ?? '',
        data: (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{},
        deletedAt: json['deletedAt'] as String? ?? '',
      );

  final String id;

  /// 'client' أو 'job'.
  final String kind;

  /// لقطة JSON: للعميل {client, jobs, payments}، وللشغلانة {job}.
  final Map<String, dynamic> data;

  /// وقت الحذف بصيغة ISO.
  final String deletedAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'kind': kind,
        'data': data,
        'deletedAt': deletedAt,
      };
}

/// فاتورة: مستند محاسبي منشأ من معالج الفاتورة (بالنقاط أو ببنود
/// منفصلة)، ومرتبط بشغلانة في العادة (jobId) — فالمتبقي عليها
/// هو متبقي الشغلانة المربوطة، ومصدر الحقيقة المالية يبقى
/// الشغلانة لا الفاتورة (لا ازدواج في الحساب).
class Invoice {
  Invoice({
    required this.id,
    required this.clientId,
    this.jobId,
    required this.date,
    required this.kind,
    List<InvoiceLine>? lines,
    required this.total,
    required this.createdAt,
  }) : lines = lines ?? <InvoiceLine>[];

  factory Invoice.fromJson(Map<String, dynamic> json) => Invoice(
        id: json['id'] as String? ?? '',
        clientId: json['clientId'] as String? ?? '',
        jobId: json['jobId'] as String?,
        date: json['date'] as String? ?? '',
        kind: json['kind'] as String? ?? 'points',
        lines: (json['lines'] as List? ?? <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(InvoiceLine.fromJson)
            .toList(),
        total: toSafeMoney(json['total']),
        createdAt: json['createdAt'] as String? ?? '',
      );

  final String id;
  final String clientId;

  /// الشغلانة المربوطة (null للفاتورة بلا شغلانة).
  final String? jobId;

  /// تاريخ الفاتورة بصيغة ISO (yyyy-MM-dd).
  final String date;

  /// 'points' (بالنقاط — غرف) أو 'items' (بنود منفصلة).
  final String kind;
  final List<InvoiceLine> lines;

  /// إجمالي سطور الفاتورة لقطةً وقت الإنشاء.
  final double total;
  final String createdAt;

  String get kindTitle => kind == 'items' ? 'بنود' : 'نقاط';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'clientId': clientId,
        'jobId': jobId,
        'date': date,
        'kind': kind,
        'lines': lines.map((l) => l.toJson()).toList(),
        'total': total,
        'createdAt': createdAt,
      };
}

/// إجمالي سطور فاتورة.
double invoiceTotal(List<InvoiceLine> lines) =>
    lines.fold<double>(0, (a, l) => a + l.total);

/// خامة واحدة في كشف خامات.
class MaterialItem {
  MaterialItem({
    required this.name,
    required this.qty,
    this.brand = '',
    this.unitPrice,
  });

  factory MaterialItem.fromJson(Map<String, dynamic> json) =>
      MaterialItem(
        name: json['name'] as String? ?? '',
        qty: toSafeQty(json['qty']),
        brand: json['brand'] as String? ?? '',
        unitPrice: (json['unitPrice'] as num?)?.toDouble(),
      );

  final String name;

  /// الكمية (عدد صحيح).
  final int qty;
  final String brand;

  /// سعر الوحدة (null في وضع «الزبون هيشتريها بنفسه» — بلا أسعار).
  final double? unitPrice;

  double get total => qty * (unitPrice ?? 0);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'qty': qty,
        'brand': brand,
        'unitPrice': unitPrice,
      };
}

/// كشف خامات: قائمة خامات لعميل (أو بلا عميل)، بوضعين:
/// - 'supplier': أنا هجيبها للزبون — بأسعار، وتُسجَّل قيمتها
///   خامات على حساب العميل (تدخل في متبقيه).
/// - 'customer': الزبون هيشتريها بنفسه — بلا أسعار (طباعة/إرسال).
class MaterialsList {
  MaterialsList({
    required this.id,
    this.clientId,
    required this.date,
    this.note = '',
    required this.mode,
    List<MaterialItem>? items,
    required this.createdAt,
  }) : items = items ?? <MaterialItem>[];

  factory MaterialsList.fromJson(Map<String, dynamic> json) =>
      MaterialsList(
        id: json['id'] as String? ?? '',
        clientId: json['clientId'] as String?,
        date: json['date'] as String? ?? '',
        note: json['note'] as String? ?? '',
        mode: json['mode'] as String? ?? 'customer',
        items: (json['items'] as List? ?? <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(MaterialItem.fromJson)
            .toList(),
        createdAt: json['createdAt'] as String? ?? '',
      );

  final String id;
  final String? clientId;

  /// تاريخ الكشف بصيغة ISO (yyyy-MM-dd).
  final String date;
  String note;

  /// 'supplier' أو 'customer'.
  final String mode;
  final List<MaterialItem> items;
  final String createdAt;

  bool get isSupplier => mode == 'supplier';

  String get modeTitle =>
      isSupplier ? 'أنا هجيبها للزبون' : 'الزبون هيشتريها بنفسه';

  /// إجمالي قيمة الخامات (صفر في وضع الزبون — بلا أسعار).
  double get total =>
      isSupplier ? items.fold<double>(0, (a, i) => a + i.total) : 0;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'clientId': clientId,
        'date': date,
        'note': note,
        'mode': mode,
        'items': items.map((i) => i.toJson()).toList(),
        'createdAt': createdAt,
      };
}

// ------------------------------------------------------------------
// الرياضيات النقية
// ------------------------------------------------------------------

/// إجمالي المتفق عليه لشغلانات عميل (أو لقائمة شغلانات عامة).
double agreedTotalFor(List<ClientJob> jobs) =>
    jobs.fold<double>(0, (a, j) => a + toSafeMoney(j.agreedPrice));

/// إجمالي المستلم من دفعات (قائمة دفعات عامة).
double paidTotalFor(List<AccountPayment> payments) =>
    payments.fold<double>(0, (a, p) => a + toSafeMoney(p.amount));

/// المتبقي = المتفق عليه - المستلم، ولا يقل عن صفر أبداً.
double remainingFor(double agreed, double paid) =>
    (agreed - paid).clamp(0, double.infinity);

/// الزيادة المدفوعة فوق المتفق عليه (صفر لو ما فيش زيادة).
/// كانت بتضيع لأن المتبقي بيتقص عند صفر — دلوقتي بتنعرض «رصيد له».
double overpaidFor(double agreed, double paid) =>
    paid > agreed ? paid - agreed : 0;

/// إجمالي قيمة الخامات على حساب عميل (وضع «أنا هجيبها» فقط).
double materialsTotalFor(String clientId, List<MaterialsList> lists) =>
    lists
        .where((l) => l.clientId == clientId && l.isSupplier)
        .fold<double>(0, (a, l) => a + l.total);

/// إجمالي قيمة كل الخامات على حساب العملاء (للكارت الملخص).
double supplierMaterialsTotal(List<MaterialsList> lists) => lists
    .where((l) => l.isSupplier)
    .fold<double>(0, (a, l) => a + l.total);

/// المتبقي على عميل = (شغلاناته + خاماته على الحساب) - دفعاته.
double clientRemaining(
  List<ClientJob> jobs,
  List<AccountPayment> payments, {
  List<MaterialsList> materials = const <MaterialsList>[],
  String? clientId,
}) =>
    remainingFor(
      agreedTotalFor(jobs) +
          (clientId == null
              ? 0
              : materialsTotalFor(clientId, materials)),
      paidTotalFor(payments),
    );

/// المستلم المخصَّص لشغلانة معينة.
double jobReceived(String jobId, List<AccountPayment> payments) =>
    payments
        .where((p) => p.jobId == jobId)
        .fold<double>(0, (a, p) => a + toSafeMoney(p.amount));

/// المتبقي على شغلانة = سعرها المتفق عليه - دفعاتها المخصَّصة.
double jobRemaining(ClientJob job, List<AccountPayment> payments) =>
    remainingFor(job.agreedPrice, jobReceived(job.id, payments));

/// إجماليات القسم كله: المستحق (متفق الكل + خامات على الحساب)،
/// المحصّل، المتبقي.
({double agreed, double collected, double remaining}) accountsTotals(
  List<ClientJob> jobs,
  List<AccountPayment> payments, {
  List<MaterialsList> materials = const <MaterialsList>[],
}) {
  final agreed = agreedTotalFor(jobs) + supplierMaterialsTotal(materials);
  final collected = paidTotalFor(payments);
  return (
    agreed: agreed,
    collected: collected,
    remaining: remainingFor(agreed, collected),
  );
}

/// فواتير شهر معين: عددها وإجماليها. [month] بصيغة yyyy-MM.
({int count, double total}) invoicesForMonth(
    List<Invoice> invoices, String month) {
  final monthInvoices =
      invoices.where((i) => i.date.startsWith(month)).toList();
  return (
    count: monthInvoices.length,
    total: monthInvoices.fold<double>(0, (a, i) => a + i.total),
  );
}

/// حالة العميل المالية:
/// - مخلّص: متفق عليه أكبر من صفر والمتبقي صفر.
/// - متأخر: عليه متبقٍّ وله شغلانة بمتبقٍّ مرّ على تاريخها أكثر
///   من [overdueAfterDays] يوماً (قاعدة التطبيق).
/// - له رصيد: غير ذلك وعليه متبقٍّ.
/// - بلا شغلانات: يُعامل كمخلّص (لا رصيد عليه).
ClientStatus clientStatus(
  List<ClientJob> jobs,
  List<AccountPayment> payments, {
  DateTime? now,
  List<MaterialsList> materials = const <MaterialsList>[],
  String? clientId,
}) {
  final remaining = clientRemaining(jobs, payments,
      materials: materials, clientId: clientId);
  if (remaining <= 0) return ClientStatus.settled;
  final today = now ?? DateTime.now();
  // الدفعات العامة (بلا شغلانة) بتتخصم من أقدم شغلانة عليها متبقي — عشان
  // عميل دفع كل حاجة بدفعة عامة ما يظهرش «متأخر» بسبب شغلانة قديمة.
  var generalCredit = payments
      .where((p) => p.jobId == null)
      .fold<double>(0, (a, p) => a + toSafeMoney(p.amount));
  final ordered = <ClientJob>[...jobs]
    ..sort((a, b) => a.date.compareTo(b.date));
  for (final job in ordered) {
    var jobLeft = jobRemaining(job, payments);
    if (jobLeft <= 0) continue;
    if (generalCredit > 0) {
      final used = jobLeft < generalCredit ? jobLeft : generalCredit;
      generalCredit -= used;
      jobLeft -= used;
    }
    if (jobLeft <= 0) continue;
    final date = DateTime.tryParse(job.date);
    if (date == null) continue;
    if (today.difference(date).inDays > overdueAfterDays) {
      return ClientStatus.overdue;
    }
  }
  return ClientStatus.balance;
}

/// تقرير شهري: شغلانات الشهر (عددها ومتفقها)، والمحصّل في الشهر
/// (دفعات بتاريخ داخل الشهر)، والمتبقي الحالي على شغلانات الشهر.
/// [month] بصيغة yyyy-MM.
({int jobCount, double agreed, double collected, double remaining})
    monthlyReport(
  List<ClientJob> jobs,
  List<AccountPayment> payments,
  String month,
) {
  final monthJobs = jobs.where((j) => j.date.startsWith(month)).toList();
  final agreed = agreedTotalFor(monthJobs);
  final collected = payments
      .where((p) => p.date.startsWith(month))
      .fold<double>(0, (a, p) => a + toSafeMoney(p.amount));
  final remaining = monthJobs.fold<double>(
      0, (a, j) => a + jobRemaining(j, payments));
  // الدفعات العامة اللي اتستلمت في نفس الشهر بتتخصم من المتبقي — عشان
  // «المحصّل» و«المتبقي» في التقرير ما يتناقضوش مع بعض.
  final generalInMonth = payments
      .where((p) => p.jobId == null && p.date.startsWith(month))
      .fold<double>(0, (a, p) => a + toSafeMoney(p.amount));
  return (
    jobCount: monthJobs.length,
    agreed: agreed,
    collected: collected,
    remaining: remainingFor(remaining, generalInMonth),
  );
}

/// الشهور المتاحة في البيانات (yyyy-MM) مرتبة من الأحدث للأقدم.
List<String> availableMonths(
    List<ClientJob> jobs, List<AccountPayment> payments) {
  final months = <String>{};
  for (final j in jobs) {
    if (j.date.length >= 7) months.add(j.date.substring(0, 7));
  }
  for (final p in payments) {
    if (p.date.length >= 7) months.add(p.date.substring(0, 7));
  }
  final list = months.toList()..sort();
  return list.reversed.toList();
}

/// هل انتهت مدة الأرشيف (أكثر من 30 يوماً على الحذف)؟
bool trashExpired(String deletedAtIso, {DateTime? now}) {
  final deleted = DateTime.tryParse(deletedAtIso);
  if (deleted == null) return false;
  final today = now ?? DateTime.now();
  return today.difference(deleted).inDays > trashRetentionDays;
}

/// عدد الأيام المتبقية في الأرشيف قبل المسح النهائي.
int trashDaysLeft(String deletedAtIso, {DateTime? now}) {
  final deleted = DateTime.tryParse(deletedAtIso);
  if (deleted == null) return trashRetentionDays;
  final today = now ?? DateTime.now();
  final left = trashRetentionDays - today.difference(deleted).inDays;
  return left < 0 ? 0 : left;
}

/// فلترة العملاء: بحث بالاسم أو التليفون + حالة مالية.
List<AccountClient> filterClients(
  List<AccountClient> clients,
  List<ClientJob> jobs,
  List<AccountPayment> payments, {
  String query = '',
  ClientStatus? status,
  List<MaterialsList> materials = const <MaterialsList>[],
}) {
  final q = query.trim();
  return clients.where((c) {
    if (q.isNotEmpty &&
        !arabicContains(c.name, q) &&
        !c.phone.contains(q)) {
      return false;
    }
    if (status != null) {
      final clientJobs = jobs.where((j) => j.clientId == c.id).toList();
      final clientPayments =
          payments.where((p) => p.clientId == c.id).toList();
      if (clientStatus(clientJobs, clientPayments,
              materials: materials, clientId: c.id) !=
          status) return false;
    }
    return true;
  }).toList();
}

// ------------------------------------------------------------------
// النسخ الاحتياطي (JSON كامل: عملاء + شغلانات + دفعات + سجل)
// ------------------------------------------------------------------

/// نسخة احتياطية JSON كاملة لقسم الحسابات (v1: عملاء + شغلانات
/// + دفعات + سجل فقط — تُقبل عند الاستيراد).
String accountsBackupJson(
  List<AccountClient> clients,
  List<ClientJob> jobs,
  List<AccountPayment> payments,
  List<ChangeLogEntry> log,
) =>
    jsonEncode(<String, dynamic>{
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'clients': clients.map((c) => c.toJson()).toList(),
      'jobs': jobs.map((j) => j.toJson()).toList(),
      'payments': payments.map((p) => p.toJson()).toList(),
      'log': log.map((e) => e.toJson()).toList(),
    });

/// نسخة احتياطية كاملة (v2): كل الفواتير ونوتة العملاء وكشوف
/// الخامات والحاسب والإعدادات في ملف واحد.
String fullBackupJson({
  required List<AccountClient> clients,
  required List<ClientJob> jobs,
  required List<AccountPayment> payments,
  required List<ChangeLogEntry> log,
  required List<Invoice> invoices,
  required List<MaterialsList> materials,
  required List<CalcItem> calcItems,
  required List<CalcRoom> calcRooms,
  required String calcMode,
  required Map<String, dynamic> calcMeta,
  required Map<String, dynamic> settings,
}) =>
    jsonEncode(<String, dynamic>{
      'version': 2,
      'exportedAt': DateTime.now().toIso8601String(),
      'clients': clients.map((c) => c.toJson()).toList(),
      'jobs': jobs.map((j) => j.toJson()).toList(),
      'payments': payments.map((p) => p.toJson()).toList(),
      'log': log.map((e) => e.toJson()).toList(),
      'invoices': invoices.map((i) => i.toJson()).toList(),
      'materials': materials.map((m) => m.toJson()).toList(),
      'calcItems': calcItems.map((i) => i.toJson()).toList(),
      'calcRooms': calcRooms.map((r) => r.toJson()).toList(),
      'calcMode': calcMode,
      'calcMeta': calcMeta,
      'settings': settings,
    });

/// تحليل نسخة احتياطية (v1 أو v2). يرجع null لو الملف فاسد أو
/// ليس نسخة احتياطية.
({
  List<AccountClient> clients,
  List<ClientJob> jobs,
  List<AccountPayment> payments,
  List<ChangeLogEntry> log,
  List<Invoice> invoices,
  List<MaterialsList> materials,
  List<CalcItem> calcItems,
  List<CalcRoom> calcRooms,
  String? calcMode,
  Map<String, dynamic> calcMeta,
  Map<String, dynamic> settings,
})? parseAccountsBackup(String raw) {
  try {
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    if (decoded['version'] != 1 && decoded['version'] != 2) return null;
    if (decoded['clients'] is! List ||
        decoded['jobs'] is! List ||
        decoded['payments'] is! List) {
      return null;
    }
    final clients = (decoded['clients'] as List)
        .whereType<Map<String, dynamic>>()
        .map(AccountClient.fromJson)
        .where((c) => c.id.isNotEmpty && c.name.isNotEmpty)
        .toList();
    final jobs = (decoded['jobs'] as List)
        .whereType<Map<String, dynamic>>()
        .map(ClientJob.fromJson)
        .where((j) => j.id.isNotEmpty && j.clientId.isNotEmpty)
        .toList();
    final payments = (decoded['payments'] as List)
        .whereType<Map<String, dynamic>>()
        .map(AccountPayment.fromJson)
        .where((p) => p.id.isNotEmpty && p.clientId.isNotEmpty)
        .toList();
    final log = (decoded['log'] as List? ?? <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(ChangeLogEntry.fromJson)
        .where((e) => e.id.isNotEmpty)
        .toList();
    final invoices = (decoded['invoices'] as List? ?? <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(Invoice.fromJson)
        .where((i) => i.id.isNotEmpty && i.clientId.isNotEmpty)
        .toList();
    final materials = (decoded['materials'] as List? ?? <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(MaterialsList.fromJson)
        .where((m) => m.id.isNotEmpty)
        .toList();
    final calcItems = (decoded['calcItems'] as List? ?? <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(CalcItem.fromJson)
        .where((i) => i.id.isNotEmpty && i.name.isNotEmpty)
        .toList();
    final calcRooms = (decoded['calcRooms'] as List? ?? <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(CalcRoom.fromJson)
        .where((r) => r.id.isNotEmpty && r.name.isNotEmpty)
        .toList();
    return (
      clients: clients,
      jobs: jobs,
      payments: payments,
      log: log,
      invoices: invoices,
      materials: materials,
      calcItems: calcItems,
      calcRooms: calcRooms,
      calcMode: decoded['calcMode'] as String?,
      calcMeta: (decoded['calcMeta'] as Map<String, dynamic>?) ??
          <String, dynamic>{},
      settings: (decoded['settings'] as Map<String, dynamic>?) ??
          <String, dynamic>{},
    );
  } catch (_) {
    return null;
  }
}

// ------------------------------------------------------------------
// JSON (متسامح: أي بيانات فاسدة ترجع قائمة فارغة)
// ------------------------------------------------------------------

List<AccountClient> accountClientsFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return <AccountClient>[];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(AccountClient.fromJson)
        .where((c) => c.id.isNotEmpty && c.name.isNotEmpty)
        .toList();
  } catch (_) {
    return <AccountClient>[];
  }
}

String accountClientsToJson(List<AccountClient> clients) =>
    jsonEncode(clients.map((c) => c.toJson()).toList());

List<ClientJob> clientJobsFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return <ClientJob>[];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ClientJob.fromJson)
        .where((j) => j.id.isNotEmpty && j.clientId.isNotEmpty)
        .toList();
  } catch (_) {
    return <ClientJob>[];
  }
}

String clientJobsToJson(List<ClientJob> jobs) =>
    jsonEncode(jobs.map((j) => j.toJson()).toList());

List<AccountPayment> accountPaymentsFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return <AccountPayment>[];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(AccountPayment.fromJson)
        .where((p) => p.id.isNotEmpty && p.clientId.isNotEmpty)
        .toList();
  } catch (_) {
    return <AccountPayment>[];
  }
}

String accountPaymentsToJson(List<AccountPayment> payments) =>
    jsonEncode(payments.map((p) => p.toJson()).toList());

List<ChangeLogEntry> changeLogFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return <ChangeLogEntry>[];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ChangeLogEntry.fromJson)
        .where((e) => e.id.isNotEmpty)
        .toList();
  } catch (_) {
    return <ChangeLogEntry>[];
  }
}

String changeLogToJson(List<ChangeLogEntry> entries) =>
    jsonEncode(entries.map((e) => e.toJson()).toList());

List<TrashEntry> trashFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return <TrashEntry>[];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(TrashEntry.fromJson)
        .where((e) => e.id.isNotEmpty)
        .toList();
  } catch (_) {
    return <TrashEntry>[];
  }
}

String trashToJson(List<TrashEntry> entries) =>
    jsonEncode(entries.map((e) => e.toJson()).toList());

List<Invoice> invoicesFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return <Invoice>[];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(Invoice.fromJson)
        .where((i) => i.id.isNotEmpty && i.clientId.isNotEmpty)
        .toList();
  } catch (_) {
    return <Invoice>[];
  }
}

String invoicesToJson(List<Invoice> invoices) =>
    jsonEncode(invoices.map((i) => i.toJson()).toList());

List<MaterialsList> materialsListsFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return <MaterialsList>[];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(MaterialsList.fromJson)
        .where((m) => m.id.isNotEmpty)
        .toList();
  } catch (_) {
    return <MaterialsList>[];
  }
}

String materialsListsToJson(List<MaterialsList> lists) =>
    jsonEncode(lists.map((m) => m.toJson()).toList());
