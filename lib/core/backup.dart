// backup.dart — النسخة الاحتياطية الكاملة (v3) للتطبيق كله:
// ملف واحد فيه العملاء والشغلانات والدفعات والفواتير وكشوف
// الخامات وسجل التغييرات والأرشيف، وحاسب الغرف (بنود وغرف
// وأسعار ونظام تسعير) ومدخلات الحاسبات، والإعدادات (المظهر
// وبيانات الفاتورة واللوجو والعملة)، والتقدم والعلامات،
// وبيانات التطبيق (نوع المشروع وخطط الشغل).
// التحليل صارم: أي خلل في البنية يرفض الملف كله (null) قبل
// أن يتغير أي شيء في البيانات الحالية.
import 'dart:convert';

import 'accounts.dart';
import 'calculator.dart';
import 'jobs.dart';
import 'projects.dart';

/// معرّف صيغة النسخة الاحتياطية.
const String backupFormatId = 'kahraba-backup';

/// إصدار الصيغة الحالي.
const int backupFormatVersion = 3;

/// اسم ملف النسخة الاحتياطية، وفيه التاريخ: kahraba-backup-2026-11-30.json
String backupFileName([DateTime? now]) {
  final d = now ?? DateTime.now();
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return 'kahraba-backup-$y-$m-$day.json';
}

/// كل بيانات النسخة الاحتياطية الكاملة (v3)، جاهزة للحفظ أو الاستعادة.
class FullBackupData {
  FullBackupData({
    required this.exportedAt,
    required this.clients,
    required this.jobs,
    required this.payments,
    required this.log,
    required this.invoices,
    required this.materials,
    required this.trash,
    required this.calcItems,
    required this.calcRooms,
    required this.calcMode,
    required this.calcMeta,
    required this.pointCounts,
    required this.pointPrices,
    required this.calcInputs,
    required this.lastEstimate,
    required this.billingForm,
    required this.invoiceTitle,
    required this.professionalName,
    required this.professionalPhone,
    required this.currencySymbol,
    required this.showLogoOnInvoice,
    required this.invoiceLogoBase64,
    required this.themePreference,
    required this.fontScale,
    required this.arabicDigits,
    required this.completed,
    required this.bookmarks,
    required this.lastRead,
    required this.checklists,
    required this.trainingScores,
    required this.maintenanceDone,
    required this.notes,
    required this.quizScores,
    required this.projectType,
    required this.rooms,
    required this.floors,
    required this.savedProjects,
    required this.activeProjectId,
    required this.withEarthing,
    required this.jobPlans,
    required this.onboardingDone,
  });

  final String exportedAt;
  final List<AccountClient> clients;
  final List<ClientJob> jobs;
  final List<AccountPayment> payments;
  final List<ChangeLogEntry> log;
  final List<Invoice> invoices;
  final List<MaterialsList> materials;
  final List<TrashEntry> trash;
  final List<CalcItem> calcItems;
  final List<CalcRoom> calcRooms;

  /// معرّف نظام التسعير: 'normal' أو 'old'.
  final String calcMode;
  final Map<String, dynamic> calcMeta;
  final Map<String, int> pointCounts;
  final Map<String, double> pointPrices;
  final Map<String, Map<String, double>> calcInputs;
  final Map<String, dynamic> lastEstimate;
  final Map<String, dynamic> billingForm;

  final String invoiceTitle;
  final String professionalName;
  final String professionalPhone;
  final String currencySymbol;
  final bool showLogoOnInvoice;
  final String? invoiceLogoBase64;
  final String themePreference;
  final double fontScale;
  final bool arabicDigits;

  final List<String> completed;
  final List<String> bookmarks;
  final String? lastRead;
  final Map<String, List<bool>> checklists;
  final Map<String, double> trainingScores;
  final Map<String, String> maintenanceDone;
  final Map<String, String> notes;
  final Map<String, double> quizScores;

  final String projectType;
  final int rooms;
  final int floors;

  /// المشاريع المحفوظة («مشاريعي») والنشط منها واختيار التأريض.
  final List<SavedProject> savedProjects;
  final String? activeProjectId;
  final bool withEarthing;

  final List<JobPlan> jobPlans;
  final bool onboardingDone;
}

