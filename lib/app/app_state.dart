// ══ app_state.dart — حالة التطبيق المشتركة ══
// بيعمل إيه: يحفظ كل شيء في SharedPreferences أول بأول عند أي تغيير، ويعيد تحميله قبل أول شاشة، فمافيش إدخال بيضيع لو التطبيق اتقفل.
// أهم اللي جواه: AppState (ChangeNotifier): العملاء والشغلانات والدفعات والفواتير وكشوف الخامات، حاسب الغرف، المشاريع المحفوظة، الملاحظات، المفضلة، سجل القراءة، المظهر، اسم المهني.
// تعدّل إيه فين: أي حقل جديد: ضيفه كـfield في AppState + اقرأه في `load()` + اكتبه في `save...()` الخاص به + ضيفه في core/backup.dart عشان يدخل النسخة الاحتياطية.
// بيعتمد على: core/accounts.dart وbackup.dart وcalculator.dart وjobs.dart وprojects.dart، وبيستخدمه كل صفحات lib/features.

// app_state.dart — حالة التطبيق المشتركة
// ChangeNotifier بسيط يحفظ كل شيء في SharedPreferences أول بأول
// عند أي تغيير، ويعيد تحميلها عند التشغيل قبل أول شاشة، بحيث
// لا يضيع أي إدخال لو التطبيق اتقفل واتفتح: الوضع الغامق، وحجم
// الخط، واختيارات معالج التأسيس، ومدخلات الحاسبات، وحاسبة النقط
// وبيانات محاسبة العميل، وخطط الشغل، والتقدم والعلامات والملاحظات،
// ونتائج الاختبارات والتدريب، والإعدادات.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/accounts.dart';
import '../core/counts.dart';
import '../core/backup.dart';
import '../core/calculator.dart';
import '../core/jobs.dart';
import '../core/projects.dart';

/// حالة التطبيق: الثيم، والمشروع المختار، والشغلانات، وكل المدخلات.
/// كل القيم تُحفظ محلياً فور تغييرها (يعمل دون إنترنت).
class AppState extends ChangeNotifier {
  AppState();

  bool _darkMode = false;
  double _fontScale = 1.0;
  bool _arabicDigits = false;
  bool _onboardingDone = false;
  final Set<String> _completedChapters = <String>{};
  final Set<String> _bookmarks = <String>{};
  final Map<String, List<bool>> _checklists = <String, List<bool>>{};
  final Map<String, String> _notes = <String, String>{};
  final Map<String, double> _quizScores = <String, double>{};
  String? _lastReadChapter;

  /// موضع القراءة في كل فصل (كسر من 0 لـ1 من طول الصفحة) — 19/12/2026
  /// (عيب 10): «كمّل القراءة» كان بيفتح الفصل من أوله. المفتاح الجديد
  /// إضافي، ولو مش موجود في بيانات قديمة بتبدأ من الأول عادي.
  final Map<String, double> _chapterScroll = <String, double>{};

  // --- معالج التأسيس: نوع المشروع المختار (يظبط باقي التطبيق) ---
  String _projectType = '';
  int _rooms = 3;
  int _floors = 1;

  // --- المشاريع المحفوظة («مشاريعي»): قائمة + النشط منها ---
  List<SavedProject> _savedProjects = <SavedProject>[];
  String? _activeProjectId;

  // --- التأريض: اختيار المستخدم — بتوصيل أرضي (الافتراضي) أو من غيره.
  // يظبط المعالج والحاسبات والقوائم على أساسه.
  bool _withEarthing = true;

  // --- خطط الشغل («بدء شغل جديد») ---
  List<JobPlan> _jobs = <JobPlan>[];

  // --- آخر تقدير من قسم المحاسبة (يدخل في خطة الشغل تلقائياً) ---
  Map<String, dynamic> _lastEstimate = <String, dynamic>{};

  // --- مدخلات الحاسبات المحفوظة (حاسبة -> حقل -> قيمة) ---
  final Map<String, Map<String, double>> _calcInputs =
      <String, Map<String, double>>{};

  // --- حاسبة النقط: العدد والسعر لكل نوع ---
  final Map<String, int> _pointCounts = <String, int>{};
  final Map<String, double> _pointPrices = <String, double>{};

  // --- نموذج محاسبة العميل (خامات/إضافات/دفعة/اسم العميل...) ---
  Map<String, dynamic> _billingForm = <String, dynamic>{};

  // --- حاسب الغرف (المرحلة 2): البنود والغرف ونظام التسعير وبيانات الفاتورة ---
  List<CalcItem> _calcItems = List<CalcItem>.from(defaultCalcItems);
  List<CalcRoom> _calcRooms = <CalcRoom>[];
  PricingMode _calcMode = PricingMode.normal;
  Map<String, dynamic> _calcMeta = <String, dynamic>{};

  // --- قسم الحسابات (المرحلة 2): عملاء وشغلانات ودفعات وسجل وأرشيف ---
  List<AccountClient> _accountClients = <AccountClient>[];
  List<ClientJob> _accountJobs = <ClientJob>[];
  List<AccountPayment> _accountPayments = <AccountPayment>[];
  List<ChangeLogEntry> _accountLog = <ChangeLogEntry>[];
  List<TrashEntry> _accountTrash = <TrashEntry>[];
  String? _accountsBackupAt;

  /// آخر نسخة كاملة قبل أي استعادة (نص JSON) — للتراجع.
  String? _preRestoreBackup;

  // --- الفواتير وكشوف الخامات (المرحلة 2) ---
  List<Invoice> _invoices = <Invoice>[];
  List<MaterialsList> _materialsLists = <MaterialsList>[];

  // --- المظهر: 'light' أو 'dark' أو 'auto' (يتبع النظام) ---
  String _themePreference = 'light';

  // --- بيانات الفاتورة (من الإعدادات — قيم عامة قابلة للتعديل) ---
  String _invoiceTitle = 'فاتورة أعمال كهرباء';
  String _professionalName = 'محمود';
  String _professionalPhone = '';
  String _currencySymbol = 'جنيه';
  bool _showLogoOnInvoice = true;
  String? _invoiceLogoBase64;

  // --- تلميحات المصطلحات اللي اتقفلت (تظهر أول مرة بس) ---
  // تعديل 18/12/2026: تعريف «نقطة/مصنعية/كشف خامات/من مشروعي» أول مرة.
  final Set<String> _seenHints = <String>{};

  // --- نتائج التدريب (أفضل نتيجة لكل تمرين) ---
  final Map<String, double> _trainingScores = <String, double>{};

  // --- الصيانة الدورية: آخر مرة اتعملت (معرّف -> تاريخ) ---
  final Map<String, String> _maintenanceDone = <String, String>{};

  /// كل مفاتيح SharedPreferences التي يستخدمها هذا التطبيق — ولا غيرها.
  /// التخزين المحلي على نفس النطاق (mahmoud7hany.github.io) مشترك مع
  /// تطبيقات أخرى (منها تطبيق الشات)، فأي مسح للبيانات لازم يمسح هذه
  /// المفاتيح فقط — ممنوع تماماً prefs.clear() أو مسح localStorage كله.
  static const List<String> appPrefsKeys = <String>[
    'darkMode',
    'fontScale',
    'arabicDigits',
    'onboardingDone',
    'completed',
    'bookmarks',
    'lastRead',
    'projectType',
    'rooms',
    'floors',
    'savedProjects',
    'activeProjectId',
    'withEarthing',
    'jobs',
    'lastEstimate',
    'billingForm',
    'calcInputs',
    'pointCounts',
    'pointPrices',
    'trainingScores',
    'maintenanceDone',
    'calcItems',
    'calcRooms',
    'calcMode',
    'calcMeta',
    'accountClients',
    'accountJobs',
    'accountPayments',
    'accountLog',
    'accountTrash',
    'accountsBackupAt',
    'invoices',
    'materialsLists',
    'themePreference',
    'invoiceTitle',
    'professionalName',
    'professionalPhone',
    'currencySymbol',
    'showLogoOnInvoice',
    'invoiceLogoBase64',
    'checklists',
    'notes',
    'quizScores',
    'seenHints',
    'preRestoreBackup',
  ];

  // --- الحفظ الآمن: طابور واحد + تأخير قصير + عزل أخطاء لكل مفتاح ---
  bool _saveRunning = false;
  bool _saveDirty = false;

  /// مفاتيح فشل حفظها (بتتعرض في الإعدادات).
  final Set<String> _saveIssues = <String>{};
  Set<String> get saveIssues => Set<String>.unmodifiable(_saveIssues);

  /// الحفظ متوقف لأن قراءة البيانات المحفوظة فشلت — ممنوع نكتب قيم
  /// افتراضية فوق بيانات المستخدم الحقيقية.
  bool _saveBlocked = false;
  bool get saveBlocked => _saveBlocked;

  /// مفاتيح تعذّر تحميلها (قيم تالفة) فأُعيدت لقيمها الافتراضية.
  /// الواجهة تعرضها كرسالة للمستخدم بدل شاشة بيضاء.
  final List<String> _loadIssues = <String>[];

