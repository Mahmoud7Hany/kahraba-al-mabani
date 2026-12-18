// ══ theme.dart — الألوان والخطوط والحركة ══
// بيعمل إيه: يعرّف هوية التطبيق: أزرق #0D47A1 وكهرمان #FFB300، وخط Cairo، وثيم فاتح وثيم ليلي، وانتقالات الصفحات.
// أهم اللي جواه: AppColors (الألوان الأساسية والرسمية)، وثيم فاتح/ليلي، و`_SlideFadeTransition` لحركة الانتقال.
// تعدّل إيه فين: أي لون أو خط أو حجم عام: من هنا بس (مش من الشاشات)؛ لو بتغيّر لون لازم تعدّله في الثيمين الفاتح والليلي مع بعض.
// بيعتمد على: لا يعتمد على أي ملف تاني — وكل الشاشات والمكوّنات بتقرأ منه.

// تعديل 18/12/2026: تنفيذ التصميم المعتمد — حواف 20 للبطاقات،
// حقول بحافة 16، شريط علوي 62px، وأزرار أساسية موحّدة الحجم.
// تعديل 18/12/2026: خط Cairo على شرائح الفلاتر وقوائم الاختيار
// (كانت بتطلع حروف عربي مقطّعة لأن الستايل كان بيورّث Roboto).
// theme.dart — هوية التطبيق البصرية
// الألوان من البرومبت: أزرق عميق أساسي، كهرماني ثانوي.
// الوضع الفاتح خلفية #F7F9FC، والوضع الغامق خلفية #121212
// وسطوح #1E1E1E ونص فاتح — يطبق على كل الشاشات بدون استثناء
// (AppBar، شريط التنقل، البطاقات، القارئ، الجداول، التنبيهات،
// الحاسبات، النوافذ المنبثقة) حتى يبقى كل نص مقروءاً بتباين كافٍ.
import 'package:flutter/material.dart';

/// ألوان الهوية الثابتة في كل الشاشات.
class AppColors {
  static const Color primary = Color(0xFF0D47A1); // أزرق عميق
  static const Color primaryLight = Color(0xFF90CAF9); // أزرق فاتح للغامق
  static const Color amber = Color(0xFFFFB300); // كهرماني
  static const Color success = Color(0xFF2E7D32); // أخضر
  static const Color danger = Color(0xFFC62828); // أحمر
  static const Color warning = Color(0xFFEF6C00); // برتقالي
  static const Color lightBackground = Color(0xFFF7F9FC);
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkText = Color(0xFFEDEDED); // نص أساسي في الغامق
  static const Color darkTextSecondary = Color(0xFFB0B0B0); // نص ثانوي

  /// لون يتكيف مع الثيم: فاتح في الوضع الفاتح، ونسخة أفتح في الغامق.
  static Color adaptive(
    BuildContext context,
    Color light,
    Color dark,
  ) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  /// اللون الأساسي للنصوص والعناوين والروابط حسب الثيم.
  static Color primaryText(BuildContext context) =>
      adaptive(context, primary, primaryLight);

  /// لون نص/حدود إجراءات الخطر (مثل «حذف»): الأحمر الغامق
  /// 0xFFC62828 تباينه ضعيف على خلفية #121212، ففي الليلي
  /// نستخدم أحمر فاتح واضح 0xFFEF5350. الثابت danger نفسه
  /// لا يتغير (مستخدم كلون خطأ في الثيم وأماكن أخرى).
  static Color dangerText(BuildContext context) => adaptive(
        context,
        danger,
        const Color(0xFFEF5350),
      );

  /// خلفية صندوق تنبيه حسب الثيم (فاتحة في الفاتح، داكنة في الغامق).
  static Color calloutBg(BuildContext context, Color lightBg, Color darkBg) =>
      adaptive(context, lightBg, darkBg);

  /// خلفيات التنبيهات الجاهزة حسب الثيم.
  static Color warningBg(BuildContext context) => adaptive(
        context,
        const Color(0xFFFFF3E0),
        const Color(0xFF3A2A00),
      );
  static Color dangerBg(BuildContext context) => adaptive(
        context,
        const Color(0xFFFDECEA),
        const Color(0xFF4A1A1A),
      );
  static Color successBg(BuildContext context) => adaptive(
        context,
        const Color(0xFFE8F5E9),
        const Color(0xFF1B3A1F),
      );
  static Color infoBg(BuildContext context) => adaptive(
        context,
        const Color(0xFFE3F2FD),
        const Color(0xFF14273D),
      );

  /// لون نص ملوّن (أحمر/أخضر/برتقالي) يبقى مقروءاً في الغامق.
  static Color tintedText(BuildContext context, Color light, Color dark) =>
      adaptive(context, light, dark);
}

