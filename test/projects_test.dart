// projects_test.dart — اختبارات المشاريع المحفوظة («مشاريعي»)
// نموذج SavedProject (JSON ذهاب وعودة + تحليل متسامح)، ودوال
// AppState: حفظ/فتح/حذف، وتحديث المشروع النشط بدل التكرار،
// والحفظ كنسخة جديدة، وحذف المشروع النشط يفك التنشيط،
// واختيار التأريض وحفظه.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/core/projects.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _freshState(
    [Map<String, Object> initial = const <String, Object>{}]) async {
  SharedPreferences.setMockInitialValues(initial);
  final state = AppState();
  await state.load();
  return state;
}

SavedProject _sample({
  String id = 'proj_1',
  String name = 'شقة المعادي',
  String type = 'apartment',
  int rooms = 3,
  int floors = 1,
}) =>
    SavedProject(
      id: id,
      name: name,
      type: type,
      rooms: rooms,
      floors: floors,
      lastModified: DateTime(2026, 11, 30, 10, 0),
    );

void main() {
  group('نموذج SavedProject', () {
    test('JSON ذهاب وعودة يحفظ كل الحقول', () {
      final p = _sample();
      final back = SavedProject.fromJson(p.toJson());
      expect(back.id, p.id);
      expect(back.name, p.name);
      expect(back.type, p.type);
      expect(back.rooms, p.rooms);
      expect(back.floors, p.floors);
      expect(back.lastModified, p.lastModified);
      expect(back.typeTitle, 'شقة');
    });

    test('نوع غريب عنوانه «مشروع»', () {
      expect(_sample(type: 'castle').typeTitle, 'مشروع');
    });

    test('fromJson يرمي على حقل أساسي ناقص', () {
      expect(() => SavedProject.fromJson(<String, dynamic>{'id': 'x'}),
          throwsFormatException);
      expect(
          () => SavedProject.fromJson(<String, dynamic>{
                'id': 'x',
                'name': 'n',
                'type': 'apartment',
              }),
          throwsFormatException);
    });

    test('الغرف والأدوار خارج النطاق تُضبط عند التحليل', () {
      final p = SavedProject.fromJson(<String, dynamic>{
        'id': 'x',
        'name': 'n',
        'type': 'house',
        'rooms': 99,
        'floors': 0,
        'lastModified': '2026-11-30T10:00:00.000',
      });
      expect(p.rooms, 12);
      expect(p.floors, 1);
    });

    test('projectsFromJson متسامح: تالف يرجع فارغاً، وعنصر تالف يُتخطَّى',
        () {
      expect(projectsFromJson(null), isEmpty);
      expect(projectsFromJson(''), isEmpty);
      expect(projectsFromJson('{bad json'), isEmpty);
      expect(projectsFromJson('{}'), isEmpty);
      final mixed = jsonEncode(<dynamic>[
        _sample().toJson(),
        <String, dynamic>{'id': 'bad'},
        _sample(id: 'proj_2', name: 'بيت', type: 'house').toJson(),
      ]);
      final list = projectsFromJson(mixed);
      expect(list.length, 2);
      expect(list.map((p) => p.id), containsAll(<String>['proj_1', 'proj_2']));
    });

    test('projectsToJson يرمّز القائمة كاملة', () {
      final raw = projectsToJson(<SavedProject>[_sample(), _sample(id: 'p2')]);
      final decoded = jsonDecode(raw) as List;
      expect(decoded.length, 2);
    });

    test('الاسم المشتق فيه النوع والغرف والتاريخ', () {
      final name =
          defaultProjectName('villa', 5, DateTime(2026, 11, 30));
      expect(name.contains('فيلا'), true);
      expect(name.contains('5'), true);
      expect(name.contains('30/11/2026'), true);
    });
  });

  group('AppState: حفظ وفتح وحذف المشاريع', () {
    test('حفظ مشروع جديد ثم إعادة حفظه يحدّث التاريخ بدل التكرار',
        () async {
      final state = await _freshState();
      state.setProject('apartment', 3, 1);
      final first = state.saveProject(name: 'شقتي');
      expect(state.savedProjects.length, 1);
      expect(first.name, 'شقتي');
      expect(state.activeProjectId, first.id);
      expect(state.activeProject?.name, 'شقتي');

      // الحفظ العادي بيحدّث المشروع النشط نفسه (مش بينشئ نسخة).
      final second = state.saveProject(name: 'شقتي الجديدة');
      expect(state.savedProjects.length, 1);
      expect(second.id, first.id);
      expect(second.name, 'شقتي الجديدة');
      expect(state.activeProject?.name, 'شقتي الجديدة');
    });

    test('مفيش دمج صامت: الحفظ بمواصفات مش بتاعة النشط بيعمل مشروع جديد',
        () async {
      final state = await _freshState();
      state.setProject('apartment', 3, 1);
      final apt = state.saveProject(name: 'شقة المعادي');
      state.setProject('house', 4, 2);
      final house = state.saveProject(name: 'بيت الشيخ زايد');
      // رجعنا لمواصفات الشقة الأولى من غير ما نفتحها: الحفظ بيعمل
      // مشروع تالت — الشقة الأولى ما بتتلمسش.
      state.setProject('apartment', 3, 1);
      final third = state.saveProject(name: 'شقة تانية');
      expect(state.savedProjects.length, 3);
      expect(third.id, isNot(apt.id));
      expect(third.id, isNot(house.id));
      expect(state.savedProjects.firstWhere((p) => p.id == apt.id).name,
          'شقة المعادي');
      expect(state.savedProjects.firstWhere((p) => p.id == house.id).name,
          'بيت الشيخ زايد');
    });

    test('حفظ كنسخة جديدة بيعمل معرّف جديد بنفس المواصفات', () async {
      final state = await _freshState();
      state.setProject('apartment', 3, 1);
      final first = state.saveProject(name: 'شقة أولى');
      final second = state.saveProject(name: 'شقة تانية', asNew: true);
      expect(state.savedProjects.length, 2);
      expect(second.id, isNot(first.id));
      expect(second.name, 'شقة تانية');
      expect(state.activeProjectId, second.id);
      // بعد كده الحفظ العادي بيحدّث النسخة الجديدة (النشطة) بس.
      final third = state.saveProject(name: 'شقة تانية معدلة');
      expect(third.id, second.id);
      expect(state.savedProjects.length, 2);
      expect(state.savedProjects.firstWhere((p) => p.id == first.id).name,
          'شقة أولى');
    });

    test('فتح مشروع معيّن وحفظه يحدّثه هو مش التاني اللي بنفس المواصفات',
        () async {
      final state = await _freshState();
      state.setProject('apartment', 3, 1);
      final a = state.saveProject(name: 'شقة أ');
      final b = state.saveProject(name: 'شقة ب', asNew: true);
      expect(state.activeProjectId, b.id);
      expect(state.openProject(a.id), true);
      final again = state.saveProject(name: 'شقة أ معدلة');
      expect(again.id, a.id);
      expect(state.savedProjects.length, 2);
      expect(state.savedProjects.firstWhere((p) => p.id == b.id).name,
          'شقة ب');
    });

    test('حفظين ورا بعض في نفس اللحظة بياخدوا معرّفات مختلفة', () async {
      // المعرّف كان بالميلي ثانية، فحفظين في نفس اللحظة كانوا
      // بيتلخبطوا على نفس المشروع.
      final state = await _freshState();
      state.setProject('apartment', 3, 1);
      final a = state.saveProject(name: 'أ');
      final b = state.saveProject(name: 'ب', asNew: true);
      final c = state.saveProject(name: 'ج', asNew: true);
      expect(<String>{a.id, b.id, c.id}.length, 3);
      expect(state.savedProjects.length, 3);
    });

    test('حفظ مشروع باسم فارغ يستخدم الاسم المشتق', () async {
      final state = await _freshState();
      state.setProject('shop', 1, 1);
      final saved = state.saveProject(name: '   ');
      expect(saved.name.contains('محل'), true);
    });

    test('فتح مشروع يحمّل نوعه وغرفه وأدواره', () async {
      final state = await _freshState();
      state.setProject('apartment', 3, 1);
      final apt = state.saveProject(name: 'شقة');
      state.setProject('house', 4, 2);
      state.saveProject(name: 'بيت');
      expect(state.savedProjects.length, 2);

      expect(state.openProject(apt.id), true);
      expect(state.projectType, 'apartment');
      expect(state.rooms, 3);
      expect(state.floors, 1);
      expect(state.activeProjectId, apt.id);
      expect(state.openProject('غير موجود'), false);
    });

    test('حذف مشروع غير موجود يرجع false، وحذف النشط يفك التنشيط',
        () async {
      final state = await _freshState();
      state.setProject('apartment', 3, 1);
      final apt = state.saveProject(name: 'شقة');
      state.setProject('house', 4, 2);
      final house = state.saveProject(name: 'بيت');

      expect(state.deleteProject('غير موجود'), false);
      expect(state.deleteProject(house.id), true);
      expect(state.savedProjects.length, 1);
      // النشط كان البيت — حُذف فاتفك التنشيط.
      expect(state.projectType, '');
      expect(state.activeProjectId, isNull);

      expect(state.openProject(apt.id), true);
      expect(state.deleteProject(apt.id), true);
      expect(state.savedProjects, isEmpty);
      expect(state.projectType, '');
    });
  });

  group('AppState: اختيار التأريض', () {
    test('الافتراضي بتوصيل أرضي، والتغيير يثبت', () async {
      final state = await _freshState();
      expect(state.withEarthing, true);
      state.setWithEarthing(false);
      expect(state.withEarthing, false);
      state.setWithEarthing(true);
      expect(state.withEarthing, true);
    });

    test('التحميل يقرأ اختيار التأريض والمشاريع من التخزين', () async {
      final projects = <SavedProject>[_sample()];
      final state = await _freshState(<String, Object>{
        'savedProjects': projectsToJson(projects),
        'activeProjectId': 'proj_1',
        'withEarthing': false,
      });
      expect(state.withEarthing, false);
      expect(state.savedProjects.length, 1);
      expect(state.activeProjectId, 'proj_1');
      expect(state.activeProject?.name, 'شقة المعادي');
    });

    test('معرّف نشط لمشروع غير موجود يُفك عند التحميل', () async {
      final state = await _freshState(<String, Object>{
        'savedProjects': projectsToJson(<SavedProject>[_sample()]),
        'activeProjectId': 'proj_غائب',
      });
      expect(state.activeProjectId, isNull);
      expect(state.activeProject, isNull);
    });

    test('مشاريع تالفة في التخزين لا توقّع التحميل', () async {
      final state = await _freshState(<String, Object>{
        'savedProjects': '{bad json',
      });
      expect(state.savedProjects, isEmpty);
    });
  });
}
