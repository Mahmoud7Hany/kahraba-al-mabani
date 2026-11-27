// app_state.dart — حالة التطبيق المشتركة
// ChangeNotifier بسيط يحفظ كل شيء في SharedPreferences أول بأول
// عند أي تغيير، ويعيد تحميلها عند التشغيل قبل أول شاشة، بحيث
// لا يضيع أي إدخال لو التطبيق اتقفل واتفتح: الوضع الغامق، وحجم
// الخط، واختيارات معالج التأسيس، ومدخلات الحاسبات، وحاسبة النقط
// وبيانات محاسبة الزبون، وخطط الشغل، والتقدم والعلامات والملاحظات،
// ونتائج الاختبارات والتدريب، والإعدادات.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/jobs.dart';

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

  // --- معالج التأسيس: نوع المشروع المختار (يظبط باقي التطبيق) ---
  String _projectType = '';
  int _rooms = 3;
  int _floors = 1;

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

  // --- نموذج محاسبة الزبون (خامات/إضافات/دفعة/اسم الزبون...) ---
  Map<String, dynamic> _billingForm = <String, dynamic>{};

  // --- نتائج التدريب (أفضل نتيجة لكل تمرين) ---
  final Map<String, double> _trainingScores = <String, double>{};

  // --- الصيانة الدورية: آخر مرة اتعملت (معرّف -> تاريخ) ---
  final Map<String, String> _maintenanceDone = <String, String>{};

  bool get darkMode => _darkMode;
  double get fontScale => _fontScale;
  bool get arabicDigits => _arabicDigits;
  bool get onboardingDone => _onboardingDone;
  Set<String> get completedChapters => _completedChapters;
  Set<String> get bookmarks => _bookmarks;
  String? get lastReadChapter => _lastReadChapter;
  String get projectType => _projectType;
  int get rooms => _rooms;
  int get floors => _floors;
  List<JobPlan> get jobs => List<JobPlan>.unmodifiable(_jobs);
  Map<String, dynamic> get lastEstimate =>
      Map<String, dynamic>.unmodifiable(_lastEstimate);
  Map<String, int> get pointCounts => Map<String, int>.unmodifiable(_pointCounts);
  Map<String, double> get pointPrices =>
      Map<String, double>.unmodifiable(_pointPrices);
  Map<String, dynamic> get billingForm =>
      Map<String, dynamic>.unmodifiable(_billingForm);

  /// تحميل الحالة المحفوظة (يُستدعى مرة واحدة عند التشغيل قبل أول شاشة).
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _darkMode = prefs.getBool('darkMode') ?? false;
    _fontScale = prefs.getDouble('fontScale') ?? 1.0;
    _arabicDigits = prefs.getBool('arabicDigits') ?? false;
    _onboardingDone = prefs.getBool('onboardingDone') ?? false;
    _completedChapters.addAll(prefs.getStringList('completed') ?? <String>[]);
    _bookmarks.addAll(prefs.getStringList('bookmarks') ?? <String>[]);
    _lastReadChapter = prefs.getString('lastRead');
    _projectType = prefs.getString('projectType') ?? '';
    _rooms = prefs.getInt('rooms') ?? 3;
    _floors = prefs.getInt('floors') ?? 1;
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
    notifyListeners();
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

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkMode', _darkMode);
    await prefs.setDouble('fontScale', _fontScale);
    await prefs.setBool('arabicDigits', _arabicDigits);
    await prefs.setBool('onboardingDone', _onboardingDone);
    await prefs.setStringList('completed', _completedChapters.toList());
    await prefs.setStringList('bookmarks', _bookmarks.toList());
    if (_lastReadChapter != null) {
      await prefs.setString('lastRead', _lastReadChapter!);
    }
    await prefs.setString('projectType', _projectType);
    await prefs.setInt('rooms', _rooms);
    await prefs.setInt('floors', _floors);
    await prefs.setString('jobs', jobsToJson(_jobs));
    await prefs.setString('lastEstimate', jsonEncode(_lastEstimate));
    await prefs.setString('billingForm', jsonEncode(_billingForm));
    await prefs.setString('calcInputs', jsonEncode(_calcInputs));
    await prefs.setString('pointCounts', jsonEncode(_pointCounts));
    await prefs.setString('pointPrices', jsonEncode(_pointPrices));
    await prefs.setString('trainingScores', jsonEncode(_trainingScores));
    await prefs.setString('maintenanceDone', jsonEncode(_maintenanceDone));
    await prefs.setString('checklists', jsonEncode(_checklists));
    await prefs.setString('notes', jsonEncode(_notes));
    await prefs.setString('quizScores', jsonEncode(_quizScores));
  }

  void setDarkMode(bool value) {
    _darkMode = value;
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
    _checklists[id]?[index] = value;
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

  double? quizScore(String id) => _quizScores[id];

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

  /// نموذج محاسبة الزبون (خامات/إضافات/دفعة/بيانات الزبون).
  void saveBillingForm(Map<String, dynamic> form) {
    _billingForm = Map<String, dynamic>.from(form);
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
