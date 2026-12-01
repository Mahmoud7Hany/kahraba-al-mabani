// review_143_test.dart — اختبارات دفعة مراجعة المستخدم الأول (1.4.3):
// 1) معادلات أوم والقاطع (وباقي الأوصاف اللاتينية) معزولة ثنائي الاتجاه
//    وتظهر بالترتيب الصحيح حرفياً.
// 2) عنوان كارت «عدة وسلامة وأعطال» سطرين بلا قصّ ولا overflow.
// 3) دروبداون «فلتر بالمجلد» موسّع بلا فيض.
// 4) كارت المشروع: بلا مشروع → معالج التأسيس، ومع مشروع → «مشاريعي».
// 5) اسم الزبون مطلوب + السعر الفاضي «غير محدد» (جديد وقديم بسعر 0).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/app/theme.dart';
import 'package:kahraba_al_mabani/core/calculators.dart';
import 'package:kahraba_al_mabani/core/jobs.dart';
import 'package:kahraba_al_mabani/features/calculators/calculators_page.dart';
import 'package:kahraba_al_mabani/features/founding/founding_page.dart';
import 'package:kahraba_al_mabani/features/home/home_page.dart';
import 'package:kahraba_al_mabani/features/jobs/jobs_page.dart';
import 'package:kahraba_al_mabani/features/projects/projects_page.dart';
import 'package:kahraba_al_mabani/features/search/search_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// بداية/نهاية عزل ثنائي الاتجاه (LRI ‏U+2066 / PDI ‏U+2069).
const String _lri = '\u2066';
const String _pdi = '\u2069';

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