/// يبني ثيم Material 3 فاتحاً أو غامقاً مع خط Cairo المضمّن محلياً
/// لكل النصوص والعناوين — يعمل دون إنترنت تماماً.
ThemeData buildTheme({required bool dark}) {
  final base = dark
      ? ThemeData.dark(useMaterial3: true)
      : ThemeData.light(useMaterial3: true);
  final colorScheme = dark
      ? const ColorScheme.dark(
          primary: AppColors.primaryLight,
          secondary: AppColors.amber,
          surface: AppColors.darkSurface,
          error: Color(0xFFEF9A9A),
          onPrimary: Color(0xFF000000),
          onSecondary: Color(0xFF000000),
          onSurface: AppColors.darkText,
          onSurfaceVariant: AppColors.darkTextSecondary,
        )
      : ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
          primary: AppColors.primary,
          secondary: AppColors.amber,
          error: AppColors.danger,
        );
  // خط Cairo مضمّن محلياً (pubspec) — لا يُنزَّل من الإنترنت،
  // فيعمل التطبيق كاملاً دون إنترنت بما فيه التطبيق المثبّت PWA.
  final textTheme = base.textTheme.apply(
    fontFamily: 'Cairo',
    bodyColor: dark ? AppColors.darkText : const Color(0xFF1A1A1A),
    displayColor: dark ? AppColors.darkText : const Color(0xFF1A1A1A),
  );
  final headings = textTheme;
  return base.copyWith(
    colorScheme: colorScheme,
    scaffoldBackgroundColor:
        dark ? AppColors.darkBackground : AppColors.lightBackground,
    textTheme: headings,
    appBarTheme: AppBarTheme(
      backgroundColor:
          dark ? const Color(0xFF0F1319) : AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 62,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor:
          dark ? AppColors.darkSurface : Colors.white,
      selectedItemColor: dark ? AppColors.amber : AppColors.primary,
      unselectedItemColor:
          dark ? AppColors.darkTextSecondary : Colors.grey,
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
    cardTheme: CardTheme(
      elevation: dark ? 0 : 2,
      shadowColor: const Color(0x140D47A1),
      color: dark ? const Color(0xFF161B22) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: dark
            ? const BorderSide(color: Color(0xFF232A33))
            : BorderSide.none,
      ),
    ),
    dialogTheme: DialogTheme(
      backgroundColor: dark ? AppColors.darkSurface : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? const Color(0xFF2C2C2C) : const Color(0xFF323232),
      contentTextStyle: const TextStyle(color: Colors.white),
    ),
    dividerColor: dark ? const Color(0xFF333333) : const Color(0xFFE0E0E0),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: dark ? const Color(0xFF232A33) : const Color(0xFFE8EDF4),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
      filled: true,
      fillColor: dark ? const Color(0xFF1B2027) : Colors.white,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: dark ? const Color(0xFF2A2A2A) : const Color(0xFFEEEEEE),
      selectedColor: dark ? AppColors.amber : AppColors.primary,
      // تعديل 18/12/2026 (إصلاح عيب): لازم fontFamily هنا — بدونها
      // بتاخد Roboto الافتراضي اللي مفيهوش حروف عربي، فكانت شرائح
      // الفلاتر وأنواع الغرف بتطلع حروف وأرقام مقطّعة/مشفّرة.
      labelStyle: TextStyle(
        fontFamily: 'Cairo',
        color: dark ? AppColors.darkText : const Color(0xFF1A1A1A),
      ),
      // نص الشريحة المختارة: أبيض على الأزرق في الفاتح،
      // وأسود على الكهرماني في الغامق (أبيض على كهرماني لا يُقرأ).
      secondaryLabelStyle: TextStyle(
        fontFamily: 'Cairo',
        color: dark ? Colors.black : Colors.white,
      ),
    ),
    // مفاتيح واختيارات: كهرماني للمفعّل في الحالتين، ومسارات
    // متباينة مع الخلفية فلا تختفي في الغامق.
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.amber;
        }
        return dark ? const Color(0xFF9E9E9E) : const Color(0xFF757575);
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.amber.withOpacity(0.5);
        }
        return dark ? const Color(0xFF424242) : const Color(0xFFBDBDBD);
      }),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.amber;
        }
        return null;
      }),
      checkColor: WidgetStateProperty.all(Colors.black),
      side: BorderSide(
        color: dark ? AppColors.darkTextSecondary : Colors.grey,
        width: 1.5,
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.amber;
        }
        return dark ? AppColors.darkTextSecondary : Colors.grey;
      }),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.amber,
      inactiveTrackColor:
          dark ? const Color(0xFF424242) : const Color(0xFFE2E8F0),
      thumbColor: AppColors.amber,
      valueIndicatorColor: AppColors.amber,
      valueIndicatorTextStyle: const TextStyle(color: Colors.black),
      // تعديل 18/12/2026: شريط حجم الخط في التصميم خط مصمت بدون
      // علامات تقسيم — نخفي علامات التقسيم مع الاحتفاظ بالتثبيت.
      tickMarkShape: SliderTickMarkShape.noTickMark,
      trackHeight: 5,
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: dark ? AppColors.primaryLight : AppColors.primary,
      textColor: dark ? AppColors.darkText : const Color(0xFF1A1A1A),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: dark ? AppColors.amber : AppColors.primary,
        foregroundColor: dark ? Colors.black : Colors.white,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        textStyle: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: dark ? const Color(0xFF2C6BE0) : AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        textStyle: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: dark ? AppColors.primaryLight : AppColors.primary,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: dark ? AppColors.primaryLight : AppColors.primary,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return dark ? AppColors.amber : AppColors.primary;
          }
          return null;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return dark ? Colors.black : Colors.white;
          }
          return dark ? AppColors.darkText : const Color(0xFF1A1A1A);
        }),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: dark ? AppColors.darkSurface : Colors.white,
      textStyle: TextStyle(
        fontFamily: 'Cairo',
        color: dark ? AppColors.darkText : const Color(0xFF1A1A1A),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? AppColors.darkSurface : Colors.white,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: dark ? AppColors.amber : AppColors.primary,
      foregroundColor: dark ? Colors.black : Colors.white,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.amber,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.android: _SlideFadeTransition(),
        TargetPlatform.iOS: _SlideFadeTransition(),
      },
    ),
  );
}

/// انتقال مخصص: انزلاق خفيف + تلاشي، 250 مللي، Curves.easeOutCubic.
class _SlideFadeTransition extends PageTransitionsBuilder {
  const _SlideFadeTransition();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0.08, 0),
        end: Offset.zero,
      ).animate(curved),
      child: FadeTransition(opacity: curved, child: child),
    );
  }
}
