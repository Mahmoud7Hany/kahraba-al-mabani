// fix_143_18_test.dart — اختبارات جولة الإصلاحات 1.4.3+18:
// 1) زرار «إنشاء الخطة» (وباقي أزرار صفحة الشغلانات): نصوصها
//    العربية ملفوفة بـ IgnorePointer (عطل hit-test محرك الويب)،
//    والمنطق زي ما هو (اسم فاضي → رسالة، اسم → إنشاء الشغلانة).
// 2) تسميات أسلاك علبة التوصيل: شارة غامقة خلف النص بتباين
//    واضح على الوجه الكريمي في الوضعين الفاتح والغامق.
// 3) تسمية «قاطع تفاضلي RCD»: كاملة من غير قصّ في الوضعين.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/app/theme.dart';
import 'package:kahraba_al_mabani/features/jobs/jobs_page.dart';
import 'package:kahraba_al_mabani/features/models/models_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _freshState() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final state = AppState();
  await state.load();
  return state;
}

Future<void> _setSurface(
  WidgetTester tester, {
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpJobsPage(WidgetTester tester, AppState state) async {
  await _setSurface(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(dark: false),
      home: ListenableBuilder(
        listenable: state,
        builder: (context, _) => JobsPage(state: state),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openForm(WidgetTester tester) async {
  await tester.tap(find.text('بدء شغل جديد'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('تأسيس شقة'));
  await tester.pumpAndSettle();
  expect(find.text('بيانات الشغلانة'), findsOneWidget);
}

Future<void> _pumpCard(
  WidgetTester tester,
  Model3D model, {
  double width = 390,
  bool dark = false,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(dark: dark),
      home: Scaffold(
        body: SingleChildScrollView(child: ModelCard(model: model)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// أقرب جدّ للنص لازم يكون IgnorePointer (اللفّة نفسها).
/// find.ancestor بـ findsOneWidget مينفعش: فيه IgnorePointer
/// تانيين أعلى في الشجرة (من الـ Scrollable ومن الـ route).
void _expectDirectIgnorePointerParent(
  WidgetTester tester,
  Finder text,
) {
  var directParentIsIgnorePointer = false;
  tester.element(text).visitAncestorElements((element) {
    directParentIsIgnorePointer = element.widget is IgnorePointer;
    return false; // أول جدّ بس (الأقرب).
  });
  expect(directParentIsIgnorePointer, isTrue);
}

/// نسبة التباين WCAG بين لونين (تقريب يتجاهل الألفا؛ الشارة
/// معتمة عملياً فالتقريب كافٍ هنا).
double _contrast(Color a, Color b) {
  final lighter = math.max(a.computeLuminance(), b.computeLuminance());
  final darker = math.min(a.computeLuminance(), b.computeLuminance());
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('العيب 1 — أزرار الشغلانات (IgnorePointer)', () {
    testWidgets('نص «إنشاء الخطة» ملفوف بـ IgnorePointer',
        (tester) async {
      final state = await _freshState();
      await _pumpJobsPage(tester, state);
      await _openForm(tester);
      _expectDirectIgnorePointerParent(tester, find.text('إنشاء الخطة'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('نص «بدء شغل جديد» ملفوف بـ IgnorePointer',
        (tester) async {
      final state = await _freshState();
      await _pumpJobsPage(tester, state);
      _expectDirectIgnorePointerParent(
          tester, find.text('بدء شغل جديد'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('النقر على نص «إنشاء الخطة» بيشغّل المنطق: اسم فاضي → رسالة',
        (tester) async {
      final state = await _freshState();
      await _pumpJobsPage(tester, state);
      await _openForm(tester);
      // النقر على النص نفسه (مش على حافة الزرار): مع اللفّة
      // الضغطة توصل للزرار مش للفقرة.
      await tester.tap(find.text('إنشاء الخطة'));
      await tester.pump();
      expect(find.text('اكتب اسم الزبون الأول'), findsOneWidget);
      expect(find.text('بيانات الشغلانة'), findsOneWidget);
      expect(state.jobs, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('النقر على نص «إنشاء الخطة» بيشغّل المنطق: اسم → إنشاء',
        (tester) async {
      final state = await _freshState();
      await _pumpJobsPage(tester, state);
      await _openForm(tester);
      await tester.enterText(find.byType(TextField).at(0), 'أحمد');
      await tester.tap(find.text('إنشاء الخطة'));
      await tester.pumpAndSettle();
      expect(state.jobs, hasLength(1));
      expect(find.text('السعر المتفق عليه: غير محدد'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('زرارا حوار الحذف ملفوفان بـ IgnorePointer + سلوكهما سليم',
        (tester) async {
      final state = await _freshState();
      await _pumpJobsPage(tester, state);
      await _openForm(tester);
      await tester.enterText(find.byType(TextField).at(0), 'أحمد');
      await tester.tap(find.text('إنشاء الخطة'));
      await tester.pumpAndSettle();
      expect(state.jobs, hasLength(1));

      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();
      expect(find.text('حذف الشغلانة؟'), findsOneWidget);
      _expectDirectIgnorePointerParent(tester, find.text('إلغاء'));
      _expectDirectIgnorePointerParent(tester, find.text('حذف'));
      // إلغاء: الحوار يتقفل والشغلانة تفضل.
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(find.text('حذف الشغلانة؟'), findsNothing);
      expect(state.jobs, hasLength(1));
      // حذف: الشغلانة تتمسح ونرجع لصفحة اختيار النوع
      // (الإنشاء كان pushReplacement للنموذج مش للقائمة).
      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حذف'));
      await tester.pumpAndSettle();
      expect(state.jobs, isEmpty);
      expect(find.text('هتعمل إيه؟'), findsOneWidget);
      // رجوع للقائمة: تظهر رسالة «لا توجد شغلانات».
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('لا توجد شغلانات محفوظة بعد'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('العيب 2 — شارات تسميات أسلاك علبة التوصيل', () {
    testWidgets('3 شارات غامقة مرسومة خلف تسميات الأسلاك (فاتح)',
        (tester) async {
      await _pumpCard(
        tester,
        allModels.firstWhere((m) => m.id == 'junction-box'),
      );
      expect(
        find.byKey(const ValueKey<String>('junction-box-paint')),
        paints
          ..rrect(color: Colors.black87)
          ..rrect(color: Colors.black87)
          ..rrect(color: Colors.black87),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('3 شارات غامقة مرسومة خلف تسميات الأسلاك (غامق)',
        (tester) async {
      await _pumpCard(
        tester,
        allModels.firstWhere((m) => m.id == 'junction-box'),
        dark: true,
      );
      expect(
        find.byKey(const ValueKey<String>('junction-box-paint')),
        paints
          ..rrect(color: Colors.black87)
          ..rrect(color: Colors.black87)
          ..rrect(color: Colors.black87),
      );
      expect(tester.takeException(), isNull);
    });

    test('تباين الشارة: نص أبيض على غامق ≥ 4.5، والقديم الأبيض على الكريمي فاشل',
        () {
      const cream = Color(0xFFFFF3E0);
      // نص الشارة الأبيض على خلفيتها الغامقة المعتمة: مقروء
      // في الوضعين لأن الشارة نفسها هي سطح النص.
      expect(_contrast(Colors.white, Colors.black87),
          greaterThanOrEqualTo(4.5));
      // الشارة الغامقة واضحة على الوجه الكريمي.
      expect(_contrast(Colors.black87, cream), greaterThanOrEqualTo(4.5));
      // وهذا توثيق سبب العيب: النص الأبيض القديم مباشرةً
      // على الوجه الكريمي تباينه ~1.1 فكان شبه مخفي.
      expect(_contrast(Colors.white, cream), lessThan(4.5));
    });
  });

  group('العيب 3 — تسمية «قاطع تفاضلي RCD» كاملة', () {
    Finder stackLabel(WidgetTester tester) => find.descendant(
          of: find.byKey(const ValueKey<String>('model-stack')),
          matching: find.text('قاطع تفاضلي RCD'),
        );

    // ملاحظة: didExceedMaxLines متعمّد عدم التحقق منه —
    // خط اختبار Flutter بيقدّم الحروف العربية أعرض من الخط
    // الحقيقي فالتسمية بتتلف 3 سطور منطقياً (didExceed=true
    // حتى بعد الإصلاح)، بينما العرض الحقيقي سطران
    // (لقطة crop-board-model.png: «قاطع تفاضلي» سطر + «RCD»
    // سطر). الإثبات هنا هندسي: ارتفاع النص غير مضغوط
    // (سطران كاملان ~30px) والنص جوّه حدود الصندوق.

    test('بيانات اللوحة: صندوق RCD يسع سطرين مع الـ padding', () {
      final board = allModels.firstWhere((m) => m.id == 'board');
      final rcd = board.parts.firstWhere((p) => p.id == 'rcd');
      // 0.18 × 240 − 8 (padding) = 35.2 ≥ سطران 11px × 1.4.
      expect(rcd.h * 240 - 8, greaterThanOrEqualTo(2 * 11 * 1.4));
      // لسه فوق صف القواطع (y ‏0.48) فلا تداخل.
      expect(rcd.y + rcd.h, lessThanOrEqualTo(0.48));
    });

    testWidgets('فاتح: سطران كاملان من غير قصّ ولا تجاوز لحدود الصندوق',
        (tester) async {
      await _pumpCard(
        tester,
        allModels.firstWhere((m) => m.id == 'board'),
      );
      final label = stackLabel(tester);
      expect(label, findsOneWidget);
      // الصندوق اتكبّر: 0.18 × 240 = 43.2px (كان 33.6px).
      final box = find.ancestor(
        of: label,
        matching: find.byType(AnimatedContainer),
      );
      expect(box, findsOneWidget);
      expect(tester.getSize(box).height, moreOrLessEquals(43.2));
      // النص سطران كاملان (~30px) مش مضغوطاً لارتفاع
      // المحتوى القديم (25.6px) — الضغط ده كان بيقصّ «RCD».
      expect(tester.getSize(label).height, greaterThanOrEqualTo(28.0));
      // النص جوّه حدود الصندوق (مش متقصّع بحافته).
      final boxRect = tester.getRect(box);
      final textRect = tester.getRect(label);
      expect(boxRect.deflate(0.5).contains(textRect.topLeft), isTrue);
      expect(boxRect.deflate(0.5).contains(textRect.bottomRight), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('غامق: سطران كاملان من غير قصّ ولا تجاوز لحدود الصندوق',
        (tester) async {
      await _pumpCard(
        tester,
        allModels.firstWhere((m) => m.id == 'board'),
        dark: true,
      );
      final label = stackLabel(tester);
      expect(label, findsOneWidget);
      final box = find.ancestor(
        of: label,
        matching: find.byType(AnimatedContainer),
      );
      expect(box, findsOneWidget);
      expect(tester.getSize(box).height, moreOrLessEquals(43.2));
      expect(tester.getSize(label).height, greaterThanOrEqualTo(28.0));
      final boxRect = tester.getRect(box);
      final textRect = tester.getRect(label);
      expect(boxRect.deflate(0.5).contains(textRect.topLeft), isTrue);
      expect(boxRect.deflate(0.5).contains(textRect.bottomRight), isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}
