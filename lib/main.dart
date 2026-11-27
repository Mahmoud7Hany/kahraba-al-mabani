// main.dart — نقطة دخول التطبيق
// Splash ثم Onboarding (3 شرائح) ثم الـ Shell بالتبويبات الخمسة.
// التطبيق عربي RTL بالكامل، ويعمل دون إنترنت.
// ملء الشاشة (edge-to-edge): خلفية التطبيق تمتد لآخر الشاشة فوق
// وتحت، وأشرطة النظام شفافة، والمحتوى داخل SafeArea.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'app/app_state.dart';
import 'app/theme.dart';
import 'core/brand.dart';
import 'data/content.dart';
import 'features/calculators/calculators_page.dart';
import 'features/home/home_page.dart';
import 'features/library/library_page.dart';
import 'features/reader/reader_page.dart';
import 'features/search/search_page.dart';
import 'features/settings/settings_page.dart';
import 'features/tools/tools_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // ملء الشاشة: التطبيق يمتد خلف أشرطة النظام (شفافة).
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final state = AppState();
  await state.load();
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
        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            statusBarIconBrightness:
                state.darkMode ? Brightness.light : Brightness.dark,
            systemNavigationBarIconBrightness:
                state.darkMode ? Brightness.light : Brightness.dark,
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
          themeMode: state.darkMode ? ThemeMode.dark : ThemeMode.light,
          // الويب فقط: في الشاشات الواسعة (ديسكتوب/تابلت) قيّد عرض
          // المحتوى بعمود في المنتصف ليبقى شكل التطبيق كالهاتف دون تمدد
          // أو قص. على الهواتف والتطبيق الأصلي لا يتغير شيء.
          builder: (context, child) {
            final Widget app = Directionality(
              textDirection: TextDirection.rtl,
              child: child!,
            );
            if (!kIsWeb) return app;
            return LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth <= 720) return app;
                return Container(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: app,
                  ),
                );
              },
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
    Future<void>.delayed(const Duration(milliseconds: 1500), () {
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

  static const List<(IconData, String, String)> _slides =
      <(IconData, String, String)>[
    (
      Icons.menu_book,
      'موسوعة كاملة',
      '7 مجلدات في 8 أجزاء و42 فصلاً، من السلامة حتى المشروعات العملية.',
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
                        Icon(icon, size: 96, color: const Color(0xFF0D47A1)),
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
                      widget.state.finishOnboarding();
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => Shell(state: widget.state),
                        ),
                      );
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

/// الـ Shell: التبويبات الخمسة (الرئيسية، المكتبة، الحاسبات، أدواتي، الإعدادات).
class Shell extends StatefulWidget {
  const Shell({super.key, required this.state});
  final AppState state;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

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

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomePage(
        state: widget.state,
        onOpenChapter: _openChapter,
        onTab: (i) => setState(() => _tab = i),
      ),
      LibraryPage(state: widget.state, onOpenChapter: _openChapter),
      CalculatorsPage(state: widget.state),
      ToolsPage(state: widget.state, onOpenChapter: _openChapter),
      SettingsPage(state: widget.state),
    ];
    const titles = <String>[
      'الرئيسية',
      'المكتبة',
      'الحاسبات',
      'أدواتي',
      'الإعدادات',
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tab]),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'بحث',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('بحث')),
                  body: SearchPage(
                    state: widget.state,
                    onOpenChapter: _openChapter,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _tab, children: pages),
      // SafeArea: شريط التنقل فوق شريط نظام أندرويد ولا يتغطى به.
      bottomNavigationBar: SafeArea(
        top: false,
        child: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFF0D47A1),
          unselectedItemColor: Colors.grey,
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(icon: Icon(Icons.home), label: 'الرئيسية'),
            BottomNavigationBarItem(
                icon: Icon(Icons.library_books), label: 'المكتبة'),
            BottomNavigationBarItem(
                icon: Icon(Icons.calculate), label: 'الحاسبات'),
            BottomNavigationBarItem(icon: Icon(Icons.build), label: 'أدواتي'),
            BottomNavigationBarItem(
                icon: Icon(Icons.settings), label: 'الإعدادات'),
          ],
        ),
      ),
    );
  }
}