/// ترميز بيانات نسخة احتياطية كاملة (v3) إلى JSON نصي.
/// يعقّم القيم أولاً: `jsonEncode` يرمي استثناءً على الأعداد غير
/// المنتهية (NaN وInfinity — مثلاً ناتج قسمة على صفر في حساب قديم
/// أو سعر تالف في بيانات حقيقية) فتُستبدل بصفر قبل الترميز، وإلا
/// كان رقم واحد تالف كافياً لإفشال التصدير كله بلا ملف.
String encodeFullBackup(FullBackupData data) =>
    jsonEncode(sanitizeJsonValue(fullBackupToJson(data)));

/// تعقيم قيمة JSON بشكل تكراري (عام — يُستخدم في التصدير
/// وفي الحفظ الدوري للحالة، فأي NaN/Infinity في بيانات حقيقية
/// كان يكسر الحفظ كله): أي double غير منتهٍ (NaN أو
/// Infinity) يُستبدل بـ 0.0، والقوائم والخرائط تُعقَّم عنصراً
/// عنصراً. باقي القيم تمر كما هي.
dynamic sanitizeJsonValue(dynamic value) {
  if (value is double) {
    return value.isFinite ? value : 0.0;
  }
  if (value is Map) {
    return <String, dynamic>{
      for (final e in value.entries)
        e.key.toString(): sanitizeJsonValue(e.value),
    };
  }
  if (value is List) {
    return <dynamic>[for (final v in value) sanitizeJsonValue(v)];
  }
  return value;
}

/// تحويل بيانات نسخة احتياطية كاملة (v3) إلى خريطة JSON.
Map<String, dynamic> fullBackupToJson(FullBackupData data) =>
    <String, dynamic>{
      'format': backupFormatId,
      'version': backupFormatVersion,
      'exportedAt': data.exportedAt,
      'accounts': <String, dynamic>{
        'clients': data.clients.map((c) => c.toJson()).toList(),
        'jobs': data.jobs.map((j) => j.toJson()).toList(),
        'payments': data.payments.map((p) => p.toJson()).toList(),
        'log': data.log.map((e) => e.toJson()).toList(),
        'invoices': data.invoices.map((i) => i.toJson()).toList(),
        'materials': data.materials.map((m) => m.toJson()).toList(),
        'trash': data.trash.map((t) => t.toJson()).toList(),
      },
      'calculator': <String, dynamic>{
        'calcItems': data.calcItems.map((i) => i.toJson()).toList(),
        'calcRooms': data.calcRooms.map((r) => r.toJson()).toList(),
        'calcMode': data.calcMode,
        'calcMeta': data.calcMeta,
        'pointCounts': data.pointCounts,
        'pointPrices': data.pointPrices,
        'calcInputs': data.calcInputs,
        'lastEstimate': data.lastEstimate,
        'billingForm': data.billingForm,
      },
      'settings': <String, dynamic>{
        'invoiceTitle': data.invoiceTitle,
        'professionalName': data.professionalName,
        'professionalPhone': data.professionalPhone,
        'currencySymbol': data.currencySymbol,
        'showLogoOnInvoice': data.showLogoOnInvoice,
        'invoiceLogoBase64': data.invoiceLogoBase64,
        'themePreference': data.themePreference,
        'fontScale': data.fontScale,
        'arabicDigits': data.arabicDigits,
      },
      'progress': <String, dynamic>{
        'completed': data.completed,
        'bookmarks': data.bookmarks,
        'lastRead': data.lastRead,
        'checklists': data.checklists,
        'trainingScores': data.trainingScores,
        'maintenanceDone': data.maintenanceDone,
        'notes': data.notes,
        'quizScores': data.quizScores,
      },
      'app': <String, dynamic>{
        'projectType': data.projectType,
        'rooms': data.rooms,
        'floors': data.floors,
        'savedProjects':
            data.savedProjects.map((p) => p.toJson()).toList(),
        'activeProjectId': data.activeProjectId,
        'withEarthing': data.withEarthing,
        'jobs': data.jobPlans.map((j) => j.toJson()).toList(),
        'onboardingDone': data.onboardingDone,
      },
    };

