// project_earthing_sync_test.dart — اختبارات مزامنة التأريض مع المشاريع (1.4.1)
// - نموذج SavedProject: withEarthing في JSON (ذهاب وعودة + نسخة قديمة)
// - AppState: saveProject يخزّن الأرضي، openProject يرجّعه،
//   setWithEarthing يحدّث المشروع النشط، والحفظ ينشّط المشروع.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/core/projects.dart';
import 'package:kahraba_al_mabani/features/founding/founding_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _freshState(
    [Map<String, Object> initial = const <String, Object>{}]) async {
  SharedPreferences.setMockInitialValues(initial);
  final state = AppState();
  await state.load();
  return state;
}

void main() {
  group('SavedProject مع التأريض', () {
    test('ذهاب وعودة يحفظ withEarthing=false', () {
      final p = SavedProject(
        id: 'proj_1',
        name: 'شقة',
        type: 'apartment',
        rooms: 3,
        floors: 1,
        lastModified: DateTime(2026, 11, 30, 10, 0),
        withEarthing: false,
      );
      final back = SavedProject.fromJson(p.toJson());
      expect(back.withEarthing, false);
      expect(back.id, p.id);
    });

    test('JSON قديم من غير الحقل → بتوصيل أرضي (true)', () {
      final back = SavedProject.fromJson(<String, dynamic>{
        'id': 'proj_old',
        'name': 'بيت قديم',
        'type': 'house',
        'rooms': 4,
        'floors': 2,
        'lastModified': '2026-11-29T10:00:00.000',
      });
      expect(back.withEarthing, true);
    });

    test('copyWith يغيّر التأريض ويحافظ على الباقي', () {
      final p = SavedProject(
        id: 'proj_1',
        name: 'شقة',
        type: 'apartment',
        rooms: 3,
        floors: 1,
        lastModified: DateTime(2026, 11, 30, 10, 0),
      );
      expect(p.withEarthing, true);
      final changed = p.copyWith(withEarthing: false);
      expect(changed.withEarthing, false);
      expect(changed.id, p.id);
      expect(changed.name, p.name);
    });
  });

  group('AppState: التأريض مع المشاريع', () {
    test('saveProject يخزّن الأرضي الحالي (إنشاء)', () async {
      final state = await _freshState();
      state.setProject('apartment', 3, 1);
      state.setWithEarthing(false);
      final saved = state.saveProject(name: 'شقة من غير أرضي');
      expect(saved.withEarthing, false);
      expect(state.savedProjects.single.withEarthing, false);
    });

    test('إعادة الحفظ تحدّث التأريض المخزّن (تحديث)', () async {
      final state = await _freshState();
      state.setProject('apartment', 3, 1);
      state.saveProject(name: 'شقة');
      expect(state.savedProjects.single.withEarthing, true);
      state.setWithEarthing(false);
      // إعادة الحفظ بنفس النوع والغرف والأدوار تحدّث بدل التكرار.
      state.saveProject(name: 'شقة');
      expect(state.savedProjects.length, 1);
      expect(state.savedProjects.single.withEarthing, false);
    });

    test('openProject يرجّع اختيار التأريض المحفوظ', () async {
      final state = await _freshState();
      // مشروع «من غير أرضي» محفوظ أولاً.
      state.setProject('house', 4, 2);
      state.setWithEarthing(false);
      final saved = state.saveProject(name: 'بيت من غير أرضي');
      // مشروع تانٍ «بتوصيل أرضي» يبقى هو النشط والاختيار العام true.
      state.setProject('apartment', 3, 1);
      state.setWithEarthing(true);
      state.saveProject(name: 'شقة');
      expect(state.withEarthing, true);
      // فتح الأول يرجّع اختياره المخزّن (من غير أرضي).
      expect(state.openProject(saved.id), true);
      expect(state.withEarthing, false);
      expect(state.projectType, 'house');
      expect(state.rooms, 4);
      expect(state.floors, 2);
    });

    test('setWithEarthing يحدّث المشروع النشط المخزّن', () async {
      final state = await _freshState();
      state.setProject('apartment', 3, 1);
      state.saveProject(name: 'شقة');
      expect(state.savedProjects.single.withEarthing, true);
      state.setWithEarthing(false);
      expect(state.savedProjects.single.withEarthing, false);
      state.setWithEarthing(true);
      expect(state.savedProjects.single.withEarthing, true);
    });

    test('setWithEarthing من غير مشروع نشط يظبط العام بس', () async {
      final state = await _freshState();
      expect(state.activeProjectId, isNull);
      state.setWithEarthing(false);
      expect(state.withEarthing, false);
      expect(state.savedProjects, isEmpty);
    });
  });

  group('الحفظ ينشّط المشروع (تسلسل المعالج)', () {
    test('setProject + setWithEarthing + saveProject → projectType مش فاضي',
        () async {
      final state = await _freshState();
      // الحالة فاضية زي أول مرة (مفيش مشروع قبل كده).
      expect(state.projectType, isEmpty);
      state.setProject('house', 4, 2);
      state.setWithEarthing(false);
      final saved = state.saveProject(name: 'بيت الاختبار');
      expect(state.projectType, 'house');
      expect(state.rooms, 4);
      expect(state.floors, 2);
      expect(state.withEarthing, false);
      expect(state.activeProjectId, saved.id);
      expect(state.activeProject, isNotNull);
      expect(state.activeProject!.withEarthing, false);
    });

    testWidgets('زرار الحفظ في المعالج ينشّط المشروع في الرئيسية',
        (tester) async {
      final state = await _freshState();
      await tester.pumpWidget(
        MaterialApp(home: FoundingPage(state: state)),
      );
      await tester.pumpAndSettle();
      expect(state.projectType, isEmpty);
      // الزر تحت الفولد في ListView كسول — اسكرول لحد ما يظهر
      // (الصفحة فيها Scrollable تانٍ: GridView الأنواع، فأول
      // Scrollable في الشجرة هو بتاع الـ ListView).
      await tester.scrollUntilVisible(
        find.text('احفظ ده كمشروعي'),
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('احفظ ده كمشروعي'));
      await tester.pump();
      // بعد الحفظ: الرئيسية تعرض اسم المشروع مش «لم تختر بعد».
      expect(state.projectType, isNotEmpty);
      expect(state.activeProjectId, isNotNull);
      expect(state.activeProject, isNotNull);
    });
  });
}
