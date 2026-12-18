// navigation_theme_test.dart — اختبارات المرحلة 1 (v1.2.0)
// 1) الثيم فاتح/غامق مكتمل ومتباين في كل عنصر.
// 2) الشريط السفلي الجديد: 5 تبويبات (الرئيسية، الموسوعة، الشغل،
//    الحاسبات، المراجع) + الإعدادات بزر ترس — بلا تبويب إعدادات.
// ملاحظة: كل فحوصات التنقل في اختبار widget واحد، لأن تحميل الـ assets
// في بيئة FakeAsync لا يستقر عبر اختبارات widget متتالية في نفس الملف
// (قيد في flutter_test وليس في التطبيق — تحققنا منه بتشخيص منفصل).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/app/app_state.dart';
import 'package:kahraba_al_mabani/app/theme.dart';
import 'package:kahraba_al_mabani/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('الثيم فاتح/غامق', () {
    test('خلفيات وأسطح فاتحة في الفاتح وداكنة في الغامق', () {
      final light = buildTheme(dark: false);
      final dark = buildTheme(dark: true);
      expect(light.scaffoldBackgroundColor, const Color(0xFFF7F9FC));
      expect(dark.scaffoldBackgroundColor, const Color(0xFF121212));
      expect(light.cardTheme.color, Colors.white);
      expect(dark.cardTheme.color, const Color(0xFF161B22)); // نظام تصميم 18/12/2026
      expect(light.dialogTheme.backgroundColor, Colors.white);
      expect(dark.dialogTheme.backgroundColor, const Color(0xFF1E1E1E));
      expect(light.inputDecorationTheme.fillColor, Colors.white);
      expect(dark.inputDecorationTheme.fillColor, const Color(0xFF2A2A2A));
      expect(light.bottomNavigationBarTheme.selectedItemColor,
          AppColors.primary);
      expect(dark.bottomNavigationBarTheme.selectedItemColor,
          AppColors.amber);
      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
    });

    test('عناصر التحكم لها ثيم في الحالتين (مفتاح/اختيار/منزلق/أزرار)', () {
      final light = buildTheme(dark: false);
      final dark = buildTheme(dark: true);
      for (final theme in <ThemeData>[light, dark]) {
        expect(theme.switchTheme, isNotNull);
        expect(theme.checkboxTheme, isNotNull);
        expect(theme.radioTheme, isNotNull);
        expect(theme.sliderTheme, isNotNull);
        expect(theme.listTileTheme, isNotNull);
        expect(theme.elevatedButtonTheme, isNotNull);
        expect(theme.outlinedButtonTheme, isNotNull);
        expect(theme.textButtonTheme, isNotNull);
        expect(theme.segmentedButtonTheme, isNotNull);
        expect(theme.popupMenuTheme, isNotNull);
        expect(theme.bottomSheetTheme, isNotNull);
        expect(theme.snackBarTheme, isNotNull);
        expect(theme.chipTheme, isNotNull);
      }
      // نص الشريحة المختارة: أبيض على الأزرق في الفاتح،
      // وأسود على الكهرماني في الغامق.
      expect(light.chipTheme.secondaryLabelStyle?.color, Colors.white);
      expect(dark.chipTheme.secondaryLabelStyle?.color, Colors.black);
    });
  });

  group('الشريط السفلي الجديد', () {
    testWidgets('التنقل الكامل: 5 تبويبات + ترس إعدادات + تبديل الغامق',
        (tester) async {
      // نافذة اختبار طويلة حتى تُبنى كل عناصر القوائم الكسولة
      // (ListView لا يبني ما تحت الطية في نافذة 600px).
      tester.view.physicalSize = const Size(800, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final state = AppState();
      await state.load();
      // مثل التطبيق الحقيقي: إعادة بناء الشجرة عند تغيّر الحالة
      // (وإلا يظل SegmentedButton على اختياره القديم ويتجاهل الضغطة).
      await tester.pumpWidget(ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          theme: buildTheme(dark: false),
          darkTheme: buildTheme(dark: true),
          themeMode: state.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: Shell(state: state),
        ),
      ));
      await tester.pumpAndSettle();

      // التبويبات الخمسة موجودة، ولا يوجد تبويب إعدادات.
      // تعديل 18/12/2026: الرئيسية بقت فيها لينكات أقسام بنفس الأسماء
      // («الموسوعة»، «كل الشغل»)، فالفحص بقى جوه شريط التنقل نفسه.
      Finder tab(String label) => find.descendant(
            of: find.byType(BottomNavigationBar),
            matching: find.text(label),
          );
      expect(tab('الرئيسية'), findsOneWidget);
      expect(tab('الموسوعة'), findsOneWidget);
      expect(tab('الشغل'), findsOneWidget);
      expect(tab('الحاسبات'), findsOneWidget);
      expect(tab('المراجع'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BottomNavigationBar),
          matching: find.text('الإعدادات'),
        ),
        findsNothing,
      );
      expect(find.byIcon(Icons.settings), findsOneWidget);

      // تعديل 18/12/2026 (تنظيم القوائم): تبويب «الشغل» (كان «الحاسب»)
      // يفتح رئيسية المحاسبة بقوائمها، وتبويب «الحاسبات» مستقل بجانبه.
      await tester.tap(find.text('الشغل'));
      await tester.pumpAndSettle();
      expect(find.text('المتبقي عند العملاء'), findsOneWidget);
      expect(find.text('قوائم'), findsOneWidget);
      expect(find.text('شغل ومشاريع'), findsOneWidget);

      // تبويب الحاسبات: مجموعات بعنوان وعدد.
      await tester.tap(find.text('الحاسبات'));
      await tester.pumpAndSettle();
      expect(find.text('حاسبات الشغل'), findsOneWidget);
      expect(find.text('حاسب الغرف'), findsOneWidget);
      await tester.tap(find.text('مقايسة سريعة'));
      await tester.pumpAndSettle();
      expect(find.text('احسب'), findsOneWidget);
      // الشريط العلوي في التطبيق زرار رجوع مخصص (مش BackButton عادي).
      await tester.tap(find.byIcon(Icons.arrow_forward_ios).first);
      await tester.pumpAndSettle();

      // تبويب المراجع يفتح أرقام الطوارئ.
      await tester.tap(find.text('المراجع'));
      await tester.pumpAndSettle();
      expect(find.text('أرقام الطوارئ'), findsOneWidget);
      expect(find.text('ألوان الأسلاك'), findsOneWidget);

      // زر الترس يفتح الإعدادات، واختيار المظهر يبدّل الثيم.
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();
      expect(find.text('المظهر'), findsOneWidget);
      expect(find.text('تلقائي'), findsOneWidget);
      expect(find.text('فاتح'), findsOneWidget);
      expect(find.text('ليلي'), findsOneWidget);
      expect(state.darkMode, isFalse);
      await tester.tap(find.text('ليلي'));
      await tester.pumpAndSettle();
      expect(state.darkMode, isTrue);
      await tester.tap(find.text('فاتح'));
      await tester.pumpAndSettle();
      expect(state.darkMode, isFalse);
    });
  });
}