  /// أسماء القيم التالفة التي أُصلحت تلقائياً عند التحميل.
  List<String> get loadIssues => List<String>.unmodifiable(_loadIssues);

  /// هل واجه التحميل أي قيمة تالفة؟
  bool get hadLoadIssues => _loadIssues.isNotEmpty;

  /// يخفي رسالة مشاكل التحميل بعد أن يراها المستخدم.
  void dismissLoadIssues() {
    if (_loadIssues.isEmpty) return;
    _loadIssues.clear();
    notifyListeners();
  }

  /// هل تلميح المصطلح ده اتقفل قبل كده؟
  bool hintSeen(String id) => _seenHints.contains(id);

  /// يقفل تلميح المصطلح ويفضل مقفول بعد إعادة الفتح.
  void markHintSeen(String id) {
    if (!_seenHints.add(id)) return;
    _save();
    notifyListeners();
  }

  /// يمسح كل بيانات هذا التطبيق فقط — مفاتيح appPrefsKeys ولا غيرها.
  /// (لأي زر «مسح البيانات» مستقبلاً — لا يمس مفاتيح تطبيقات أخرى
  /// على نفس النطاق.)
  Future<void> clearAllAppData() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in appPrefsKeys) {
      await prefs.remove(key);
    }
    _resetToDefaults();
    notifyListeners();
  }

  bool get darkMode => _darkMode;
  double get fontScale => _fontScale;
  bool get arabicDigits => _arabicDigits;
  bool get onboardingDone => _onboardingDone;
  Set<String> get completedChapters => _completedChapters;
  Set<String> get bookmarks => _bookmarks;
  Map<String, List<bool>> get checklists =>
      Map<String, List<bool>>.unmodifiable(_checklists);
  Map<String, String> get notes => Map<String, String>.unmodifiable(_notes);
  Map<String, double> get quizScores =>
      Map<String, double>.unmodifiable(_quizScores);
  Map<String, Map<String, double>> get calcInputs =>
      Map<String, Map<String, double>>.unmodifiable(_calcInputs);
  Map<String, double> get trainingScores =>
      Map<String, double>.unmodifiable(_trainingScores);
  Map<String, String> get maintenanceDone =>
      Map<String, String>.unmodifiable(_maintenanceDone);
  String? get lastReadChapter => _lastReadChapter;

  /// موضع الوقوف في فصل بالبكسل (19/12/2026 — عيب 10).
  /// قبل كده كنا بنحفظ نسبة من طول الصفحة، والنسبة مش كفاية لأن ارتفاع
  /// المحتوى بيتغيّر (صور/خطوط/مقاس الشاشة) فالرجوع كان بيقرب للموضع
  /// مش بيرجّعه. البكسل بيدّي نفس المكان بالظبط.
  double scrollFor(String chapterId) => _chapterScroll[chapterId] ?? 0;

  /// حفظ موضع الوقوف (بالبكسل) في فصل — بيتنادى من شاشة القراءة.
  void saveChapterScroll(String chapterId, double offsetPx) {
    final value = offsetPx < 0 ? 0.0 : offsetPx;
    if ((_chapterScroll[chapterId] ?? 0) == value) return;
    _chapterScroll[chapterId] = value;
    _save();
  }
  String get projectType => _projectType;
  int get rooms => _rooms;
  int get floors => _floors;

  /// المشاريع المحفوظة (الأحدث أولاً).
  List<SavedProject> get savedProjects =>
      List<SavedProject>.unmodifiable(_savedProjects);

  /// معرّف المشروع النشط (المحمّل حالياً في المعالج) — null لو لا يوجد.
  String? get activeProjectId => _activeProjectId;

  /// المشروع النشط نفسه — null لو لا يوجد أو حُذف.
  SavedProject? get activeProject {
    if (_activeProjectId == null) return null;
    for (final p in _savedProjects) {
      if (p.id == _activeProjectId) return p;
    }
    return null;
  }

  /// هل يوصَّل الشغل بتأريض؟ (اختيار المستخدم — الافتراضي: نعم).
  bool get withEarthing => _withEarthing;
  List<JobPlan> get jobs => List<JobPlan>.unmodifiable(_jobs);
  Map<String, dynamic> get lastEstimate =>
      Map<String, dynamic>.unmodifiable(_lastEstimate);
  Map<String, int> get pointCounts => Map<String, int>.unmodifiable(_pointCounts);
  Map<String, double> get pointPrices =>
      Map<String, double>.unmodifiable(_pointPrices);
  Map<String, dynamic> get billingForm =>
      Map<String, dynamic>.unmodifiable(_billingForm);
  List<CalcItem> get calcItems => List<CalcItem>.unmodifiable(_calcItems);
  List<CalcRoom> get calcRooms => List<CalcRoom>.unmodifiable(_calcRooms);
  PricingMode get calcMode => _calcMode;
  Map<String, dynamic> get calcMeta =>
      Map<String, dynamic>.unmodifiable(_calcMeta);
  List<AccountClient> get accountClients =>
      List<AccountClient>.unmodifiable(_accountClients);
  List<ClientJob> get accountJobs =>
      List<ClientJob>.unmodifiable(_accountJobs);
  List<AccountPayment> get accountPayments =>
      List<AccountPayment>.unmodifiable(_accountPayments);
  List<ChangeLogEntry> get accountLog =>
      List<ChangeLogEntry>.unmodifiable(_accountLog);
  List<TrashEntry> get accountTrash =>
      List<TrashEntry>.unmodifiable(_accountTrash);
  String? get accountsBackupAt => _accountsBackupAt;
  List<Invoice> get invoices => List<Invoice>.unmodifiable(_invoices);
  List<MaterialsList> get materialsLists =>
      List<MaterialsList>.unmodifiable(_materialsLists);
  String get themePreference => _themePreference;
  String get invoiceTitle => _invoiceTitle;
  String get professionalName => _professionalName;
  String get professionalPhone => _professionalPhone;
  String get currencySymbol => _currencySymbol;
  bool get showLogoOnInvoice => _showLogoOnInvoice;
  String? get invoiceLogoBase64 => _invoiceLogoBase64;

  /// تحميل الحالة المحفوظة (يُستدعى مرة واحدة عند التشغيل قبل أول شاشة).
  /// لا ترمي أبداً: أي قيمة تالفة تُستبدل بقيمتها الافتراضية وتُسجَّل في
  /// loadIssues (فتظهر رسالة للمستخدم بدل شاشة بيضاء)، وأي فشل عام
  /// يعيد الحالة كلها للافتراضي — التطبيق يفتح دائماً.
  Future<void> load() async {
    SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      // التخزين نفسه غير متاح (مثلاً localStorage محظور) — افتح
      // بالقيم الافتراضية وبلّغ المستخدم بدل شاشة بيضاء.
      _loadIssues.add('التخزين المحلي');
      return;
    }
    try {
      await _loadFromPrefs(prefs);
    } catch (_) {
      // فشل غير متوقع في منتصف التحميل — نفتح بقيم افتراضية للعرض،
      // بس بنقفل الحفظ: لو كتبنا الافتراضي فوق البيانات المحفوظة
      // كانت البيانات الحقيقية ضاعت نهائياً.
      _resetToDefaults();
      _loadIssues.add('بيانات محفوظة');
      _saveBlocked = true;
    }
    notifyListeners();
  }

  /// قراءة قائمة نصوص مخزنة بأمان: قيمة تالفة ترجع قائمة فارغة
  /// وتُسجَّل كمشكلة بدل أن توقّع التحميل كله.
  List<String> _safeStringList(SharedPreferences prefs, String key) {
    try {
      return prefs.getStringList(key) ?? <String>[];
    } catch (_) {
      _loadIssues.add(key);
      return <String>[];
    }
  }

  /// يعيد كل حقول الحالة لقيمها الافتراضية (للفشل العام عند التحميل
  /// ولمسح كل بيانات التطبيق).
  void _resetToDefaults() {
    _darkMode = false;
    _fontScale = 1.0;
    _arabicDigits = false;
    _onboardingDone = false;
    _completedChapters.clear();
    _seenHints.clear();
    _bookmarks.clear();
    _checklists.clear();
    _notes.clear();
    _quizScores.clear();
    _lastReadChapter = null;
    _projectType = '';
    _rooms = 3;
    _floors = 1;
    _savedProjects = <SavedProject>[];
    _activeProjectId = null;
    _withEarthing = true;
    _jobs = <JobPlan>[];
    _lastEstimate = <String, dynamic>{};
    _calcInputs.clear();
    _pointCounts.clear();
    _pointPrices.clear();
    _billingForm = <String, dynamic>{};
    _calcItems = List<CalcItem>.from(defaultCalcItems);
    _calcRooms = <CalcRoom>[];
    _calcMode = PricingMode.normal;
    _calcMeta = <String, dynamic>{};
    _accountClients = <AccountClient>[];
    _accountJobs = <ClientJob>[];
    _accountPayments = <AccountPayment>[];
    _accountLog = <ChangeLogEntry>[];
    _accountTrash = <TrashEntry>[];
    _accountsBackupAt = null;
    _invoices = <Invoice>[];
    _materialsLists = <MaterialsList>[];
    _themePreference = 'light';
    _invoiceTitle = 'فاتورة أعمال كهرباء';
    _professionalName = 'محمود';
    _professionalPhone = '';
    _currencySymbol = 'جنيه';
    _showLogoOnInvoice = true;
    _invoiceLogoBase64 = null;
    _trainingScores.clear();
    _maintenanceDone.clear();
    _preRestoreBackup = null;
  }

  /// جسم التحميل الفعلي (كل محلّل JSON فيه متسامح أصلاً ويرجع
  /// افتراضياً عند قيمة تالفة؛ والقوائم والأرقام هنا محروسة أيضاً).
  Future<void> _loadFromPrefs(SharedPreferences prefs) async {
    _darkMode = prefs.getBool('darkMode') ?? false;
    final rawScale = prefs.getDouble('fontScale');
    if (rawScale == null) {
      _fontScale = 1.0;
    } else if (!rawScale.isFinite || rawScale < 0.85 || rawScale > 1.4) {
      // حجم خط تالف (NaN أو خارج المدى) — أصلحه للافتراضي وبلّغ.
      _fontScale = 1.0;
      _loadIssues.add('fontScale');
    } else {
      _fontScale = rawScale;
    }
    _arabicDigits = prefs.getBool('arabicDigits') ?? false;
    _onboardingDone = prefs.getBool('onboardingDone') ?? false;
    _seenHints.addAll(_safeStringList(prefs, 'seenHints'));
    _completedChapters.addAll(_safeStringList(prefs, 'completed'));
    _bookmarks.addAll(_safeStringList(prefs, 'bookmarks'));
    _lastReadChapter = prefs.getString('lastRead');
    final scrollJson = prefs.getString('chapterScroll');
    if (scrollJson != null && scrollJson.isNotEmpty) {
      try {
        final map = jsonDecode(scrollJson) as Map<String, dynamic>;
        _chapterScroll
          ..clear()
          ..addAll(map.map((k, v) => MapEntry(k, (v as num).toDouble())));
      } catch (_) {
        // بيانات تالفة: نتجاهلها ونبدأ من الأول — مفيش فقدان لأي حاجة تانية.
      }
    }
    _projectType = prefs.getString('projectType') ?? '';
    final rawRooms = prefs.getInt('rooms');
    _rooms = (rawRooms == null || rawRooms < 1 || rawRooms > 50) ? 3 : rawRooms;
    if (rawRooms != null && _rooms != rawRooms) _loadIssues.add('rooms');
    final rawFloors = prefs.getInt('floors');
    _floors =
        (rawFloors == null || rawFloors < 1 || rawFloors > 50) ? 1 : rawFloors;
    if (rawFloors != null && _floors != rawFloors) _loadIssues.add('floors');
    // المشاريع المحفوظة: تحليل متسامح (عنصر تالف يُتخطَّى).
    _savedProjects = projectsFromJson(prefs.getString('savedProjects'));
    _activeProjectId = prefs.getString('activeProjectId');
    if (_activeProjectId != null &&
        !_savedProjects.any((p) => p.id == _activeProjectId)) {
      // النشط محذوف أو تالف — فكّ التنشيط بدل مشروع وهمي.
      _activeProjectId = null;
    }
    // التأريض: الافتراضي «بتوصيل أرضي» لو المفتاح مش موجود أصلاً.
    _withEarthing = prefs.getBool('withEarthing') ?? true;
    _jobs = jobsFromJson(prefs.getString('jobs') ?? '[]');
    _lastEstimate = _decodeMap(prefs.getString('lastEstimate'));
    _billingForm = _decodeMap(prefs.getString('billingForm'));
    _decodeDoubleMap(prefs.getString('calcInputs'), (id, map) {
      _calcInputs[id] = map;
    });
    _decodeIntMap(prefs.getString('pointCounts'), _pointCounts);
    _decodeDoubleMapFlat(prefs.getString('pointPrices'), _pointPrices);
    _decodeDoubleMapFlat(prefs.getString('trainingScores'), _trainingScores);
    _decodeStringMap(prefs.getString('maintenanceDone'), _maintenanceDone);
    _calcItems = calcItemsFromJson(prefs.getString('calcItems'));
    _calcRooms = calcRoomsFromJson(prefs.getString('calcRooms'));
    _calcMode = pricingModeFromId(prefs.getString('calcMode'));
    _calcMeta = _decodeMap(prefs.getString('calcMeta'));
    _accountClients =
        accountClientsFromJson(prefs.getString('accountClients'));
    _accountJobs = clientJobsFromJson(prefs.getString('accountJobs'));
    _accountPayments =
        accountPaymentsFromJson(prefs.getString('accountPayments'));
    _accountLog = changeLogFromJson(prefs.getString('accountLog'));
    _accountTrash = trashFromJson(prefs.getString('accountTrash'));
    _accountsBackupAt = prefs.getString('accountsBackupAt');
    _preRestoreBackup = prefs.getString('preRestoreBackup');
    _invoices = invoicesFromJson(prefs.getString('invoices'));
    _materialsLists =
        materialsListsFromJson(prefs.getString('materialsLists'));
    // المظهر: تفضيل جديد، مع ترحيل من مفتاح darkMode القديم.
    final savedTheme = prefs.getString('themePreference');
    if (savedTheme == 'dark' ||
        savedTheme == 'light' ||
        savedTheme == 'auto') {
      _themePreference = savedTheme!;
    } else {
      _themePreference = _darkMode ? 'dark' : 'light';
    }
    _invoiceTitle =
        prefs.getString('invoiceTitle') ?? 'فاتورة أعمال كهرباء';
    _professionalName = prefs.getString('professionalName') ?? 'محمود';
    _professionalPhone = prefs.getString('professionalPhone') ?? '';
    _currencySymbol = prefs.getString('currencySymbol') ?? 'جنيه';
    _showLogoOnInvoice = prefs.getBool('showLogoOnInvoice') ?? true;
    _invoiceLogoBase64 = prefs.getString('invoiceLogoBase64');
    // مسح نهائي للمحذوفات التي تجاوزت 30 يوماً في الأرشيف.
    final beforePurge = _accountTrash.length;
    _accountTrash.removeWhere(
        (e) => trashExpired(e.deletedAt));
    if (_accountTrash.length != beforePurge) {
      await _save();
    }
    final checks = prefs.getString('checklists');
    if (checks != null) {
      try {
        final decoded = jsonDecode(checks) as Map<String, dynamic>;
        decoded.forEach((key, value) {
          _checklists[key] =
              (value as List).map((e) => e as bool).toList(growable: true);
        });
      } catch (_) {}
    }
    final notes = prefs.getString('notes');
    if (notes != null) {
      try {
        final decoded = jsonDecode(notes) as Map<String, dynamic>;
        decoded.forEach((key, value) => _notes[key] = value as String);
      } catch (_) {}
    }
    final scores = prefs.getString('quizScores');
    if (scores != null) {
      try {
        final decoded = jsonDecode(scores) as Map<String, dynamic>;
        decoded.forEach(
            (key, value) => _quizScores[key] = (value as num).toDouble());
      } catch (_) {}
    }
  }

  Map<String, dynamic> _decodeMap(String? raw) {
    if (raw == null) return <String, dynamic>{};
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  void _decodeIntMap(String? raw, Map<String, int> out) {
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      decoded.forEach((k, v) => out[k] = (v as num).toInt());
    } catch (_) {}
  }

  void _decodeDoubleMapFlat(String? raw, Map<String, double> out) {
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      decoded.forEach((k, v) => out[k] = (v as num).toDouble());
    } catch (_) {}
  }

  void _decodeDoubleMap(
      String? raw, void Function(String, Map<String, double>) put) {
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      decoded.forEach((id, value) {
        final map = <String, double>{};
        (value as Map<String, dynamic>)
            .forEach((k, v) => map[k] = (v as num).toDouble());
        put(id, map);
      });
    } catch (_) {}
  }

  void _decodeStringMap(String? raw, Map<String, String> out) {
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      decoded.forEach((k, v) => out[k] = v as String);
    } catch (_) {}
  }

  /// حفظ فوري مع دمج: لو فيه كتابة شغالة، الحفظ الجديد بيتسجل كـ dirty
  /// وبيتنفذ بعدها — فمفيش كتابتين متزامنتين ومفيش نسخة قديمة بتغلب الأحدث.
  /// (قبل كده كل setter كان بيعمل كتابة كاملة لوحده وبلا انتظار.)
  Future<void> _save() => _flushSave();

  /// حفظ فوري (للاستعادة والاستيراد: مش لازم يستنى التأخير).
  Future<void> saveNow() => _flushSave();

  Future<void> _flushSave() async {
    if (_saveBlocked) return;
    if (_saveRunning) {
      _saveDirty = true;
      return;
    }
    _saveRunning = true;
    try {
      do {
        _saveDirty = false;
        await _writePrefs();
      } while (_saveDirty);
    } finally {
      _saveRunning = false;
    }
  }

  /// كتابة واحدة لكل مفتاح، وفشل مفتاح ما يوقفش الباقي ولا يرمي.
  Future<void> _put(Future<bool> Function() write, String key) async {
    try {
      await write();
      _saveIssues.remove(key);
    } catch (_) {
      _saveIssues.add(key);
    }
  }

  Future<void> _writePrefs() async {
    SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      _saveIssues.add('storage');
      return;
    }
    await _put(() => prefs.setBool('darkMode', _darkMode), 'darkMode');
    await _put(() => prefs.setDouble('fontScale', _fontScale), 'fontScale');
    await _put(() => prefs.setBool('arabicDigits', _arabicDigits), 'arabicDigits');
    await _put(() => prefs.setBool('onboardingDone', _onboardingDone), 'onboardingDone');
    await _put(() => prefs.setStringList('seenHints', _seenHints.toList()), 'seenHints');
    await _put(() => prefs.setStringList('completed', _completedChapters.toList()), 'completed');
    await _put(() => prefs.setStringList('bookmarks', _bookmarks.toList()), 'bookmarks');
    if (_lastReadChapter != null) {
      final last = _lastReadChapter!;
      await _put(() => prefs.setString('lastRead', last), 'lastRead');
    }
    if (_chapterScroll.isNotEmpty) {
      final json = jsonEncode(_chapterScroll);
      await _put(() => prefs.setString('chapterScroll', json), 'chapterScroll');
    }
    await _put(() => prefs.setString('projectType', _projectType), 'projectType');
    await _put(() => prefs.setInt('rooms', _rooms), 'rooms');
    await _put(() => prefs.setInt('floors', _floors), 'floors');
    await _put(() => prefs.setString('savedProjects', projectsToJson(_savedProjects)), 'savedProjects');
    final activeId = _activeProjectId;
    if (activeId != null) {
      await _put(() => prefs.setString('activeProjectId', activeId), 'activeProjectId');
    } else {
      await _put(() => prefs.remove('activeProjectId'), 'activeProjectId');
    }
    await _put(() => prefs.setBool('withEarthing', _withEarthing), 'withEarthing');
    await _put(() => prefs.setString('jobs', _encodeList(_jobs.map((j) => j.toJson()))), 'jobs');
    await _put(() => prefs.setString('lastEstimate', _encode(_lastEstimate)), 'lastEstimate');
    await _put(() => prefs.setString('billingForm', _encode(_billingForm)), 'billingForm');
    await _put(() => prefs.setString('calcItems', _encodeList(_calcItems.map((i) => i.toJson()))), 'calcItems');
    await _put(() => prefs.setString('calcRooms', _encodeList(_calcRooms.map((r) => r.toJson()))), 'calcRooms');
    await _put(() => prefs.setString('calcMode', _calcMode.id), 'calcMode');
    await _put(() => prefs.setString('calcMeta', _encode(_calcMeta)), 'calcMeta');
    await _put(() => prefs.setString('accountClients', _encodeList(_accountClients.map((c) => c.toJson()))), 'accountClients');
    await _put(() => prefs.setString('accountJobs', _encodeList(_accountJobs.map((j) => j.toJson()))), 'accountJobs');
    await _put(() => prefs.setString('accountPayments', _encodeList(_accountPayments.map((p) => p.toJson()))), 'accountPayments');
    await _put(() => prefs.setString('accountLog', _encodeList(_accountLog.map((e) => e.toJson()))), 'accountLog');
    await _put(() => prefs.setString('accountTrash', _encodeList(_accountTrash.map((e) => e.toJson()))), 'accountTrash');
    final backupAt = _accountsBackupAt;
    if (backupAt != null) {
      await _put(() => prefs.setString('accountsBackupAt', backupAt), 'accountsBackupAt');
    }
    await _put(() => prefs.setString('invoices', _encodeList(_invoices.map((i) => i.toJson()))), 'invoices');
    await _put(() => prefs.setString('materialsLists', _encodeList(_materialsLists.map((m) => m.toJson()))), 'materialsLists');
    await _put(() => prefs.setString('themePreference', _themePreference), 'themePreference');
    await _put(() => prefs.setString('invoiceTitle', _invoiceTitle), 'invoiceTitle');
    await _put(() => prefs.setString('professionalName', _professionalName), 'professionalName');
    await _put(() => prefs.setString('professionalPhone', _professionalPhone), 'professionalPhone');
    await _put(() => prefs.setString('currencySymbol', _currencySymbol), 'currencySymbol');
    await _put(() => prefs.setBool('showLogoOnInvoice', _showLogoOnInvoice), 'showLogoOnInvoice');
    final logo = _invoiceLogoBase64;
    if (logo != null) {
      await _put(() => prefs.setString('invoiceLogoBase64', logo), 'invoiceLogoBase64');
    } else {
      await _put(() => prefs.remove('invoiceLogoBase64'), 'invoiceLogoBase64');
    }
    await _put(() => prefs.setString('calcInputs', _encode(_calcInputs)), 'calcInputs');
    await _put(() => prefs.setString('pointCounts', _encode(_pointCounts)), 'pointCounts');
    await _put(() => prefs.setString('pointPrices', _encode(_pointPrices)), 'pointPrices');
    await _put(() => prefs.setString('trainingScores', _encode(_trainingScores)), 'trainingScores');
    await _put(() => prefs.setString('maintenanceDone', _encode(_maintenanceDone)), 'maintenanceDone');
    await _put(() => prefs.setString('checklists', _encode(_checklists)), 'checklists');
    await _put(() => prefs.setString('notes', _encode(_notes)), 'notes');
    await _put(() => prefs.setString('quizScores', _encode(_quizScores)), 'quizScores');
    final preRestore = _preRestoreBackup;
    if (preRestore != null) {
      await _put(() => prefs.setString('preRestoreBackup', preRestore), 'preRestoreBackup');
    }
  }

  /// ترميز JSON مع تعقيم NaN/Infinity (jsonEncode يرمي عليهم).
  String _encode(Object? value) => jsonEncode(sanitizeJsonValue(value));

  String _encodeList(Iterable<Map<String, dynamic>> items) =>
      _encode(items.toList());

  void setDarkMode(bool value) {
    _darkMode = value;
    _themePreference = value ? 'dark' : 'light';
    _save();
    notifyListeners();
  }

  /// تفضيل المظهر: 'light' أو 'dark' أو 'auto' (يتبع النظام).
  void setThemePreference(String value) {
    if (value != 'light' && value != 'dark' && value != 'auto') return;
    _themePreference = value;
    _darkMode = value == 'dark';
    _save();
    notifyListeners();
  }

  /// بيانات الفاتورة من الإعدادات (عنوان/اسم مهني/تليفون/عملة).
  void saveInvoiceSettings({
    String? title,
    String? professionalName,
    String? professionalPhone,
    String? currencySymbol,
    bool? showLogoOnInvoice,
    String? invoiceLogoBase64,
    bool clearLogo = false,
  }) {
    if (title != null) _invoiceTitle = title;
    if (professionalName != null) _professionalName = professionalName;
    if (professionalPhone != null) _professionalPhone = professionalPhone;
    if (currencySymbol != null && currencySymbol.isNotEmpty) {
      _currencySymbol = currencySymbol;
    }
    if (showLogoOnInvoice != null) {
      _showLogoOnInvoice = showLogoOnInvoice;
    }
    if (clearLogo) {
      _invoiceLogoBase64 = null;
    } else if (invoiceLogoBase64 != null) {
      _invoiceLogoBase64 = invoiceLogoBase64;
    }
    _save();
    notifyListeners();
  }

  void setFontScale(double value) {
    _fontScale = value.clamp(0.85, 1.4);
    _save();
    notifyListeners();
  }

  void setArabicDigits(bool value) {
    _arabicDigits = value;
    _save();
    notifyListeners();
  }

  void finishOnboarding() {
    _onboardingDone = true;
    _save();
    notifyListeners();
  }

  void markChapterCompleted(String id) {
    _completedChapters.add(id);
    _lastReadChapter = id;
    _save();
    notifyListeners();
  }

  void setLastRead(String id) {
    _lastReadChapter = id;
    _save();
    notifyListeners();
  }

  /// دمج تقدم مستورد (فصول مكتملة وعلامات) — إضافة بس، مفيش مسح
  /// لأي حاجة موجودة.
  void importProgress({
    required List<String> completed,
    required List<String> bookmarks,
  }) {
    _completedChapters.addAll(completed);
    _bookmarks.addAll(bookmarks);
    _save();
    notifyListeners();
  }

  void toggleBookmark(String id) {
    if (_bookmarks.contains(id)) {
      _bookmarks.remove(id);
    } else {
      _bookmarks.add(id);
    }
    _save();
    notifyListeners();
  }

  List<bool> checklistState(String id, int length) {
    final saved = _checklists[id];
    if (saved == null || saved.length != length) {
      _checklists[id] = List<bool>.filled(length, false);
    }
    return _checklists[id]!;
  }

  void setChecklistItem(String id, int index, bool value) {
    final list = _checklists[id];
    // الفهرس ممكن يطلع بره المدى لو عدد بنود القائمة اتغيّر بين نسختين.
    if (list == null || index < 0 || index >= list.length) return;
    list[index] = value;
    _save();
    notifyListeners();
  }

  void resetChecklist(String id) {
    final list = _checklists[id];
    if (list != null) {
      for (var i = 0; i < list.length; i++) {
        list[i] = false;
      }
      _save();
      notifyListeners();
    }
  }

  String noteFor(String id) => _notes[id] ?? '';

  // ---- ملاحظاتي (ملاحظات حرة) ----
  // تعديل 18/12/2026 (تنظيم القوائم): «ملاحظاتي» كانت بتبقى فاضية على
  // طول لأن مفيش صفحة ملاحظات أصلًا. الملاحظات الحرة بتتخزن في نفس
  // الخريطة الموجودة (المفتاح بيبدأ بـ free:) — نفس التخزين ونفس صيغة
  // النسخة الاحتياطية بالظبط، مفيش أي تغيير في الشكل.
  static const String _freeNotePrefix = 'free:';

  /// الملاحظات الحرة مرتبة من الأحدث للأقدم: (المفتاح، النص).
  List<MapEntry<String, String>> get freeNotes {
    final list = _notes.entries
        .where((e) => e.key.startsWith(_freeNotePrefix))
        .toList();
    list.sort((a, b) => b.key.compareTo(a.key));
    return List<MapEntry<String, String>>.unmodifiable(list);
  }

  /// ملاحظات الفصول (مفتاحها معرّف الفصل) — تظهر في «مكتبتي».
  List<MapEntry<String, String>> get chapterNotes {
    final list = _notes.entries
        .where((e) =>
            !e.key.startsWith(_freeNotePrefix) && e.value.trim().isNotEmpty)
        .toList();
    list.sort((a, b) => a.key.compareTo(b.key));
    return List<MapEntry<String, String>>.unmodifiable(list);
  }

  /// إضافة ملاحظة حرة جديدة (المفتاح فيه الوقت عشان الترتيب).
  void addFreeNote(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final key =
        '$_freeNotePrefix${DateTime.now().microsecondsSinceEpoch}';
    _notes[key] = clean;
    _save();
    notifyListeners();
  }

  void updateFreeNote(String key, String text) {
    if (!_notes.containsKey(key)) return;
    final clean = text.trim();
    if (clean.isEmpty) {
      _notes.remove(key);
    } else {
      _notes[key] = clean;
    }
    _save();
    notifyListeners();
  }

  void deleteFreeNote(String key) {
    _notes.remove(key);
    _save();
    notifyListeners();
  }

  void saveNote(String id, String text) {
    _notes[id] = text;
    _save();
    notifyListeners();
  }

  void saveQuizScore(String id, double score) {
    _quizScores[id] = score;
    _save();
    notifyListeners();
  }

  double get averageQuizScore {
    if (_quizScores.isEmpty) return 0;
    final sum = _quizScores.values.fold<double>(0, (a, b) => a + b);
    return sum / _quizScores.length;
  }

  /// اختيار مشروع التأسيس (يظبط الحاسبات والقوائم والمراجع عليه).
  void setProject(String type, int rooms, int floors) {
    _projectType = type;
    _rooms = rooms.clamp(1, 12);
    _floors = floors.clamp(1, 5);
    _save();
    notifyListeners();
  }

  /// معرّف فريد لمشروع جديد. `newProjectId` بالميلي ثانية، فحفظين في
  /// نفس الميلي ثانية (دبل تاب أو استيراد) كانوا بياخدوا نفس المعرّف
  /// ويفتحوا المشروع الغلط — بنضيف لاحقة لو المعرّف مستخدم.
  String _uniqueProjectId() {
    var id = newProjectId();
    var n = 0;
    while (_savedProjects.any((p) => p.id == id)) {
      n++;
      id = '${newProjectId()}_$n';
    }
    return id;
  }

  /// حفظ المشروع الحالي في قائمة «مشاريعي» (وينشّطه).
  /// لو مشروع بنفس النوع والغرف والأدوار موجود أصلاً، يُحدَّث
  /// تاريخه (واسمه لو أُعطي اسم جديد) بدل التكرار في القائمة.
  /// ترجع المشروع المحفوظ (الجديد أو المحدَّث).
  SavedProject saveProject({String? name, bool asNew = false}) {
    final now = DateTime.now();
    final cleanName = (name ?? '').trim();
    // الحفظ العادي بيحدّث المشروع النشط لو هو نفسه (نفس النوع والغرف
    // والأدوار). الدمج الصامت بمشروع تاني بنفس المواصفات اتشال: قبل كده
    // كان مشروعين مختلفين بنفس المواصفات بيتحولوا لواحد.
    if (!asNew) {
      final activeIndex = _activeProjectId == null
          ? -1
          : _savedProjects.indexWhere((p) => p.id == _activeProjectId);
      if (activeIndex >= 0) {
        final p = _savedProjects[activeIndex];
        if (p.type == _projectType &&
            p.rooms == _rooms &&
            p.floors == _floors) {
          final updated = p.copyWith(
            name: cleanName.isEmpty ? p.name : cleanName,
            lastModified: now,
            withEarthing: _withEarthing,
          );
          _savedProjects[activeIndex] = updated;
          _save();
          notifyListeners();
          return updated;
        }
      }
    }
    final project = SavedProject(
      id: _uniqueProjectId(),
      name: cleanName.isEmpty
          ? defaultProjectName(_projectType, _rooms, now)
          : cleanName,
      type: _projectType,
      rooms: _rooms,
      floors: _floors,
      lastModified: now,
      withEarthing: _withEarthing,
    );
    _savedProjects.insert(0, project);
    _activeProjectId = project.id;
    _save();
    notifyListeners();
    return project;
  }

  /// فتح مشروع محفوظ: يحمّله وينشّطه في المعالج والحاسبات.
  /// ترجع false لو المعرّف مش موجود.
  bool openProject(String id) {
    SavedProject? found;
    for (final p in _savedProjects) {
      if (p.id == id) found = p;
    }
    if (found == null) return false;
    _projectType = found.type;
    _rooms = found.rooms;
    _floors = found.floors;
    // اختيار التأريض المحفوظ مع المشروع يرجع معه (المعالج
    // والخطة والحاسبات تتصرف على أساسه فور الفتح).
    _withEarthing = found.withEarthing;
    _activeProjectId = found.id;
    _save();
    notifyListeners();
    return true;
  }

  /// حذف مشروع محفوظ (بعد تأكيد من الواجهة).
  /// لو كان المشروع النشط، يتفك التنشيط (projectType = '').
  /// ترجع false لو المعرّف مش موجود.
  bool deleteProject(String id) {
    final index = _savedProjects.indexWhere((p) => p.id == id);
    if (index < 0) return false;
    final wasActive = _activeProjectId == id;
    _savedProjects.removeAt(index);
    if (wasActive) {
      _activeProjectId = null;
      _projectType = '';
    }
    _save();
    notifyListeners();
    return true;
  }

  /// اختيار التأريض: بتوصيل أرضي (true) أو من غير أرضي (false).
  /// يظبط المعالج والحاسبات والقوائم على أساسه.
  /// ولو المشروع النشط هو نفسه الإعداد الحالي (نفس النوع
  /// والغرف والأدوار)، قيمته المخزنة تتحدّث معه عشان يفضل
  /// اختيار المشروع متزامناً مع اختيار المستخدم.
  /// (القيد مهم: لو المستخدم بيجهّز مشروع تاني مختلف، تغيير
  /// الاختيار مش لازم يخرب قيمة المشروع النشط القديم —
  /// قيمته هتتحفظ معه هو لما يتحفظ.)
  void setWithEarthing(bool value) {
    _withEarthing = value;
    if (_activeProjectId != null) {
      for (var i = 0; i < _savedProjects.length; i++) {
        final p = _savedProjects[i];
        if (p.id == _activeProjectId &&
            p.type == _projectType &&
            p.rooms == _rooms &&
            p.floors == _floors) {
          _savedProjects[i] = p.copyWith(withEarthing: value);
          break;
        }
      }
    }
    _save();
    notifyListeners();
  }

  /// حفظ خطة شغل جديدة.
  void addJob(JobPlan job) {
    _jobs.insert(0, job);
    _save();
    notifyListeners();
  }

  /// تحديث خطة شغل موجودة (مراحل، تسليم، بيانات).
  void updateJob(JobPlan job) {
    final index = _jobs.indexWhere((j) => j.id == job.id);
    if (index >= 0) {
      _jobs[index] = job;
      _save();
      notifyListeners();
    }
  }

  /// حذف خطة شغل.
  void deleteJob(String id) {
    _jobs.removeWhere((j) => j.id == id);
    _save();
    notifyListeners();
  }

  /// حفظ آخر تقدير من قسم المحاسبة (للتعبئة التلقائية في خطط الشغل).
  void setLastEstimate(Map<String, dynamic> estimate) {
    _lastEstimate = estimate;
    _save();
    notifyListeners();
  }

  /// مدخلات حاسبة محفوظة (تُملأ تلقائياً عند فتح الحاسبة).
  Map<String, double> calcInputsFor(String calculatorId) =>
      Map<String, double>.unmodifiable(_calcInputs[calculatorId] ?? {});

  void saveCalcInputs(String calculatorId, Map<String, double> values) {
    _calcInputs[calculatorId] = Map<String, double>.from(values);
    _save();
  }

  /// حاسبة النقط: عدد وسعر كل نوع (يتحفظ أول بأول).
  void setPointCount(String id, int count) {
    _pointCounts[id] = count;
    _save();
    notifyListeners();
  }

  void setPointPrice(String id, double price) {
    _pointPrices[id] = price;
    _save();
    notifyListeners();
  }

  /// نموذج محاسبة العميل (خامات/إضافات/دفعة/بيانات العميل).
  void saveBillingForm(Map<String, dynamic> form) {
    _billingForm = Map<String, dynamic>.from(form);
    _save();
    notifyListeners();
  }

  // --- حاسب الغرف (المرحلة 2): حفظ فوري عند كل تغيير ---

  void setCalcMode(PricingMode mode) {
    _calcMode = mode;
    _save();
    notifyListeners();
  }

  CalcRoom addCalcRoom(String name) {
    final room = CalcRoom(id: newCalcId('room'), name: name);
    _calcRooms.add(room);
    _save();
    notifyListeners();
    return room;
  }

  void updateCalcRoom(CalcRoom room) {
    final index = _calcRooms.indexWhere((r) => r.id == room.id);
    if (index >= 0) {
      _calcRooms[index] = room;
      _save();
      notifyListeners();
    }
  }

  void deleteCalcRoom(String id) {
    _calcRooms.removeWhere((r) => r.id == id);
    _save();
    notifyListeners();
  }

  CalcItem addCalcItem(String name) {
    final item = CalcItem(
      id: newCalcId('item'),
      name: name,
      currentPrice: 0,
      isNew: true,
    );
    _calcItems.add(item);
    _save();
    notifyListeners();
    return item;
  }

  void updateCalcItem(CalcItem item) {
    final index = _calcItems.indexWhere((i) => i.id == item.id);
    if (index >= 0) {
      _calcItems[index] = item;
      _save();
      notifyListeners();
    }
  }

  void deleteCalcItem(String id) {
    _calcItems.removeWhere((i) => i.id == id);
    for (final room in _calcRooms) {
      room.counts.remove(id);
    }
    _save();
    notifyListeners();
  }

  /// إرجاع غرفة اتمسحت بالتراجع (بنفس المعرّف والنقاط).
  void restoreCalcRoom(CalcRoom room) {
    if (_calcRooms.any((r) => r.id == room.id)) return;
    _calcRooms.add(room);
    _save();
    notifyListeners();
  }

  /// إرجاع بند اتمسح بالتراجع مع أعداده في الغرف (roomId -> عدد).
  void restoreCalcItem(CalcItem item, Map<String, int> countsByRoom) {
    if (_calcItems.any((i) => i.id == item.id)) return;
    _calcItems.add(item);
    for (final room in _calcRooms) {
      final count = countsByRoom[room.id] ?? 0;
      if (count > 0) room.counts[item.id] = count;
    }
    _save();
    notifyListeners();
  }

  void saveCalcMeta(Map<String, dynamic> meta) {
    _calcMeta = Map<String, dynamic>.from(meta);
    _save();
    notifyListeners();
  }

  // --- قسم الحسابات (المرحلة 2) ---

  /// قيد في سجل التغييرات (يُحتفظ بآخر 200 قيد).
  void _logChange(String clientId, String summary) {
    _accountLog.insert(
      0,
      ChangeLogEntry(
        id: newCalcId('log'),
        clientId: clientId,
        dateTime:
            DateTime.now().toIso8601String().substring(0, 16),
        summary: summary,
      ),
    );
    if (_accountLog.length > 200) {
      _accountLog = _accountLog.sublist(0, 200);
    }
  }

  List<ClientJob> jobsForClient(String clientId) =>
      _accountJobs.where((j) => j.clientId == clientId).toList();

  List<AccountPayment> paymentsForClient(String clientId) =>
      _accountPayments.where((p) => p.clientId == clientId).toList();

  List<ChangeLogEntry> logForClient(String clientId) =>
      _accountLog.where((e) => e.clientId == clientId).toList();

  void addAccountClient(AccountClient client) {
    _accountClients.insert(0, client);
    _save();
    notifyListeners();
  }

  void updateAccountClient(AccountClient client,
      {String? changeSummary}) {
    final index = _accountClients.indexWhere((c) => c.id == client.id);
    if (index >= 0) {
      _accountClients[index] = client;
      if (changeSummary != null) {
        _logChange(client.id, changeSummary);
      }
      _save();
      notifyListeners();
    }
  }

  /// حذف عميل: ينقله مع شغلاناته ودفعاته إلى أرشيف المحذوفات
  /// (قابل للاستعادة 30 يوماً) — لا يمسح نهائياً من هنا أبداً.
  void deleteAccountClient(String id) {
    final index = _accountClients.indexWhere((c) => c.id == id);
    if (index < 0) return;
    final client = _accountClients[index];
    final jobs = jobsForClient(id);
    final payments = paymentsForClient(id);
    // الفواتير وكشوف الخامات بتروح الأرشيف معاه — قبل كده كانت تفضل
    // معلقة على معرف عميل مش موجود وتدخل في إجماليات القسم.
    final clientInvoices =
        _invoices.where((i) => i.clientId == id).toList();
    final clientMaterials =
        _materialsLists.where((m) => m.clientId == id).toList();
    _accountTrash.insert(
      0,
      TrashEntry(
        id: newCalcId('trash'),
        kind: 'client',
        data: <String, dynamic>{
          'client': client.toJson(),
          'jobs': jobs.map((j) => j.toJson()).toList(),
          'payments': payments.map((p) => p.toJson()).toList(),
          'invoices': clientInvoices.map((i) => i.toJson()).toList(),
          'materials': clientMaterials.map((m) => m.toJson()).toList(),
        },
        deletedAt: DateTime.now().toIso8601String(),
      ),
    );
    _accountClients.removeAt(index);
    _accountJobs.removeWhere((j) => j.clientId == id);
    _accountPayments.removeWhere((p) => p.clientId == id);
    _invoices.removeWhere((i) => i.clientId == id);
    _materialsLists.removeWhere((m) => m.clientId == id);
    _logChange(id, 'تم حذف العميل «${client.name}» — راح لأرشيف المحذوفات');
    _save();
    notifyListeners();
  }

  void addClientJob(ClientJob job) {
    _accountJobs.insert(0, job);
    _logChange(
        job.clientId, 'شغلانة جديدة: ${job.description} — متفق ${formatMoney(job.agreedPrice, symbol: _currencySymbol)}');
    _save();
    notifyListeners();
  }

  void updateClientJob(ClientJob job, {String? changeSummary}) {
    final index = _accountJobs.indexWhere((j) => j.id == job.id);
    if (index >= 0) {
      _accountJobs[index] = job;
      if (changeSummary != null) {
        _logChange(job.clientId, changeSummary);
      }
      _save();
      notifyListeners();
    }
  }

  /// حذف شغلانة: تنتقل للأرشيف؛ ودفعاتها المخصَّصة تصبح دفعات
  /// عامة على حساب العميل (لا تضيع).
  void deleteClientJob(String id) {
    final index = _accountJobs.indexWhere((j) => j.id == id);
    if (index < 0) return;
    final job = _accountJobs[index];
    _accountTrash.insert(
      0,
      TrashEntry(
        id: newCalcId('trash'),
        kind: 'job',
        data: <String, dynamic>{'job': job.toJson()},
        deletedAt: DateTime.now().toIso8601String(),
      ),
    );
    _accountJobs.removeAt(index);
    _accountPayments = _accountPayments
        .map((p) => p.jobId == id
            ? AccountPayment(
                id: p.id,
                clientId: p.clientId,
                date: p.date,
                amount: p.amount,
                method: p.method,
                note: p.note,
              )
            : p)
        .toList();
    _logChange(job.clientId,
        'تم حذف شغلانة «${job.description}» — راحت لأرشيف المحذوفات');
    _save();
    notifyListeners();
  }

  /// ربط شغلانة بتقدير حاسب الغرف الحالي (عدد نقاط وسعر وسطور).
  void linkJobToCalculator(
    String jobId,
    int points,
    double total,
    List<InvoiceLine> lines,
  ) {
    final index = _accountJobs.indexWhere((j) => j.id == jobId);
    if (index < 0) return;
    final job = _accountJobs[index];
    job.linkedPoints = points;
    job.linkedTotal = total;
    job.linkedLines
      ..clear()
      ..addAll(lines);
    job.linkedAt = todayIso();
    _logChange(job.clientId,
        'رُبطت شغلانة «${job.description}» بتقدير الحاسب: ${pointsPhrase(points)} — ${formatMoney(total, symbol: _currencySymbol)}');
    _save();
    notifyListeners();
  }

  void addAccountPayment(AccountPayment payment) {
    _accountPayments.insert(0, payment);
    _logChange(payment.clientId,
        'دفعة مستلمة: ${formatMoney(payment.amount, symbol: _currencySymbol)} (${payment.method.title}) — ${formatDateIso(payment.date)}');
    _save();
    notifyListeners();
  }

  /// حذف دفعة (بتأكيد من الواجهة): يُسجَّل في سجل التغييرات.
  void deleteAccountPayment(String id) {
    final index = _accountPayments.indexWhere((p) => p.id == id);
    if (index < 0) return;
    final payment = _accountPayments[index];
    _accountPayments.removeAt(index);
    _logChange(payment.clientId,
        'تم حذف دفعة ${formatMoney(payment.amount, symbol: _currencySymbol)} بتاريخ ${formatDateIso(payment.date)}');
    _save();
    notifyListeners();
  }

  void addClientAgreement(String clientId, Agreement agreement) {
    final index = _accountClients.indexWhere((c) => c.id == clientId);
    if (index < 0) return;
    _accountClients[index].agreements.insert(0, agreement);
    _accountClients[index].updatedAt = todayIso();
    _logChange(clientId, 'اتفاق جديد (${formatDateIso(agreement.date)}): ${agreement.text}');
    _save();
    notifyListeners();
  }

  /// استعادة عنصر من الأرشيف. ترجع false لو تعذّرت الاستعادة
  /// (مثلاً شغلانة عميلها محذوف أيضاً).
  bool restoreTrashEntry(String trashId) {
    final index = _accountTrash.indexWhere((e) => e.id == trashId);
    if (index < 0) return false;
    final entry = _accountTrash[index];
    if (entry.kind == 'client') {
      final clientJson = entry.data['client'];
      if (clientJson is! Map<String, dynamic>) return false;
      final client = AccountClient.fromJson(clientJson);
      if (_accountClients.any((c) => c.id == client.id)) return false;
      final jobs = (entry.data['jobs'] as List? ?? <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(ClientJob.fromJson)
          .toList();
      final payments = (entry.data['payments'] as List? ?? <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(AccountPayment.fromJson)
          .toList();
      final invoices = (entry.data['invoices'] as List? ?? <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(Invoice.fromJson)
          .toList();
      final materials = (entry.data['materials'] as List? ?? <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(MaterialsList.fromJson)
          .toList();
      _accountClients.insert(0, client);
      _accountJobs.insertAll(0, jobs);
      _accountPayments.insertAll(0, payments);
      _invoices.insertAll(0, invoices);
      _materialsLists.insertAll(0, materials);
      _logChange(client.id, 'تمت استعادة العميل «${client.name}» من الأرشيف');
    } else if (entry.kind == 'job') {
      final jobJson = entry.data['job'];
      if (jobJson is! Map<String, dynamic>) return false;
      final job = ClientJob.fromJson(jobJson);
      if (!_accountClients.any((c) => c.id == job.clientId)) return false;
      if (_accountJobs.any((j) => j.id == job.id)) return false;
      _accountJobs.insert(0, job);
      _logChange(job.clientId,
          'تمت استعادة شغلانة «${job.description}» من الأرشيف');
    } else {
      return false;
    }
    _accountTrash.removeAt(index);
    _save();
    notifyListeners();
    return true;
  }

  /// مسح نهائي لعنصر من الأرشيف (بعد تأكيدين وكتابة «حذف» في الواجهة).
  void deleteTrashPermanently(String trashId) {
    _accountTrash.removeWhere((e) => e.id == trashId);
    _save();
    notifyListeners();
  }

  /// تاريخ آخر نسخة احتياطية للحسابات (يُحدَّث عند التصدير).
  void setAccountsBackupAt(String isoDateTime) {
    _accountsBackupAt = isoDateTime;
    _save();
    notifyListeners();
  }

  /// استيراد نسخة احتياطية: دمج آمن — تُضاف العناصر غير الموجودة
  /// فقط حسب المعرّف، ولا يُمسح أي عنصر حالي أبداً.
  void importAccountsBackup({
    required List<AccountClient> clients,
    required List<ClientJob> jobs,
    required List<AccountPayment> payments,
    required List<ChangeLogEntry> log,
    List<Invoice> invoices = const <Invoice>[],
    List<MaterialsList> materials = const <MaterialsList>[],
    List<CalcItem> calcItems = const <CalcItem>[],
    List<CalcRoom> calcRooms = const <CalcRoom>[],
    String? calcMode,
    Map<String, dynamic> calcMeta = const <String, dynamic>{},
    Map<String, dynamic> settings = const <String, dynamic>{},
    List<SavedProject> savedProjects = const <SavedProject>[],
    bool? withEarthing,
  }) {
    final existingClientIds = _accountClients.map((c) => c.id).toSet();
    final existingJobIds = _accountJobs.map((j) => j.id).toSet();
    final existingPaymentIds = _accountPayments.map((p) => p.id).toSet();
    final existingLogIds = _accountLog.map((e) => e.id).toSet();
    final existingInvoiceIds = _invoices.map((i) => i.id).toSet();
    final existingMaterialsIds = _materialsLists.map((m) => m.id).toSet();
    var added = 0;
    for (final c in clients) {
      if (!existingClientIds.contains(c.id)) {
        _accountClients.add(c);
        added++;
      }
    }
    for (final j in jobs) {
      if (!existingJobIds.contains(j.id)) {
        _accountJobs.add(j);
        added++;
      }
    }
    for (final p in payments) {
      if (!existingPaymentIds.contains(p.id)) {
        _accountPayments.add(p);
        added++;
      }
    }
    for (final e in log) {
      if (!existingLogIds.contains(e.id)) _accountLog.add(e);
    }
    for (final i in invoices) {
      if (!existingInvoiceIds.contains(i.id)) {
        _invoices.add(i);
        added++;
      }
    }
    for (final m in materials) {
      if (!existingMaterialsIds.contains(m.id)) {
        _materialsLists.add(m);
        added++;
      }
    }
    if (calcItems.isNotEmpty) {
      final existingItemIds = _calcItems.map((i) => i.id).toSet();
      for (final i in calcItems) {
        if (!existingItemIds.contains(i.id)) {
          _calcItems.add(i);
          added++;
        }
      }
    }
    if (calcRooms.isNotEmpty) {
      final existingRoomIds = _calcRooms.map((r) => r.id).toSet();
      for (final r in calcRooms) {
        if (!existingRoomIds.contains(r.id)) {
          _calcRooms.add(r);
          added++;
        }
      }
    }
    if (calcMode != null) _calcMode = pricingModeFromId(calcMode);
    if (calcMeta.isNotEmpty) _calcMeta = Map<String, dynamic>.from(calcMeta);
    // دمج المشاريع المحفوظة (غير الموجودة فقط — لا يُمسح أي مشروع حالي).
    if (savedProjects.isNotEmpty) {
      final existingIds = _savedProjects.map((p) => p.id).toSet();
      for (final p in savedProjects) {
        if (!existingIds.contains(p.id)) _savedProjects.add(p);
      }
    }
    if (withEarthing != null) _withEarthing = withEarthing;
    if (settings.isNotEmpty) {
      if (settings['invoiceTitle'] is String) {
        _invoiceTitle = settings['invoiceTitle'] as String;
      }
      if (settings['professionalName'] is String) {
        _professionalName = settings['professionalName'] as String;
      }
      if (settings['professionalPhone'] is String) {
        _professionalPhone = settings['professionalPhone'] as String;
      }
      if (settings['currencySymbol'] is String &&
          (settings['currencySymbol'] as String).isNotEmpty) {
        _currencySymbol = settings['currencySymbol'] as String;
      }
      if (settings['showLogoOnInvoice'] is bool) {
        _showLogoOnInvoice = settings['showLogoOnInvoice'] as bool;
      }
      if (settings['invoiceLogoBase64'] is String) {
        _invoiceLogoBase64 = settings['invoiceLogoBase64'] as String;
      }
      if (settings['themePreference'] is String) {
        final theme = settings['themePreference'] as String;
        if (theme == 'light' || theme == 'dark' || theme == 'auto') {
          _themePreference = theme;
          _darkMode = theme == 'dark';
        }
      }
    }
    _logChange('', 'تم استيراد نسخة احتياطية ($added عنصر جديد)');
    _save();
    notifyListeners();
  }

  /// نص النسخة الاحتياطية الكاملة (v3) من الحالة الحالية:
  /// ملف واحد فيه كل شيء — الحسابات والحاسب والإعدادات
  /// والتقدم وبيانات التطبيق. (انظر lib/core/backup.dart)
  String fullBackupJsonString() => encodeFullBackup(
        FullBackupData(
          exportedAt: DateTime.now().toIso8601String(),
          clients: List<AccountClient>.from(_accountClients),
          jobs: List<ClientJob>.from(_accountJobs),
          payments: List<AccountPayment>.from(_accountPayments),
          log: List<ChangeLogEntry>.from(_accountLog),
          invoices: List<Invoice>.from(_invoices),
          materials: List<MaterialsList>.from(_materialsLists),
          trash: List<TrashEntry>.from(_accountTrash),
          calcItems: List<CalcItem>.from(_calcItems),
          calcRooms: List<CalcRoom>.from(_calcRooms),
          calcMode: _calcMode.id,
          calcMeta: Map<String, dynamic>.from(_calcMeta),
          pointCounts: Map<String, int>.from(_pointCounts),
          pointPrices: Map<String, double>.from(_pointPrices),
          calcInputs: Map<String, Map<String, double>>.from(_calcInputs),
          lastEstimate: Map<String, dynamic>.from(_lastEstimate),
          billingForm: Map<String, dynamic>.from(_billingForm),
          invoiceTitle: _invoiceTitle,
          professionalName: _professionalName,
          professionalPhone: _professionalPhone,
          currencySymbol: _currencySymbol,
          showLogoOnInvoice: _showLogoOnInvoice,
          invoiceLogoBase64: _invoiceLogoBase64,
          themePreference: _themePreference,
          fontScale: _fontScale,
          arabicDigits: _arabicDigits,
          completed: _completedChapters.toList(),
          bookmarks: _bookmarks.toList(),
          lastRead: _lastReadChapter,
          checklists: Map<String, List<bool>>.from(_checklists),
          trainingScores: Map<String, double>.from(_trainingScores),
          maintenanceDone: Map<String, String>.from(_maintenanceDone),
          notes: Map<String, String>.from(_notes),
          quizScores: Map<String, double>.from(_quizScores),
          projectType: _projectType,
          rooms: _rooms,
          floors: _floors,
          savedProjects: List<SavedProject>.from(_savedProjects),
          activeProjectId: _activeProjectId,
          withEarthing: _withEarthing,
          jobPlans: List<JobPlan>.from(_jobs),
          onboardingDone: _onboardingDone,
        ),
      );

  /// استعادة نسخة احتياطية كاملة (v3): استبدال كل بيانات
  /// الحسابات والحاسب والإعدادات والتقدم الحالية بمحتوى الملف.
  /// تُستدعى فقط بعد تحقق صارم من الملف (parseFullBackup)
  /// وتأكيد واضح من المستخدم — البيانات الحالية تُفقد.
  void restoreFullBackup(FullBackupData data) {
    // نسخة أمان من البيانات الحالية قبل الاستبدال: استعادة ملف غلط
    // بقت قابلة للتراجع بدل ما تضيع البيانات نهائياً.
    _preRestoreBackup = fullBackupJsonString();
    _accountClients = List<AccountClient>.from(data.clients);
    _accountJobs = List<ClientJob>.from(data.jobs);
    _accountPayments = List<AccountPayment>.from(data.payments);
    _accountLog = List<ChangeLogEntry>.from(data.log);
    _invoices = List<Invoice>.from(data.invoices);
    _materialsLists = List<MaterialsList>.from(data.materials);
    _accountTrash = List<TrashEntry>.from(data.trash);
    _calcItems = List<CalcItem>.from(data.calcItems);
    _calcRooms = List<CalcRoom>.from(data.calcRooms);
    _calcMode = pricingModeFromId(data.calcMode);
    _calcMeta = Map<String, dynamic>.from(data.calcMeta);
    _pointCounts
      ..clear()
      ..addAll(data.pointCounts);
    _pointPrices
      ..clear()
      ..addAll(data.pointPrices);
    _calcInputs
      ..clear()
      ..addAll(data.calcInputs);
    _lastEstimate = Map<String, dynamic>.from(data.lastEstimate);
    _billingForm = Map<String, dynamic>.from(data.billingForm);
    _invoiceTitle = data.invoiceTitle;
    _professionalName = data.professionalName;
    _professionalPhone = data.professionalPhone;
    _currencySymbol = data.currencySymbol;
    _showLogoOnInvoice = data.showLogoOnInvoice;
    _invoiceLogoBase64 = data.invoiceLogoBase64;
    _themePreference = data.themePreference;
    _darkMode = data.themePreference == 'dark';
    _fontScale = data.fontScale;
    _arabicDigits = data.arabicDigits;
    _completedChapters
      ..clear()
      ..addAll(data.completed);
    _bookmarks
      ..clear()
      ..addAll(data.bookmarks);
    _lastReadChapter = data.lastRead;
    _checklists
      ..clear()
      ..addAll(data.checklists);
    _trainingScores
      ..clear()
      ..addAll(data.trainingScores);
    _maintenanceDone
      ..clear()
      ..addAll(data.maintenanceDone);
    _notes
      ..clear()
      ..addAll(data.notes);
    _quizScores
      ..clear()
      ..addAll(data.quizScores);
    _projectType = data.projectType;
    _rooms = data.rooms;
    _floors = data.floors;
    _savedProjects = List<SavedProject>.from(data.savedProjects);
    _activeProjectId = data.activeProjectId;
    if (_activeProjectId != null &&
        !_savedProjects.any((p) => p.id == _activeProjectId)) {
      _activeProjectId = null;
    }
    _withEarthing = data.withEarthing;
    _jobs = List<JobPlan>.from(data.jobPlans);
    _onboardingDone = data.onboardingDone;
    _logChange('', 'تمت استعادة نسخة احتياطية كاملة (استبدال)');
    _save();
    notifyListeners();
  }

  /// نص النسخة الاحتياطية اللي كانت قبل آخر استعادة (null لو مفيش).
  String? get preRestoreBackup => _preRestoreBackup;

  /// يرجع البيانات اللي كانت قبل آخر استعادة كاملة.
  /// ترجع false لو مفيش نسخة محفوظة أو كانت تالفة.
  bool restorePreRestoreBackup() {
    final raw = _preRestoreBackup;
    if (raw == null) return false;
    final parsed = parseFullBackup(raw);
    if (parsed == null) return false;
    _preRestoreBackup = null;
    restoreFullBackup(parsed);
    return true;
  }

  // --- الفواتير وكشوف الخامات ---

  void addInvoice(Invoice invoice) {
    _invoices.insert(0, invoice);
    _save();
    notifyListeners();
  }

  /// حذف فاتورة (بتأكيد من الواجهة). الشغلانة والدفعات لا تُمسّ:
  /// الفاتورة مستند فقط، والمال يعيش في الشغلانة.
  void deleteInvoice(String id) {
    _invoices.removeWhere((i) => i.id == id);
    _save();
    notifyListeners();
  }

  void addMaterialsList(MaterialsList list) {
    _materialsLists.insert(0, list);
    if (list.clientId != null && list.isSupplier) {
      _logChange(list.clientId!,
          'كشف خامات على الحساب: ${formatMoney(list.total, symbol: _currencySymbol)}');
    }
    _save();
    notifyListeners();
  }

  void updateMaterialsList(MaterialsList list) {
    final index = _materialsLists.indexWhere((m) => m.id == list.id);
    if (index >= 0) {
      _materialsLists[index] = list;
      _save();
      notifyListeners();
    }
  }

  /// حذف كشف خامات (بتأكيد من الواجهة). يُسجَّل في سجل العميل
  /// إن كان مربوطاً به.
  void deleteMaterialsList(String id) {
    final index = _materialsLists.indexWhere((m) => m.id == id);
    if (index < 0) return;
    final list = _materialsLists[index];
    _materialsLists.removeAt(index);
    if (list.clientId != null) {
      _logChange(list.clientId!,
          'تم حذف كشف خامات (${formatMoney(list.total, symbol: _currencySymbol)})');
    }
    _save();
    notifyListeners();
  }

  /// نتيجة تدريب (أفضل نتيجة لكل تمرين).
  void saveTrainingScore(String id, double score) {
    final old = _trainingScores[id] ?? 0;
    if (score > old) _trainingScores[id] = score;
    _save();
    notifyListeners();
  }

  double? trainingScore(String id) => _trainingScores[id];

  double get averageTrainingScore {
    if (_trainingScores.isEmpty) return 0;
    final sum = _trainingScores.values.fold<double>(0, (a, b) => a + b);
    return sum / _trainingScores.length;
  }

  /// تسجيل إتمام تذكير صيانة دورية (اليوم).
  void markMaintenanceDone(String id) {
    _maintenanceDone[id] = DateTime.now().toIso8601String().substring(0, 10);
    _save();
    notifyListeners();
  }

  String? maintenanceDoneDate(String id) => _maintenanceDone[id];

  /// مسح كل التقدم (من الإعدادات).
  Future<void> clearProgress() async {
    _completedChapters.clear();
    _bookmarks.clear();
    _checklists.clear();
    _notes.clear();
    _quizScores.clear();
    _trainingScores.clear();
    _lastReadChapter = null;
    await _save();
    notifyListeners();
  }
}
