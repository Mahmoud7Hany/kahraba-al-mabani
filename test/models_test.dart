// models_test.dart — اختبارات ويدجت لشاشة «نماذج 3D» (إصلاح 1.4.2):
// لا قصّ في الـ Chips والأزرار عند تكبير النص، سلايدر الزاوية
// والسحب يدوّران فعلاً والتصفير يرجّع 0، نموذج غير صالح يعرض
// رسالة ودية، والضغط على جزء (رسماً أو chip) يختاره.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/theme.dart';
import 'package:kahraba_al_mabani/core/model3d_engine.dart';
import 'package:kahraba_al_mabani/features/models/models_page.dart';

Future<void> _pumpPage(
  WidgetTester tester, {
  double width = 390,
  double textScale = 1.0,
  bool dark = false,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(dark: dark),
      home: Builder(
        builder: (context) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: const ModelsPage(),
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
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

Finder _modelPaint(WidgetTester tester) =>
    find.byKey(const ValueKey<String>('junction-box-canvas'));

void main() {
  group('isValidModel3D', () {
    test('كل النماذج الأربعة صالحة', () {
      for (final model in allModels) {
        expect(isValidModel3D(model), isTrue, reason: model.id);
      }
    });

    test('أجزاء فاضية → غير صالح', () {
      const bad = Model3D(
        id: 'bad',
        title: 'تالف',
        desc: 'x',
        parts: <ModelPart>[],
      );
      expect(isValidModel3D(bad), isFalse);
    });

    test('x+w أكبر من 1 → غير صالح', () {
      const bad = Model3D(
        id: 'bad',
        title: 'تالف',
        desc: 'x',
        parts: <ModelPart>[
          ModelPart(
            id: 'a',
            label: 'جزء',
            desc: 'x',
            x: 0.8,
            y: 0.1,
            w: 0.5,
            h: 0.1,
            color: Color(0xFFB71C1C),
          ),
        ],
      );
      expect(isValidModel3D(bad), isFalse);
    });

    test('إحداثي غير finite أو تسمية فاضية → غير صالح', () {
      const nanPart = Model3D(
        id: 'bad',
        title: 'تالف',
        desc: 'x',
        parts: <ModelPart>[
          ModelPart(
            id: 'a',
            label: 'جزء',
            desc: 'x',
            x: double.nan,
            y: 0.1,
            w: 0.5,
            h: 0.1,
            color: Color(0xFFB71C1C),
          ),
        ],
      );
      expect(isValidModel3D(nanPart), isFalse);
      const emptyLabel = Model3D(
        id: 'bad',
        title: 'تالف',
        desc: 'x',
        parts: <ModelPart>[
          ModelPart(
            id: 'a',
            label: '',
            desc: 'x',
            x: 0.1,
            y: 0.1,
            w: 0.5,
            h: 0.1,
            color: Color(0xFFB71C1C),
          ),
        ],
      );
      expect(isValidModel3D(emptyLabel), isFalse);
    });
  });

  group('لا قصّ عند تكبير النص', () {
    testWidgets('عرض 360 + textScaler ‏1.5 فاتح — بلا overflow',
        (tester) async {
      await _pumpPage(tester, width: 360, textScale: 1.5);
      // مرّر على كل الكروت الأربعة فتُبنى كلها.
      for (var i = 0; i < 4; i++) {
        await tester.fling(find.byType(ListView), const Offset(0, -900), 1000);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      expect(find.text('نماذج 3D'), findsOneWidget);
    });

    testWidgets('عرض 412 + textScaler ‏1.5 ليلي — بلا overflow',
        (tester) async {
      await _pumpPage(tester, width: 412, textScale: 1.5, dark: true);
      for (var i = 0; i < 4; i++) {
        await tester.fling(find.byType(ListView), const Offset(0, -900), 1000);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('كل الـ ChoiceChips بارتفاع 48 على الأقل',
        (tester) async {
      await _pumpPage(tester);
      final chips = find.byType(ChoiceChip);
      expect(chips, findsWidgets);
      for (var i = 0; i < tester.widgetList(chips).length; i++) {
        final size = tester.getSize(chips.at(i));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      expect(tester.takeException(), isNull);
    });

    // تحقق 1.4.3 (البند 7): شرائح أجزاء النماذج في الغامق
    // + textScaler ‏1.0 عند 360/390/412 — بلا قصّ. (كود النماذج
    // متلمسش؛ الاختبار ده إثبات بس، ولو فشل يبقى فيه قصّ باقٍ.)
    testWidgets(
        'غامق + textScaler ‏1.0 عند 360/390/412 — شرائح الأجزاء بلا قصّ',
        (tester) async {
      for (final width in <double>[360, 390, 412]) {
        for (final model in allModels) {
          await _pumpCard(tester, model, width: width, dark: true);
          final chips = find.byType(ChoiceChip);
          expect(chips, findsWidgets, reason: '${model.id} @$width');
          for (var i = 0; i < tester.widgetList(chips).length; i++) {
            final size = tester.getSize(chips.at(i));
            expect(size.height, greaterThanOrEqualTo(48),
                reason: '${model.id} @$width');
          }
          // كل تسمية جزء ظاهرة (مش متقصّعة من الشريحة).
          for (final part in model.parts) {
            expect(find.text(part.label), findsWidgets,
                reason: '${model.id} / ${part.label} @$width');
          }
          expect(tester.takeException(), isNull);
        }
      }
    });
  });

  group('زاوية الدوران والسلايدر', () {
    testWidgets('السلايدر يغيّر الدوران و«إعادة التدوير» تصفّره',
        (tester) async {
      await _pumpCard(tester, allModels[1]);
      expect(find.text('زاوية: 0°'), findsOneWidget);
      await tester.drag(find.byType(Slider), const Offset(40, 0));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('زاوية: 0°'), findsNothing);
      await tester.tap(find.text('إعادة التدوير'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('زاوية: 0°'), findsOneWidget);
    });

    testWidgets('السحب على النموذج يغيّر الدوران', (tester) async {
      await _pumpCard(tester, allModels[1]);
      expect(find.text('زاوية: 0°'), findsOneWidget);
      await tester.drag(_modelPaint(tester), const Offset(60, 0));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('زاوية: 0°'), findsNothing);
    });

    testWidgets('السلايدر لا يتجاوز ±51° (مدى _rotY)', (tester) async {
      await _pumpCard(tester, allModels[1]);
      // سحب طويل لليمين ثم لليسار — الزاوية تقف عند الحد.
      await tester.drag(find.byType(Slider), const Offset(500, 0));
      await tester.pumpAndSettle();
      expect(find.text('زاوية: 52°'), findsOneWidget);
      await tester.drag(find.byType(Slider), const Offset(-1000, 0));
      await tester.pumpAndSettle();
      expect(find.text('زاوية: -52°'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('نموذج غير صالح', () {
    testWidgets('أجزاء فاضية → رسالة «تعذّر تحميل النموذج» + إعادة محاولة',
        (tester) async {
      const bad = Model3D(
        id: 'bad',
        title: 'نموذج تالف',
        desc: 'x',
        parts: <ModelPart>[],
      );
      await _pumpCard(tester, bad);
      expect(find.text('تعذّر تحميل النموذج'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('تعذّر تحميل النموذج'), findsOneWidget);
    });

    testWidgets('إحداثيات خارج [0,1] → نفس الرسالة', (tester) async {
      const bad = Model3D(
        id: 'bad',
        title: 'نموذج تالف',
        desc: 'x',
        parts: <ModelPart>[
          ModelPart(
            id: 'a',
            label: 'جزء',
            desc: 'x',
            x: 0.8,
            y: 0.1,
            w: 0.5,
            h: 0.1,
            color: Color(0xFFB71C1C),
          ),
        ],
      );
      await _pumpCard(tester, bad);
      expect(find.text('تعذّر تحميل النموذج'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('الضغط يختار الجزء', () {
    testWidgets('الضغط على منتصف العلبة يختار جسم العلبة', (tester) async {
      await _pumpCard(tester, allModels[1]);
      await tester.tapAt(tester.getCenter(_modelPaint(tester)));
      // مهلة الدبل-تاب (الـ detector الخارجي فيه onDoubleTap)
      // قبل ما يتحسم الـ tap.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('علبة بلاستيك أو معدن تجمع الأسلاك وتحمي الوصلات.'),
        findsOneWidget,
      );
    });

    testWidgets('الضغط على الطرف البارز لسلك الفاز يختاره', (tester) async {
      await _pumpCard(tester, allModels[1]);
      final layout = layoutJunctionBox(
        size: const Size(240, 240),
        rotX: 0,
        rotY: 0,
        boxColor: const Color(0xFFFFF3E0),
        wirePhaseColor: const Color(0xFFB71C1C),
        wireNeutralColor: const Color(0xFF1565C0),
        wireEarthColor: const Color(0xFF7CB342),
      );
      final wire =
          layout.cylinders.firstWhere((c) => c.partId == 'wire-l');
      final point = Offset.lerp(wire.start, wire.end, 0.95)!;
      final origin = tester.getTopLeft(_modelPaint(tester));
      await tester.tapAt(origin + point);
      // مهلة الدبل-تاب قبل ما يتحسم الـ tap.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('الفاز (أحمر/بني) يدخل العلبة ويتوزع على الدوائر.'),
        findsOneWidget,
      );
    });

    testWidgets('الضغط على chip «سلك أرضي» يختاره', (tester) async {
      await _pumpCard(tester, allModels[1]);
      await tester.tap(find.text('سلك أرضي'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('الأرضي (أخضر/أصفر) يوصّل أجسام الأجهزة للبارة.'),
        findsOneWidget,
      );
    });

    testWidgets('الضغط على جزء في اللوحة (Stack) يختاره', (tester) async {
      await _pumpCard(tester, allModels[0]);
      // التسمية موجودة مرتين (داخل الـ Stack وفي الـ chip) —
      // نضغط الـ chip تحديداً.
      final chipLabel = find.descendant(
        of: find.byType(Wrap),
        matching: find.text('قاطع تفاضلي RCD'),
      );
      await tester.tap(chipLabel);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text(
          'يفصل عند تسرب تيار 30 مللي أمبير — حماية للأفراد، وليس بديلاً عن الأرضي.',
        ),
        findsOneWidget,
      );
    });
  });
}
