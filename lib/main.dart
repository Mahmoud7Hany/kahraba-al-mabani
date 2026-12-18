// ══ main.dart — مدخل التطبيق ══
// بيعمل إيه: يشغّل التطبيق، وبيعرض شاشة الفتح (اللوجو)، ثم شاشة الترحيب أول مرة، وبعدها الهيكل الأساسي بالتبويبات الخمسة.
// أهم اللي جواه: main() وKahrabaApp وSplashScreen وOnboardingScreen وShell (الشريط السفلي).
// تعدّل إيه فين: ترتيب التبويبات وأسماءها وأيقوناتها في `_ShellState` (ودي أول حاجة تتعدل لو التبويبات اتغيّرت)؛ نص الترحيب وخطواته في `OnboardingScreen`؛ مدة شاشة الفتح في `_SplashScreenState`.
// بيعتمد على: AppState (الحالة المشتركة) + كل صفحات lib/features، والترحيب بيقرأ أرقام الموسوعة من assets/content/volumes.json.

// تعديل 18/12/2026: تنفيذ التصميم المعتمد — الشريط العلوي بقى
// بشعار الصاعقة واسم التطبيق وأزرار مدوّرة شفافة في الفاتح والليلي.
// تعديل 18/12/2026 (إصلاح عيب): الأونبوردنج كان بيقول 7 مجلدات
// والمكتبة فيها 8 مجلدات فعلاً — اتظبط العدد.
// main.dart — نقطة دخول التطبيق
// Splash ثم Onboarding (3 شرائح) ثم الـ Shell بالتبويبات الخمسة.
// التطبيق عربي RTL بالكامل، ويعمل دون إنترنت.
// ملء الشاشة (edge-to-edge): خلفية التطبيق تمتد لآخر الشاشة فوق
// وتحت، وأشرطة النظام شفافة، والمحتوى داخل SafeArea.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'app/app_state.dart';
import 'app/theme.dart';
import 'app/ui.dart';
import 'core/brand.dart';
import 'core/counts.dart';
import 'data/content.dart';
import 'features/work/work_page.dart';
import 'features/home/home_page.dart';
import 'features/library/library_page.dart';
import 'features/reader/reader_page.dart';
import 'features/references/references_page.dart';
import 'features/search/search_page.dart';
import 'features/settings/settings_page.dart';
import 'features/calculators/calculators_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // ملء الشاشة: التطبيق يمتد خلف أشرطة النظام (شفافة).
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // شاشة خطأ عربية ودودة بدل الشاشة البيضاء لو رمى أي widget
  // أثناء البناء (قيمة تالفة مثلاً).
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return const Material(
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'حدث خطأ غير متوقع في عرض هذه الشاشة.\n'
              'أعد تحميل الصفحة، ولو تكرر أعد تشغيل التطبيق.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
          ),
        ),
      ),
    );
  };
  AppState state;
  try {
    state = AppState();
    await state.load();
  } catch (_) {
    // شبكة أمان أخيرة: load() نفسها لا ترمي أبداً، لكن لو حصل
    // أي شيء غير متوقع فالتطبيق يفتح بالقيم الافتراضية
    // بدل شاشة بيضاء فاضية.
    state = AppState();
  }
  runApp(KahrabaApp(state: state));
}

/// الجذر: يبني MaterialApp عربي RTL مع الثيم الفاتح/الغامق من الحالة.
class KahrabaApp extends StatelessWidget {
  const KahrabaApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        // أشرطة نظام شفافة مع أيقونات مناسبة للفاتح/الغامق.
        // الوضع التلقائي يتبع سطوع النظام من المنصة مباشرة.
        final effectiveDark = state.themePreference == 'auto'
            ? WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark
            : state.darkMode;
        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            statusBarIconBrightness:
                effectiveDark ? Brightness.light : Brightness.dark,
            systemNavigationBarIconBrightness:
                effectiveDark ? Brightness.light : Brightness.dark,
          ),
        );
        return MaterialApp(
          title: 'كهرباء المباني',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const <Locale>[Locale('ar')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildTheme(dark: false),
          darkTheme: buildTheme(dark: true),
          themeMode: switch (state.themePreference) {
            'dark' => ThemeMode.dark,
            'auto' => ThemeMode.system,
            _ => ThemeMode.light,
          },
          // الويب: يعرض التطبيق بعرض الشاشة الكامل كما على الهاتف —
          // (أُزيل قيد العرض 720px في v1.1.3 لأنه كان يمنع رسم الواجهة
          // على شاشات الديسكتوب العريضة فيعارض HTML renderer).
          builder: (context, child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              // حجم الخط من الإعدادات بيتطبق على التطبيق كله (قبل كده
              // كان بيأثر على صفحة القراءة بس).
              child: MediaQuery.withClampedTextScaling(
                minScaleFactor: state.fontScale,
                maxScaleFactor: state.fontScale,
                child: child!,
              ),
            );
          },
          home: SplashScreen(state: state),
        );
      },
    );
  }
}