/// خطأ بنية في ملف النسخة الاحتياطية (داخلي — يتحول إلى null).
class _BadBackup implements Exception {}

Map<String, dynamic> _section(
    Map<String, dynamic> root, String key) {
  final value = root[key];
  if (value is! Map<String, dynamic>) throw _BadBackup();
  return value;
}

List<dynamic> _reqList(Map<String, dynamic> section, String key) {
  final value = section[key];
  if (value is! List) throw _BadBackup();
  return value;
}

String _reqString(Map<String, dynamic> section, String key) {
  final value = section[key];
  if (value is! String) throw _BadBackup();
  return value;
}

String? _optString(Map<String, dynamic> section, String key) {
  final value = section[key];
  if (value == null) return null;
  if (value is! String) throw _BadBackup();
  return value;
}

bool _reqBool(Map<String, dynamic> section, String key) {
  final value = section[key];
  if (value is! bool) throw _BadBackup();
  return value;
}

int _reqInt(Map<String, dynamic> section, String key) {
  final value = section[key];
  if (value is! int) throw _BadBackup();
  return value;
}

double _reqDouble(Map<String, dynamic> section, String key) {
  final value = section[key];
  if (value is! num) throw _BadBackup();
  return value.toDouble();
}

List<String> _reqStringList(
    Map<String, dynamic> section, String key) {
  final list = _reqList(section, key);
  if (list.any((e) => e is! String)) throw _BadBackup();
  return list.cast<String>();
}

Map<String, int> _reqIntMap(Map<String, dynamic> section, String key) {
  final map = _section(section, key);
  final out = <String, int>{};
  for (final e in map.entries) {
    if (e.value is! int) throw _BadBackup();
    out[e.key] = e.value as int;
  }
  return out;
}

Map<String, double> _reqDoubleMap(
    Map<String, dynamic> section, String key) {
  final map = _section(section, key);
  final out = <String, double>{};
  for (final e in map.entries) {
    if (e.value is! num) throw _BadBackup();
    out[e.key] = (e.value as num).toDouble();
  }
  return out;
}

Map<String, String> _reqStringMap(
    Map<String, dynamic> section, String key) {
  final map = _section(section, key);
  final out = <String, String>{};
  for (final e in map.entries) {
    if (e.value is! String) throw _BadBackup();
    out[e.key] = e.value as String;
  }
  return out;
}

Map<String, List<bool>> _reqBoolListMap(
    Map<String, dynamic> section, String key) {
  final map = _section(section, key);
  final out = <String, List<bool>>{};
  for (final e in map.entries) {
    if (e.value is! List ||
        (e.value as List).any((v) => v is! bool)) {
      throw _BadBackup();
    }
    out[e.key] = (e.value as List).cast<bool>();
  }
  return out;
}

Map<String, Map<String, double>> _reqNestedDoubleMap(
    Map<String, dynamic> section, String key) {
  final map = _section(section, key);
  final out = <String, Map<String, double>>{};
  for (final e in map.entries) {
    if (e.value is! Map<String, dynamic>) throw _BadBackup();
    final inner = <String, double>{};
    for (final v in (e.value as Map<String, dynamic>).entries) {
      if (v.value is! num) throw _BadBackup();
      inner[v.key] = (v.value as num).toDouble();
    }
    out[e.key] = inner;
  }
  return out;
}

/// تحقق أن عنصر القائمة خريطة وله معرّف نصي غير فارغ.
Map<String, dynamic> _entry(List<dynamic> raw, int i) {
  final e = raw[i];
  if (e is! Map<String, dynamic>) throw _BadBackup();
  return e;
}

String _entryId(Map<String, dynamic> e, {bool needName = false}) {
  final id = e['id'];
  if (id is! String || id.isEmpty) throw _BadBackup();
  if (needName) {
    final name = e['name'];
    if (name is! String || name.isEmpty) throw _BadBackup();
  }
  return id;
}