Future<void> _pumpHome(
  WidgetTester tester,
  AppState state, {
  double width = 390,
}) async {
  await _setSurface(tester, width: width);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(dark: false),
      home: Scaffold(
        body: HomePage(
          state: state,
          onOpenChapter: (_, __) {},
          onTab: (_) {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('البند 1 و2 — المعادلات المعزولة', () {
    test('وصف أوم: صيغة القوانين نفسها، معزولة LTR بالكامل', () {
      final ohm =
          allCalculators.firstWhere((c) => c.id == 'ohm');
      expect(
        ohm.desc,
        '${_lri}V = I × R  •  P = V × I  •  P = I² × R$_pdi',
      );
      // بلا «و» عربية بين المعادلات (هي اللي كانت بتبان «g»).
      expect(ohm.desc.contains(' ، و '), false);
    });

    test('وصف القاطع: المعادلة معزولة وتُقرأ «Ib ≤ In ≤ Iz» حرفياً', () {
      final breaker =
          allCalculators.firstWhere((c) => c.id == 'breaker');
      expect(breaker.desc.contains('${_lri}Ib ≤ In ≤ Iz$_pdi'), true);
      expect(breaker.desc.contains('Ib ≤ In ≤ Iz'), true);
    });

    test('باقي الأوصاف اللاتينية معزولة بنفس النمط', () {
      final byId = <String, CalculatorDef>{
        for (final c in allCalculators) c.id: c,
      };
      expect(
        byId['vdrop']!.desc,
        '${_lri}VD = (2 × L × I × ρ) / A$_pdi '
        'لفاز واحد و $_lri(√3 × L × I × ρ) / A$_pdi لثلاثة فاز',
      );
      expect(byId['generator']!.desc.startsWith('${_lri}kVA$_pdi '), true);
      expect(byId['pf']!.desc,
          '${_lri}kVAr = P × (tan φ1 − tan φ2)$_pdi');
      expect(byId['units']!.desc.contains('${_lri}AWG$_pdi'), true);
    });

    testWidgets('شاشة أوم تعرض الوصف بالترتيب الصحيح حرفياً',
        (tester) async {
      final ohm = allCalculators.firstWhere((c) => c.id == 'ohm');
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(dark: false),
          home: CalculatorScreen(def: ohm),
        ),
      );
      await tester.pumpAndSettle();
      final text = tester.widget<Text>(find.text(ohm.desc));
      expect(
        text.data,
        contains('V = I × R  •  P = V × I  •  P = I² × R'),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('شاشة القاطع تعرض «Ib ≤ In ≤ Iz» بالترتيب الصحيح',
        (tester) async {
      final breaker =
          allCalculators.firstWhere((c) => c.id == 'breaker');
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(dark: false),
          home: CalculatorScreen(def: breaker),
        ),
      );
      await tester.pumpAndSettle();
      final text = tester.widget<Text>(find.text(breaker.desc));
      expect(text.data, contains('Ib ≤ In ≤ Iz'));
      expect(tester.takeException(), isNull);
    });
  });

  group('البند 3 — عنوان كارت «عدة وسلامة وأعطال»', () {
    for (final width in <double>[360, 390, 412]) {
      testWidgets('عرض $width — سطرين بلا قصّ ولا overflow',
          (tester) async {
        final state = await _freshState();
        await _pumpHome(tester, state, width: width);
        final titleFinder = find.text('عدة وسلامة وأعطال');
        expect(titleFinder, findsOneWidget);
        // سطران فعلاً (مش سطر واحد مقصوص بـ ellipsis).
        final title = tester.widget<Text>(titleFinder);
        expect(title.maxLines, 2);
        expect(tester.getSize(titleFinder).height, greaterThan(21));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('البند 4 — دروبداون «فلتر بالمجلد»', () {
    for (final width in <double>[360, 390, 412]) {
      testWidgets('عرض $width — موسّع بلا فيض', (tester) async {
        final state = await _freshState();
        await _setSurface(tester, width: width);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(dark: false),
            home: Scaffold(
              body: SearchPage(state: state, onOpenChapter: (_, __) {}),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('فلتر بالمجلد'), findsOneWidget);
        final dropdown = tester.widget<DropdownButton<String>>(
          find.descendant(
            of: find.byType(DropdownButtonFormField<String>),
            matching: find.byType(DropdownButton<String>),
          ),
        );
        expect(dropdown.isExpanded, true);
        // فتح القائمة نفسها بلا فيض.
        await tester.tap(find.text('كل المجلدات'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('البند 5 — كارت «مشروعك»', () {
    testWidgets('بلا مشروع → معالج التأسيس مباشرة', (tester) async {
      final state = await _freshState();
      await _pumpHome(tester, state);
      expect(find.text('مشروعك: لم تختر بعد'), findsOneWidget);
      await tester.tap(find.text('مشروعك: لم تختر بعد'));
      await tester.pumpAndSettle();
      expect(find.byType(FoundingPage), findsOneWidget);
      expect(find.byType(ProjectsPage), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('مع مشروع → «مشاريعي» زي ما كان', (tester) async {
      final state = await _freshState();
      state.setProject('apartment', 3, 1);
      await _pumpHome(tester, state);
      expect(find.text('مشروعك: شقة — 3 غرف'), findsOneWidget);
      await tester.tap(find.text('مشروعك: شقة — 3 غرف'));
      await tester.pumpAndSettle();
      expect(find.byType(ProjectsPage), findsOneWidget);
      expect(find.byType(FoundingPage), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('البند 6 — السعر «غير محدد» (نموذج)', () {
    test('إنشاء بلا سعر → totalPrice null والمتبقي null', () {
      final job = newJobPlan(type: 'found-apt', customerName: 'أحمد');
      expect(job.totalPrice, isNull);
      expect(job.remaining, isNull);
      expect(job.totalPriceText, 'غير محدد');
      expect(job.remainingText, 'غير محدد');
    });

    test('سعر 0 صريح → «غير محدد» (مش صفر)', () {
      final job =
          newJobPlan(type: 'maint', customerName: 'أحمد', totalPrice: 0);
      expect(job.totalPrice, isNull);
      expect(job.remaining, isNull);
    });

    test('شغلانة قديمة بسعر 0 في JSON → «غير محدد» بعد الاسترجاع', () {
      final old = JobPlan(
        id: 'old-1',
        type: 'panel',
        customerName: 'أحمد',
        phone: '',
        address: '',
        scope: '',
        totalPrice: 0,
        downPayment: 500,
        startDate: '',
        durationDays: 2,
        stageDone: <bool>[false],
        handoverDone: <bool>[false],
        notes: '',
        createdAt: '',
      );
      // حتى مع دفعة مقدمة، المتبقي غير محدد (مش 0 ولا سالب).
      expect(old.totalPrice, isNull);
      expect(old.remaining, isNull);
      expect(old.remainingText, 'غير محدد');
      final restored = jobsFromJson(jobsToJson(<JobPlan>[old]));
      expect(restored.first.totalPrice, isNull);
      expect(restored.first.totalPriceText, 'غير محدد');
    });

    test('سعر حقيقي يتحفظ ويرجع كما هو (انحدار)', () {
      final job = newJobPlan(
        type: 'panel',
        customerName: 'أحمد',
        totalPrice: 3000,
        downPayment: 1000,
      );
      expect(job.remaining, 2000);
      expect(job.totalPriceText, '3000 جنيه');
      expect(job.remainingText, '2000 جنيه');
      final restored = jobsFromJson(jobsToJson(<JobPlan>[job]));
      expect(restored.first.totalPrice, 3000);
      expect(restored.first.remaining, 2000);
    });
  });

  group('البند 6 — نموذج «إنشاء الخطة» (ويدجت)', () {
    Future<void> pumpJobsPage(WidgetTester tester, AppState state) async {
      await _setSurface(tester);
      // مثل التطبيق الحقيقي: إعادة بناء الصفحة عند تغيّر الحالة
      // (وإلا تفضل قائمة الشغلانات على بنائها القديم بعد الإضافة).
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

    Future<void> openForm(WidgetTester tester) async {
      await tester.tap(find.text('بدء شغل جديد'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تأسيس شقة'));
      await tester.pumpAndSettle();
      expect(find.text('بيانات الشغلانة'), findsOneWidget);
    }

    testWidgets('اسم فاضي → منع + رسالة «اكتب اسم الزبون الأول»',
        (tester) async {
      final state = await _freshState();
      await pumpJobsPage(tester, state);
      await openForm(tester);
      await tester.tap(find.text('إنشاء الخطة'));
      await tester.pump();
      expect(find.text('اكتب اسم الزبون الأول'), findsOneWidget);
      // لسه في النموذج — مفيش خطة اتعملت.
      expect(find.text('بيانات الشغلانة'), findsOneWidget);
      expect(state.jobs, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('اسم بس من غير سعر → «غير محدد» في التفاصيل والقائمة',
        (tester) async {
      final state = await _freshState();
      await pumpJobsPage(tester, state);
      await openForm(tester);
      await tester.enterText(find.byType(TextField).at(0), 'أحمد');
      await tester.tap(find.text('إنشاء الخطة'));
      await tester.pumpAndSettle();
      expect(find.text('السعر المتفق عليه: غير محدد'), findsOneWidget);
      expect(find.text('المتبقي عند التسليم: غير محدد'), findsOneWidget);
      expect(find.text('إجمالي 0 جنيه'), findsNothing);
      // رجوع للقائمة: السطر يعرض «غير محدد» مش «0 جنيه».
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.text('إجمالي غير محدد • متبقي غير محدد'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('دفعة مقدمة من غير سعر → المتبقي «غير محدد» مش 0',
        (tester) async {
      final state = await _freshState();
      await pumpJobsPage(tester, state);
      await openForm(tester);
      await tester.enterText(find.byType(TextField).at(0), 'أحمد');
      // حقل الدفعة المقدمة (السادس) = 500، وحقل السعر يتساب فاضي.
      await tester.enterText(find.byType(TextField).at(5), '500');
      await tester.tap(find.text('إنشاء الخطة'));
      await tester.pumpAndSettle();
      expect(find.text('الدفعة المقدمة: 500 جنيه'), findsOneWidget);
      expect(find.text('المتبقي عند التسليم: غير محدد'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