/// شاشة البداية: الأيقونة واسم التطبيق، ثم Onboarding أو الرئيسية.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.state});
  final AppState state;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => widget.state.onboardingDone
              ? Shell(state: widget.state)
              : OnboardingScreen(state: widget.state),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF0D47A1),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            // الصاعقة مرسومة بلا خلفية — لا يظهر أي مربع.
            AppLogo(size: 140),
            SizedBox(height: 24),
            Text(
              'كهرباء المباني',
              style: TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'من الصفر للاحتراف',
              style: TextStyle(color: Colors.amber, fontSize: 18),
            ),
            SizedBox(height: 32),
            CircularProgressIndicator(color: Colors.amber),
          ],
        ),
      ),
    );
  }
}

/// شاشات التعريف: الموسوعة، الأدوات والحاسبات، شغل من غير نت.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.state});
  final AppState state;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  // عدّاد الموسوعة بيتقرا من volumes.json نفسه — مفيش رقم مكتوب في
  // الكود، فأي مجلد أو فصل جديد بيظهر في الأونبوردنج من غير تعديل.
  int _volumeCount = 0;
  int _chapterCount = 0;

  @override
  void initState() {
    super.initState();
    ContentService.instance.loadVolumes().then((volumes) {
      if (!mounted) return;
      setState(() {
        _volumeCount = volumes.length;
        _chapterCount =
            volumes.fold<int>(0, (sum, v) => sum + v.chapters.length);
      });
    });
  }

  List<(IconData, String, String)> get _slides =>
      <(IconData, String, String)>[
        (
          Icons.menu_book,
          'موسوعة كاملة',
          _chapterCount == 0
              ? 'مجلدات كاملة، من السلامة حتى المشروعات العملية.'
              : '${countPhrase(_volumeCount, one: 'مجلد واحد', two: 'مجلدين', few: 'مجلدات', many: 'مجلداً')}'
                  ' و${chaptersPhrase(_chapterCount)}، من السلامة حتى المشروعات العملية.',
        ),
        (
          Icons.calculate,
          'أدوات وحاسبات',
          '15 حاسبة عملية للفني: أحمال، أسلاك، قواطع، تأريض، إنارة، ومقايسة.',
        ),
        (
          Icons.wifi_off,
          'شغل من غير نت',
          'كل المحتوى والحاسبات تعمل دون إنترنت، في الموقع وفي أي مكان.',
        ),
      ];

  /// إنهاء التعريف والانتقال للتطبيق — مشترك بين «ابدأ» و«تخطي».
  void _finish() {
    widget.state.finishOnboarding();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => Shell(state: widget.state),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // تعديل 19/12/2026 (عيب 13): الشاشة التعريفية كانت من غير
            // «رجوع» ولا «تخطي» ظاهر — السحب الأفقي بس. دلوقتي فيه
            // زرارين واضحين فوق: رجوع (من الشاشة التانية) وتخطي (دائماً).
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: <Widget>[
                  if (_page > 0)
                    TextButton.icon(
                      onPressed: () => _controller.previousPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                      ),
                      icon: const Icon(Icons.chevron_right, size: 20),
                      label: const Text('رجوع'),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: _finish,
                    child: const Text('تخطي'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, index) {
                  final (icon, title, desc) = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(icon,
                            size: 96,
                            color: AppColors.primaryText(context)),
                        const SizedBox(height: 24),
                        Text(
                          title,
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          desc,
                          style: Theme.of(context).textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List<Widget>.generate(
                _slides.length,
                (i) => Container(
                  margin: const EdgeInsets.all(4),
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _page == i ? const Color(0xFFFFB300) : Colors.grey,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'اسحب لليسار للشاشة اللي بعدها، أو دوس «التالي»',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (_page < _slides.length - 1) {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                      );
                    } else {
                      _finish();
                    }
                  },
                  child: Text(_page < _slides.length - 1 ? 'التالي' : 'ابدأ'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// الـ Shell: التبويبات الخمسة (الرئيسية، الموسوعة، الشغل، الحاسبات،
/// المراجع). الإعدادات ليست تبويباً — تُفتح بزر الترس في الشريط العلوي.
/// تبويب الحاسب رئيسيته قسم الحسابات (المرحلة 2): ملخصات وبدء
/// سريع وفواتير ونوتة عملاء؛ وحاسب الغرف وحاسبة النقط يُفتحان
/// من كروت البدء. أي شاشة على بُعد خطوتين كحد أقصى من الرئيسية.
class Shell extends StatefulWidget {
  const Shell({super.key, required this.state});
  final AppState state;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  /// التبويبات اللي اتفتحت مرة واحدة على الأقل. الباقي بيتعمله
  /// SizedBox فاضي — بدل بناء الخمس تبويبات مع بعض أول ما التطبيق يفتح.
  final Set<int> _visitedTabs = <int>{0};

  void _goToTab(int index) {
    setState(() {
      _tab = index;
      _visitedTabs.add(index);
    });
  }

  void _openChapter(ChapterRef ref, String volumeId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReaderPage(
          ref: ref,
          volumeId: volumeId,
          state: widget.state,
          onOpenChapter: _openChapter,
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: const BrandAppBar(title: 'الإعدادات', showBack: true),
          body: SettingsPage(state: widget.state),
        ),
      ),
    );
  }

  /// هل الوضع الغامق فعّال الآن؟ (التلقائي يتبع سطوع النظام).
  bool _isEffectivelyDark(BuildContext context) {
    if (widget.state.themePreference == 'auto') {
      return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark;
    }
    return widget.state.darkMode;
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomePage(
        state: widget.state,
        onOpenChapter: _openChapter,
        onTab: (i) => _goToTab(i),
      ),
      LibraryPage(state: widget.state, onOpenChapter: _openChapter),
      // الشغل: كان اسمه «الحاسب» — بقى عملاء وفواتير وخامات وتقارير
      // وشغل ومشاريع. الحاسبات الـ15 بقت تبويب مستقل بجانبه.
      WorkPage(state: widget.state),
      CalculatorsPage(state: widget.state),
      ReferencesPage(embedded: true, state: widget.state),
    ];
    return Scaffold(
      // الشريط العلوي في التصميم الجديد: صاعقة + اسم التطبيق،
      // وأزرار البحث والوضع الليلي والإعدادات في مربعات مدوّرة.
      appBar: BrandAppBar(
        showBolt: true,
        title: 'كهرباء المباني',
        actions: <Widget>[
          AppBarRoundButton(
            icon: Icons.search,
            tooltip: 'بحث',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: const BrandAppBar(title: 'بحث', showBack: true),
                  body: SearchPage(
                    state: widget.state,
                    onOpenChapter: _openChapter,
                  ),
                ),
              ),
            ),
          ),
          AppBarRoundButton(
            icon: _isEffectivelyDark(context)
                ? Icons.light_mode
                : Icons.dark_mode,
            tooltip: _isEffectivelyDark(context)
                ? 'الوضع الفاتح'
                : 'الوضع الليلي',
            onPressed: () {
              widget.state.setThemePreference(
                _isEffectivelyDark(context) ? 'light' : 'dark',
              );
              setState(() {});
            },
          ),
          AppBarRoundButton(
            icon: Icons.settings,
            tooltip: 'الإعدادات',
            onPressed: _openSettings,
          ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: List<Widget>.generate(
          pages.length,
          (i) => _visitedTabs.contains(i) ? pages[i] : const SizedBox.shrink(),
        ),
      ),
      // SafeArea: شريط التنقل فوق شريط نظام أندرويد ولا يتغطى به.
      bottomNavigationBar: SafeArea(
        top: false,
        // ألوان التبويبات من الثيم (فاتح/غامق) — لا لون ثابت هنا
        // حتى لا يختفي المحدد على الخلفية الغامقة.
        child: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) => _goToTab(i),
          type: BottomNavigationBarType.fixed,
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(icon: Icon(Icons.home), label: 'الرئيسية'),
            BottomNavigationBarItem(
                icon: Icon(Icons.library_books), label: 'الموسوعة'),
            BottomNavigationBarItem(
                icon: Icon(Icons.engineering), label: 'الشغل'),
            BottomNavigationBarItem(
                icon: Icon(Icons.calculate), label: 'الحاسبات'),
            // menu_book بدل article: الخط المشذّب على الموقع الحي (نسخة
            // قديمة من MaterialIcons) مفيهوش glyph الـ article فالتبويب
            // كان بيظهر من غير أيقونة — وmenu_book موجود في الخط الحي
            // ومستعمل في 5 أماكن في التطبيق فمضمون في أي subset.
            BottomNavigationBarItem(
                icon: Icon(Icons.menu_book), label: 'المراجع'),
          ],
        ),
      ),
    );
  }
}