/// تحليل نسخة احتياطية كاملة (v3) بتحقق صارم.
/// يرجع null لو: JSON تالف، أو البنية ليست نسخة احتياطية، أو
/// أي قسم ناقص، أو أي عنصر ناقص حقلاً أساسياً — ولا يغيّر
/// شيئاً في البيانات الحالية عند الفشل (التحقق قبل الاستعادة).
FullBackupData? parseFullBackup(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;
    if (decoded['format'] != backupFormatId) return null;
    if (decoded['version'] != backupFormatVersion) return null;
    final exportedAt = decoded['exportedAt'];
    if (exportedAt is! String) return null;

    final accounts = _section(decoded, 'accounts');
    final calculator = _section(decoded, 'calculator');
    final settings = _section(decoded, 'settings');
    final progress = _section(decoded, 'progress');
    final app = _section(decoded, 'app');

    final rawClients = _reqList(accounts, 'clients');
    final clients = <AccountClient>[];
    for (var i = 0; i < rawClients.length; i++) {
      final e = _entry(rawClients, i);
      _entryId(e, needName: true);
      clients.add(AccountClient.fromJson(e));
    }
    final rawJobs = _reqList(accounts, 'jobs');
    final jobs = <ClientJob>[];
    for (var i = 0; i < rawJobs.length; i++) {
      final e = _entry(rawJobs, i);
      _entryId(e);
      if (e['clientId'] is! String ||
          (e['clientId'] as String).isEmpty) {
        throw _BadBackup();
      }
      jobs.add(ClientJob.fromJson(e));
    }
    final rawPayments = _reqList(accounts, 'payments');
    final payments = <AccountPayment>[];
    for (var i = 0; i < rawPayments.length; i++) {
      final e = _entry(rawPayments, i);
      _entryId(e);
      if (e['clientId'] is! String ||
          (e['clientId'] as String).isEmpty) {
        throw _BadBackup();
      }
      payments.add(AccountPayment.fromJson(e));
    }
    final rawLog = _reqList(accounts, 'log');
    final log = <ChangeLogEntry>[];
    for (var i = 0; i < rawLog.length; i++) {
      final e = _entry(rawLog, i);
      _entryId(e);
      log.add(ChangeLogEntry.fromJson(e));
    }
    final rawInvoices = _reqList(accounts, 'invoices');
    final invoices = <Invoice>[];
    for (var i = 0; i < rawInvoices.length; i++) {
      final e = _entry(rawInvoices, i);
      _entryId(e);
      if (e['clientId'] is! String ||
          (e['clientId'] as String).isEmpty) {
        throw _BadBackup();
      }
      invoices.add(Invoice.fromJson(e));
    }
    final rawMaterials = _reqList(accounts, 'materials');
    final materials = <MaterialsList>[];
    for (var i = 0; i < rawMaterials.length; i++) {
      final e = _entry(rawMaterials, i);
      _entryId(e);
      materials.add(MaterialsList.fromJson(e));
    }
    final rawTrash = _reqList(accounts, 'trash');
    final trash = <TrashEntry>[];
    for (var i = 0; i < rawTrash.length; i++) {
      final e = _entry(rawTrash, i);
      _entryId(e);
      if (e['kind'] is! String ||
          e['data'] is! Map<String, dynamic> ||
          e['deletedAt'] is! String) {
        throw _BadBackup();
      }
      trash.add(TrashEntry.fromJson(e));
    }

    final rawCalcItems = _reqList(calculator, 'calcItems');
    final calcItems = <CalcItem>[];
    for (var i = 0; i < rawCalcItems.length; i++) {
      final e = _entry(rawCalcItems, i);
      _entryId(e, needName: true);
      calcItems.add(CalcItem.fromJson(e));
    }
    final rawCalcRooms = _reqList(calculator, 'calcRooms');
    final calcRooms = <CalcRoom>[];
    for (var i = 0; i < rawCalcRooms.length; i++) {
      final e = _entry(rawCalcRooms, i);
      _entryId(e, needName: true);
      calcRooms.add(CalcRoom.fromJson(e));
    }
    final calcMode = _reqString(calculator, 'calcMode');
    if (calcMode != 'normal' && calcMode != 'old') {
      throw _BadBackup();
    }
    final calcMeta = _section(calculator, 'calcMeta');
    final pointCounts = _reqIntMap(calculator, 'pointCounts');
    final pointPrices = _reqDoubleMap(calculator, 'pointPrices');
    final calcInputs = _reqNestedDoubleMap(calculator, 'calcInputs');
    final lastEstimate = _section(calculator, 'lastEstimate');
    final billingForm = _section(calculator, 'billingForm');

    final invoiceTitle = _reqString(settings, 'invoiceTitle');
    final professionalName = _reqString(settings, 'professionalName');
    final professionalPhone = _reqString(settings, 'professionalPhone');
    final currencySymbol = _reqString(settings, 'currencySymbol');
    final showLogoOnInvoice = _reqBool(settings, 'showLogoOnInvoice');
    final invoiceLogoBase64 = _optString(settings, 'invoiceLogoBase64');
    final themePreference = _reqString(settings, 'themePreference');
    if (themePreference != 'light' &&
        themePreference != 'dark' &&
        themePreference != 'auto') {
      throw _BadBackup();
    }
    final fontScale = _reqDouble(settings, 'fontScale');
    final arabicDigits = _reqBool(settings, 'arabicDigits');

    final completed = _reqStringList(progress, 'completed');
    final bookmarks = _reqStringList(progress, 'bookmarks');
    final lastRead = _optString(progress, 'lastRead');
    final checklists = _reqBoolListMap(progress, 'checklists');
    final trainingScores = _reqDoubleMap(progress, 'trainingScores');
    final maintenanceDone = _reqStringMap(progress, 'maintenanceDone');
    final notes = _reqStringMap(progress, 'notes');
    final quizScores = _reqDoubleMap(progress, 'quizScores');

    final projectType = _reqString(app, 'projectType');
    final rooms = _reqInt(app, 'rooms');
    final floors = _reqInt(app, 'floors');
    // المشاريع المحفوظة واختيار التأريض: حقول جديدة (1.4.0) —
    // نسخة قديمة من غيرها تُقبل بقيم افتراضية بدل رفض الملف كله،
    // وعنصر مشروع تالف يُتخطَّى بدل رفض النسخة.
    final savedProjects = <SavedProject>[];
    final rawProjects = app['savedProjects'];
    if (rawProjects is List) {
      for (final e in rawProjects) {
        if (e is! Map<String, dynamic>) continue;
        try {
          savedProjects.add(SavedProject.fromJson(e));
        } catch (_) {}
      }
    }
    final activeProjectId = _optString(app, 'activeProjectId');
    final withEarthingRaw = app['withEarthing'];
    final withEarthing =
        withEarthingRaw is bool ? withEarthingRaw : true;
    final rawPlans = _reqList(app, 'jobs');
    final jobPlans = <JobPlan>[];
    for (var i = 0; i < rawPlans.length; i++) {
      final e = _entry(rawPlans, i);
      _entryId(e);
      if (e['type'] is! String) throw _BadBackup();
      jobPlans.add(JobPlan.fromJson(e));
    }
    final onboardingDone = _reqBool(app, 'onboardingDone');

    return FullBackupData(
      exportedAt: exportedAt,
      clients: clients,
      jobs: jobs,
      payments: payments,
      log: log,
      invoices: invoices,
      materials: materials,
      trash: trash,
      calcItems: calcItems,
      calcRooms: calcRooms,
      calcMode: calcMode,
      calcMeta: calcMeta,
      pointCounts: pointCounts,
      pointPrices: pointPrices,
      calcInputs: calcInputs,
      lastEstimate: lastEstimate,
      billingForm: billingForm,
      invoiceTitle: invoiceTitle,
      professionalName: professionalName,
      professionalPhone: professionalPhone,
      currencySymbol: currencySymbol,
      showLogoOnInvoice: showLogoOnInvoice,
      invoiceLogoBase64: invoiceLogoBase64,
      themePreference: themePreference,
      fontScale: fontScale,
      arabicDigits: arabicDigits,
      completed: completed,
      bookmarks: bookmarks,
      lastRead: lastRead,
      checklists: checklists,
      trainingScores: trainingScores,
      maintenanceDone: maintenanceDone,
      notes: notes,
      quizScores: quizScores,
      projectType: projectType,
      rooms: rooms,
      floors: floors,
      savedProjects: savedProjects,
      activeProjectId: activeProjectId,
      withEarthing: withEarthing,
      jobPlans: jobPlans,
      onboardingDone: onboardingDone,
    );
  } catch (_) {
    return null;
  }
}
