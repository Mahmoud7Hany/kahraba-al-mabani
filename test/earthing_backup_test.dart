// earthing_backup_test.dart — اختبارات حفظ اختيار التأريض
// والمشاريع في النسخة الاحتياطية الكاملة (v3):
// ترميز وتحليل ذهاب وعودة، ونسخة قديمة من غير الحقول
// الجديدة تُقبل بقيم افتراضية بدل رفض الملف كله.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/core/accounts.dart';
import 'package:kahraba_al_mabani/core/backup.dart';
import 'package:kahraba_al_mabani/core/calculator.dart';
import 'package:kahraba_al_mabani/core/jobs.dart';
import 'package:kahraba_al_mabani/core/projects.dart';
import 'package:shared_preferences/shared_preferences.dart';

FullBackupData _sampleBackup({
  List<SavedProject> projects = const <SavedProject>[],
  String? activeId,
  bool withEarthing = true,
}) {
  return FullBackupData(
    exportedAt: '2026-11-30T10:00:00.000',
    clients: <AccountClient>[],
    jobs: <ClientJob>[],
    payments: <AccountPayment>[],
    log: <ChangeLogEntry>[],
    invoices: <Invoice>[],
    materials: <MaterialsList>[],
    trash: <TrashEntry>[],
    calcItems: List<CalcItem>.from(defaultCalcItems),
    calcRooms: <CalcRoom>[],
    calcMode: 'normal',
    calcMeta: <String, dynamic>{},
    pointCounts: <String, int>{},
    pointPrices: <String, double>{},
    calcInputs: <String, Map<String, double>>{},
    lastEstimate: <String, dynamic>{},
    billingForm: <String, dynamic>{},
    invoiceTitle: 'فاتورة أعمال كهرباء',
    professionalName: 'محمود',
    professionalPhone: '',
    currencySymbol: 'ج.م',
    showLogoOnInvoice: true,
    invoiceLogoBase64: null,
    themePreference: 'light',
    fontScale: 1.0,
    arabicDigits: false,
    completed: <String>[],
    bookmarks: <String>[],
    lastRead: null,
    checklists: <String, List<bool>>{},
    trainingScores: <String, double>{},
    maintenanceDone: <String, String>{},
    notes: <String, String>{},
    quizScores: <String, double>{},
    projectType: 'apartment',
    rooms: 3,
    floors: 1,
    savedProjects: projects,
    activeProjectId: activeId,
    withEarthing: withEarthing,
    jobPlans: <JobPlan>[],
    onboardingDone: false,
  );
}

void main() {
  test('ترميز وتحليل ذهاب وعودة: مشاريع وتأريض يرجعون كما هم', () {
    final projects = <SavedProject>[
      SavedProject(
        id: 'proj_1',
        name: 'شقة المعادي',
        type: 'apartment',
        rooms: 3,
        floors: 1,
        lastModified: DateTime(2026, 11, 30, 10, 0),
      ),
      SavedProject(
        id: 'proj_2',
        name: 'بيت العيلة',
        type: 'house',
        rooms: 4,
        floors: 2,
        lastModified: DateTime(2026, 11, 29, 9, 30),
      ),
    ];
    final data = _sampleBackup(
      projects: projects,
      activeId: 'proj_2',
      withEarthing: false,
    );
    final parsed = parseFullBackup(encodeFullBackup(data));
    expect(parsed, isNotNull);
    expect(parsed!.savedProjects.length, 2);
    expect(parsed.savedProjects[0].name, 'شقة المعادي');
    expect(parsed.savedProjects[1].type, 'house');
    expect(parsed.activeProjectId, 'proj_2');
    expect(parsed.withEarthing, false);
  });

  test('نسخة قديمة من غير الحقول الجديدة تُقبل بالافتراضي', () {
    final data = _sampleBackup(withEarthing: true);
    final json =
        jsonDecode(encodeFullBackup(data)) as Map<String, dynamic>;
    final app = json['app'] as Map<String, dynamic>;
    app.remove('savedProjects');
    app.remove('activeProjectId');
    app.remove('withEarthing');
    final parsed = parseFullBackup(jsonEncode(json));
    expect(parsed, isNotNull);
    expect(parsed!.savedProjects, isEmpty);
    expect(parsed.activeProjectId, isNull);
    expect(parsed.withEarthing, true);
  });

  test('مشروع تالف في النسخة يُتخطَّى وباقي النسخة تُقبل', () {
    final data = _sampleBackup(
      projects: <SavedProject>[
        SavedProject(
          id: 'proj_1',
          name: 'شقة',
          type: 'apartment',
          rooms: 3,
          floors: 1,
          lastModified: DateTime(2026, 11, 30),
        ),
      ],
    );
    final json =
        jsonDecode(encodeFullBackup(data)) as Map<String, dynamic>;
    final app = json['app'] as Map<String, dynamic>;
    (app['savedProjects'] as List).add(<String, dynamic>{'id': 'bad'});
    final parsed = parseFullBackup(jsonEncode(json));
    expect(parsed, isNotNull);
    expect(parsed!.savedProjects.length, 1);
    expect(parsed.savedProjects[0].id, 'proj_1');
  });

  test('استعادة نسخة كاملة تطبّق المشاريع والتأريض على الحالة',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = AppState();
    await state.load();
    expect(state.withEarthing, true);

    final data = _sampleBackup(
      projects: <SavedProject>[
        SavedProject(
          id: 'proj_9',
          name: 'محل وسط البلد',
          type: 'shop',
          rooms: 1,
          floors: 1,
          lastModified: DateTime(2026, 11, 30),
        ),
      ],
      activeId: 'proj_9',
      withEarthing: false,
    );
    state.restoreFullBackup(data);
    expect(state.savedProjects.length, 1);
    expect(state.activeProjectId, 'proj_9');
    expect(state.activeProject?.name, 'محل وسط البلد');
    expect(state.withEarthing, false);
    expect(state.projectType, 'apartment');
  });

  test('تصدير الحالة يتضمن المشاريع والتأريض', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final state = AppState();
    await state.load();
    state.setProject('villa', 5, 2);
    state.saveProject(name: 'فيلا التجمع');
    state.setWithEarthing(false);
    final parsed = parseFullBackup(state.fullBackupJsonString());
    expect(parsed, isNotNull);
    expect(parsed!.savedProjects.length, 1);
    expect(parsed.savedProjects[0].name, 'فيلا التجمع');
    expect(parsed.withEarthing, false);
    expect(parsed.activeProjectId, parsed.savedProjects[0].id);
  });
}
