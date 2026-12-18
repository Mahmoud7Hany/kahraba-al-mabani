// ══ settings_page.dart — الإعدادات ══
// بيعمل إيه: المظهر (فاتح/ليلي)، اسم المهني، النسخة الاحتياطية (تصدير/استيراد)، فحص النسخة الأحدث، و«عن التطبيق».
// أهم اللي جواه: SettingsPage و_SettingsPageState و_PasteJsonDialog.
// تعدّل إيه فين: أي إعداد جديد: ضيفه هنا + في AppState + في backup.dart؛ رقم الإصدار المعروض من core/app_version.dart.
// بيعتمد على: app_state وapp_version وbackup وweb_file.

// تعديل 18/12/2026: تنفيذ التصميم المعتمد للإعدادات — كروت لكل
// قسم، المظهر كثلاثة أزرار + شريط حجم الخط + مفتاح الأرقام،
// التأريض كخيارين واضحين، والبيانات صفوف مجمّعة في كارت واحد.
// settings_page.dart — الإعدادات
// المظهر (تلقائي/فاتح/ليلي)، حجم الخط، شكل الأرقام، بيانات
// الفاتورة (عنوان واسم مهني وتليفون ولوجو وعملة)، نسخة احتياطية
// كاملة واستعادة، فحص التحديثات، مسح التقدم، عن التطبيق.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../core/app_version.dart';
import '../../core/backup.dart';
import '../../core/web_file.dart';
import '../../core/counts.dart';

/// صفحة الإعدادات.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.state});
  final AppState state;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _invoiceTitleController;
  late final TextEditingController _professionalNameController;
  late final TextEditingController _professionalPhoneController;
  late final TextEditingController _currencyController;
  String _updateStatus = '';
  bool _checkingUpdate = false;

  @override
  void initState() {
    super.initState();
    final state = widget.state;
    _invoiceTitleController =
        TextEditingController(text: state.invoiceTitle);
    _professionalNameController =
        TextEditingController(text: state.professionalName);
    _professionalPhoneController =
        TextEditingController(text: state.professionalPhone);
    _currencyController =
        TextEditingController(text: state.currencySymbol);
    state.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
    _invoiceTitleController.dispose();
    _professionalNameController.dispose();
    _professionalPhoneController.dispose();
    _currencyController.dispose();
    super.dispose();
  }

  /// يعيد كتابة نص حقول الإعدادات من الحالة الحالية.
  /// حقول النص مربوطة بـ TextEditingController أُنشئت مرة واحدة في
  /// initState، فبعد الاستعادة (أو أي تغيير للحالة من خارج الصفحة)
  /// تفضل شايفة القيم القديمة لحد ما تُزامَن يدوياً — ده كان عيب
  /// «عنوان الفاتورة فضل X بعد الاستعادة رغم أن البيانات رجعت صح».
  /// المزامنة مشروطة بالاختلاف فقط، فكتابة المستخدم لا تتأثر
  /// (أثناء الكتابة الحالة والحقول متطابقان بعد كل حفظ onChanged).
  void _syncControllersFromState() {
    final state = widget.state;
    if (_invoiceTitleController.text != state.invoiceTitle) {
      _invoiceTitleController.text = state.invoiceTitle;
    }
    if (_professionalNameController.text != state.professionalName) {
      _professionalNameController.text = state.professionalName;
    }
    if (_professionalPhoneController.text != state.professionalPhone) {
      _professionalPhoneController.text = state.professionalPhone;
    }
    if (_currencyController.text != state.currencySymbol) {
      _currencyController.text = state.currencySymbol;
    }
  }

  /// أي تغيير في الحالة (استعادة، حفظ من شاشة أخرى...) يزامِن
  /// الحقول تلقائياً — فلا تعود خانة شايفة قيمة قديمة أبداً.
  void _onStateChanged() => _syncControllersFromState();

  /// بطاقة اختيار التأريض في خطط الشغل: المختارة بحد أزرق وعلامة
  /// صح، والضغط يحفظ الاختيار ويحدّث البطاقات فوراً.
  Widget _earthingOptionCard({
    required bool value,
    required String title,
    required String desc,
    required IconData icon,
    required TileTone tone,
  }) {
    final selected = widget.state.withEarthing == value;
    final dark = Ui.isDark(context);
    return AppCard(
      onTap: () {
        widget.state.setWithEarthing(value);
        setState(() {});
      },
      border: selected
          ? Border.all(color: AppColors.primary, width: 1.6)
          : Border.all(color: Ui.line(context)),
      child: Row(
        children: <Widget>[
          IconTile(icon: icon, tone: tone, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: dark ? Colors.white : const Color(0xFF0B1524),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11.5,
                    height: 1.5,
                    color: Ui.muted(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? AppColors.primary : Colors.transparent,
              border: Border.all(
                color: selected
                    ? AppColors.primary
                    : (dark ? const Color(0xFF3A4553) : const Color(0xFFCBD5E1)),
                width: 1.6,
              ),
            ),
            child: selected
                ? const Icon(Icons.check, size: 15, color: Colors.white)
                : null,
          ),
        ],
      ),
    );
  }

  Future<void> _pickLogo() async {
    try {
      // منتقي ملفات المتصفح نفسه (package:web) بدل FilePicker —
      // نسخة FilePicker للويب بترمي استثناء في بناء الـ release
      // فالمنتقي مبيفتحش أصلاً على الموقع الحي.
      final bytes = await pickFileBytes(accept: 'image/*');
      if (bytes == null) return;
      if (bytes.length > 500 * 1024) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('الصورة كبيرة — اختر لوجو أصغر من 500 كيلوبايت')),
        );
        return;
      }
      widget.state.saveInvoiceSettings(
        invoiceLogoBase64: base64Encode(bytes),
        showLogoOnInvoice: true,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم رفع اللوجو')),
      );
      setState(() {});
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّر رفع اللوجو')),
      );
    }
  }

  Future<void> _checkUpdate() async {
    setState(() {
      _checkingUpdate = true;
      _updateStatus = 'جارٍ الفحص…';
    });
    try {
      final response = await http
          .get(Uri.parse(liveVersionUrl))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        // build_number في الملف الحي نص ("8") — نقبل النص والرقم معاً.
        final rawBuild = data['build_number'];
        final liveBuild = rawBuild is num
            ? rawBuild.toInt()
            : int.tryParse(rawBuild.toString()) ?? 0;
        setState(() {
          _updateStatus = liveBuild > appBuildNumber
              ? 'يوجد إصدار أحدث ($liveBuild) — حدّث التطبيق من الموقع.'
              : 'تطبيقك محدّث — الإصدار الحالي هو الأحدث.';
        });
      } else {
        setState(() {
          _updateStatus =
              'تعذّر الفحص (خطأ ${response.statusCode}) — تحقق من الاتصال.';
        });
      }
    } catch (_) {
      setState(() {
        _updateStatus = 'تعذّر الفحص — تحقق من الاتصال بالإنترنت.';
      });
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  /// حفظ نسخة احتياطية كاملة: تنزيل ملف حقيقي واحد فيه كل شيء
  /// (العملاء والفواتير والحاسب والإعدادات والتقدم).
  /// التنزيل عبر web_file (رابط <a download> بلا target=_blank
  /// وإلغاء مؤجل لرابط الـ Blob) — FilePicker.saveFile كان يفتح
  /// تبويباً جديداً ويلغي الرابط فوراً فكان التنزيل يفشل على
  /// الموبايل. ولو فشل التنزيل يظهر حوار فيه سبب الخطأ وبديلان:
  /// مشاركة الملف أو نسخ نصه (فلا يضيع شيء).
  Future<void> _exportFullBackup() async {
    final state = widget.state;
    final fileName = backupFileName();
    late final String jsonText;
    try {
      jsonText = state.fullBackupJsonString();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'تعذّر تجهيز بيانات النسخة الاحتياطية — السبب: $e'),
          duration: const Duration(seconds: 6),
        ),
      );
      return;
    }
    final bytes = utf8.encode(jsonText);
    bool downloaded = false;
    Object? downloadError;
    try {
      downloaded = await downloadTextFile(fileName, bytes);
    } catch (e) {
      downloadError = e;
    }
    if (!mounted) return;
    if (downloaded) {
      state.setAccountsBackupAt(DateTime.now().toIso8601String());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('تم حفظ النسخة الاحتياطية الكاملة ($fileName)')),
      );
      setState(() {});
      return;
    }
    await _showBackupFallback(fileName, jsonText, bytes, downloadError);
  }

  /// حوار بديل عند فشل التنزيل: يعرض سبب الخطأ، وزرّا مشاركة
  /// الملف (Web Share API — موبايل) ونسخ نص النسخة (يعمل دائماً).
  Future<void> _showBackupFallback(
    String fileName,
    String jsonText,
    Uint8List bytes,
    Object? error,
  ) async {
    final canShare = canShareTextFile;
    final reason = error == null
        ? 'المتصفح لم يبدأ التنزيل (ربما منع التنزيلات أو النوافذ المنبثقة).'
        : 'سبب الخطأ: $error';
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تعذّر تنزيل النسخة الاحتياطية'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(reason),
            const SizedBox(height: 12),
            const Text(
                'جرّب أحد البديلين — بياناتك سليمة ولم يتغير شيء:'),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop('copy'),
            child: const Text('نسخ نص النسخة'),
          ),
          if (canShare)
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop('share'),
              child: const Text('مشاركة الملف'),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'copy') {
      await Clipboard.setData(ClipboardData(text: jsonText));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'تم نسخ نص النسخة الاحتياطية — الصقه في ملف واحفظه باسم ينتهي بـ .json'),
          duration: Duration(seconds: 6),
        ),
      );
    } else if (choice == 'share') {
      final shared = await shareTextFile(fileName, bytes);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(shared
              ? 'تمت مشاركة النسخة الاحتياطية ($fileName)'
              : 'تعذّرت المشاركة — جرّب نسخ النص'),
        ),
      );
      if (shared) {
        widget.state.setAccountsBackupAt(DateTime.now().toIso8601String());
        setState(() {});
      }
    }
  }

  /// استيراد التقدم اللي اتصدّر من «نسخ احتياطي (تصدير التقدم)»:
  /// دمج إضافة بس — مفيش حاجة موجودة بتتمسح.
  Future<void> _importProgress() async {
    final text = await showDialog<String>(
      context: context,
      builder: (context) => const _PasteJsonDialog(),
    );
    if (text == null || !mounted) return;
    try {
      final decoded = jsonDecode(text) as Map<String, dynamic>;
      final completed = (decoded['completed'] as List? ?? <dynamic>[])
          .whereType<String>()
          .toList();
      final bookmarks = (decoded['bookmarks'] as List? ?? <dynamic>[])
          .whereType<String>()
          .toList();
      widget.state.importProgress(completed: completed, bookmarks: bookmarks);
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'تم دمج التقدم: ${completed.length} فصل و${bookmarks.length} علامة')),
      );
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('النص ده مش نسخة تقدم صحيحة')),
      );
    }
  }

  /// استعادة من ملف: منتقي ملفات، ثم تحقق صارم من الملف قبل
  /// أي تغيير، ثم حوار تأكيد واضح (استبدال)، ثم الاستعادة.
  Future<void> _importFullBackup() async {
    final state = widget.state;
    // منتقي ملفات المتصفح نفسه (package:web) بدل FilePicker —
    // نسخة FilePicker للويب بترمي استثناء في بناء الـ release
    // فالمنتقي مبيفتحش أصلاً على الموقع الحي.
    final text = await pickFileText(accept: '.json');
    if (text == null) return;
    // التحقق أولاً — قبل أي تغيير في البيانات الحالية.
    final parsed = parseFullBackup(text);
    if (!mounted) return;
    if (parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'الملف ده مش نسخة احتياطية صحيحة — اختر ملف نسخة احتياطية '
              'من التطبيق (kahraba-backup-....json)'),
        ),
      );
      return;
    }
    var data = parsed;
    // عناصر يتيمة (بتشاور على عميل أو شغلانة مش موجودة): بنقول
    // للمستخدم بالأرقام وبنسأله قبل أي حاجة — مفيش حذف صامت.
    final orphans = countOrphans(parsed);
    if (orphans.any) {
      final clean = await askPruneOrphans(context, orphans);
      if (!mounted || clean == null) return;
      if (clean) data = pruneOrphans(parsed);
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('استعادة كاملة؟ هتستبدل كل البيانات الحالية'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'سيتم استبدال كل بيانات الحسابات والحاسب الحالية '
                'بمحتوى هذا الملف، وستفقد البيانات الحالية نهائياً.',
              ),
              const SizedBox(height: 12),
              Text(
                'محتوى الملف:\n'
                '· ${clientsPhrase(data.clients.length)}، ${jobsPhrase(data.jobs.length)}، '
                '${paymentsPhrase(data.payments.length)}\n'
                '· ${invoicesPhrase(data.invoices.length)}، '
                '${materialsPhrase(data.materials.length)}\n'
                '· حاسب الغرف: ${roomsPhrase(data.calcRooms.length)}، '
                '${linesPhrase(data.calcItems.length)}\n'
                '· التقدم والعلامات والإعدادات ستُستبدل أيضاً',
              ),
              const SizedBox(height: 12),
              Text(
                'تاريخ النسخة: ${parsed.exportedAt.length >= 10 ? parsed.exportedAt.substring(0, 10) : parsed.exportedAt}',
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('استعادة واستبدال'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    state.restoreFullBackup(data);
    // زامِن حقول النص مع القيم المستعادة (وإلا تفضل شايفة القديم).
    _syncControllersFromState();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تمت الاستعادة: ${clientsPhrase(data.clients.length)}، '
          '${invoicesPhrase(data.invoices.length)}، '
          '${paymentsPhrase(data.payments.length)} — كل البيانات رجعت',
        ),
      ),
    );
    setState(() {});
  }

  /// صف داخل كارت مجمّع (البيانات): أيقونة + عنوان + وصف + سهم.
  Widget _dataRow({
    required IconData icon,
    required TileTone tone,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool divider = true,
    bool danger = false,
  }) {
    return Column(
      children: <Widget>[
        if (divider) Divider(height: 1, color: Ui.line(context)),
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: <Widget>[
                IconTile(icon: icon, tone: tone, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      // IgnorePointer حول النص: النقر على نص عربي داخل
                      // صف قابل للنقر قد يبتلعه عطل hit-test محرك الويب.
                      IgnorePointer(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: danger
                                ? AppColors.dangerText(context)
                                : (Ui.isDark(context)
                                    ? Colors.white
                                    : const Color(0xFF0B1524)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      IgnorePointer(
                        child: Text(
                          subtitle,
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11.5,
                            height: 1.5,
                            color: Ui.muted(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TrailingChevron(size: 14, color: Ui.muted(context)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final logoBytes = state.invoiceLogoBase64;
    Uint8List? logoImage;
    if (logoBytes != null && logoBytes.isNotEmpty) {
      try {
        logoImage = base64Decode(logoBytes);
      } catch (_) {
        logoImage = null;
      }
    }
    const themeLabels = <String>['تلقائي', 'فاتح', 'ليلي'];
    const themeValues = <String>['auto', 'light', 'dark'];
    final themeIndex =
        themeValues.indexOf(state.themePreference).clamp(0, 2);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 96),
      children: <Widget>[
        const SectionHeading(title: 'المظهر'),
        const SizedBox(height: 10),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PillTabs(
                labels: themeLabels,
                index: themeIndex,
                onChanged: (i) => state.setThemePreference(themeValues[i]),
              ),
              const SizedBox(height: 6),
              Text(
                'التلقائي يتبع وضع النظام. وزر القمر/الشمس في الشريط العلوي يبدّل بين الفاتح والليلي بسرعة.',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11.5,
                  height: 1.5,
                  color: Ui.muted(context),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'حجم الخط',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Ui.isDark(context)
                            ? Colors.white
                            : const Color(0xFF0B1524),
                      ),
                    ),
                  ),
                  Text(
                    '${(state.fontScale * 100).toInt()}%',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              Slider(
                value: state.fontScale,
                min: 0.85,
                max: 1.4,
                divisions: 11,
                label: '${(state.fontScale * 100).toInt()}%',
                onChanged: state.setFontScale,
              ),
              Divider(height: 1, color: Ui.line(context)),
              // مفتاح «أرقام عربية هندية» اتشال: كان بيظهر في الإعدادات
              // وبس، ومفيش أي مكان في التطبيق بيقرأ القيمة — يعني كان
              // بيوعد بحاجة مش بتتنفذ. القيمة فضلت متخزنة للتوافق مع
              // النسخ الاحتياطية القديمة.
            ],
          ),
        ),
        const SizedBox(height: 20),
        const SectionHeading(title: 'التأريض في خطط الشغل'),
        const SizedBox(height: 10),
        // اختيار التأريض: يحدد هل خطط التأسيس والخامات والحاسبات
        // والقوائم تشمل التأريض أم لا (الـ RCD حماية إضافية فقط
        // وليس بديلاً عن الأرضي في كل الأحوال).
        _earthingOptionCard(
          value: true,
          title: 'بتوصيل أرضي',
          desc: 'المعيار الآمن — تأريض لكل الدوائر',
          icon: Icons.bolt,
          tone: TileTone.blue,
        ),
        const SizedBox(height: 10),
        _earthingOptionCard(
          value: false,
          title: 'من غير أرضي',
          desc:
              'الخطة والخامات من غير تأريض — الـ RCD حماية إضافية فقط وليس بديلاً عن الأرضي',
          icon: Icons.power_off,
          tone: TileTone.amber,
        ),
        const SizedBox(height: 20),
        const SectionHeading(title: 'البيانات'),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Column(
            children: <Widget>[
              _dataRow(
                icon: Icons.backup,
                tone: TileTone.blue,
                title: 'نسخة كاملة (كل البيانات)',
                subtitle:
                    'ينزّل ملفاً واحداً فيه كل شيء — العملاء والفواتير '
                    'والحاسب والإعدادات والتقدم'
                    '${state.accountsBackupAt == null ? '' : ' — آخر نسخة: ${state.accountsBackupAt!.substring(0, 10)}'}',
                divider: false,
                onTap: _exportFullBackup,
              ),
              _dataRow(
                icon: Icons.restore,
                tone: TileTone.blue,
                title: 'استعادة كاملة (بتستبدل كل حاجة)',
                subtitle:
                    'يرجّع كل شيء من ملف نسخة احتياطية — يستبدل البيانات '
                    'الحالية بعد تأكيدك، والملف الغلط لا يغيّر شيئاً',
                onTap: _importFullBackup,
              ),
              // تراجع عن استعادة غلط: نسخة أمان بتتحفظ تلقائياً قبل أي
              // استعادة كاملة، والصف ده بيظهر بس لو فيه نسخة محفوظة.
              if (state.preRestoreBackup != null)
                _dataRow(
                  icon: Icons.undo,
                  tone: TileTone.green,
                  title: 'الرجوع للنسخة اللي قبل آخر استعادة',
                  subtitle: 'يرجّع البيانات اللي كانت موجودة قبل آخر استعادة',
                  divider: false,
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('رجوع للنسخة السابقة؟'),
                        content: const Text(
                            'هيتم استبدال البيانات الحالية بالنسخة اللي كانت '
                            'قبل آخر استعادة.'),
                        actions: <Widget>[
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            child: const Text('إلغاء'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.of(context).pop(true),
                            child: const Text('رجوع'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true || !mounted) return;
                    final ok = state.restorePreRestoreBackup();
                    _syncControllersFromState();
                    setState(() {});
                    messenger.showSnackBar(
                      SnackBar(
                          content: Text(ok
                              ? 'رجعت البيانات اللي قبل آخر استعادة'
                              : 'مش قادر أرجّع النسخة — الملف تالف')),
                    );
                  },
                ),
              _dataRow(
                icon: Icons.download_done,
                tone: TileTone.blue,
                title: 'استيراد التقدم',
                subtitle: 'يلزق نص التقدم اللي اتصدّر من هنا ويدمجه',
                onTap: _importProgress,
              ),
              _dataRow(
                icon: Icons.backup_outlined,
                tone: TileTone.blue,
                title: 'نسخة التقدم والعلامات (ملف نصي)',
                subtitle: 'ينسخ التقدم والعلامات كملف نصي',
                onTap: () {
                  final data = jsonEncode(<String, dynamic>{
                    'completed': state.completedChapters.toList(),
                    'bookmarks': state.bookmarks.toList(),
                  });
                  Clipboard.setData(ClipboardData(text: data));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم نسخ النسخة الاحتياطية')),
                  );
                },
              ),
              _dataRow(
                icon: Icons.delete_forever,
                tone: TileTone.red,
                title: 'مسح التقدم',
                subtitle: 'يمسح الفصول المكتملة والعلامات والملاحظات والدرجات',
                danger: true,
                onTap: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('مسح التقدم؟'),
                      content: const Text(
                          'سيتم مسح كل الفصول المكتملة والعلامات والملاحظات ودرجات الاختبارات.'),
                      actions: <Widget>[
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Text('إلغاء'),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          child: const Text('مسح'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    await state.clearProgress();
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const SectionHeading(title: 'بيانات الفاتورة'),
        const SizedBox(height: 10),
        TextField(
          controller: _invoiceTitleController,
          decoration: const InputDecoration(
            labelText: 'عنوان الفاتورة',
            border: OutlineInputBorder(),
          ),
          onChanged: (value) =>
              state.saveInvoiceSettings(title: value.trim()),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _professionalNameController,
          decoration: const InputDecoration(
            labelText: 'الاسم المهني (يظهر في الفاتورة)',
            border: OutlineInputBorder(),
          ),
          onChanged: (value) =>
              state.saveInvoiceSettings(professionalName: value.trim()),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _professionalPhoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'التليفون (يظهر في الفاتورة)',
            border: OutlineInputBorder(),
          ),
          onChanged: (value) =>
              state.saveInvoiceSettings(professionalPhone: value.trim()),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _currencyController,
          decoration: const InputDecoration(
            labelText: 'العملة (رمز فقط — بلا تحويل مبالغ)',
            border: OutlineInputBorder(),
          ),
          onChanged: (value) =>
              state.saveInvoiceSettings(currencySymbol: value.trim()),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'لوجو الفاتورة',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: Ui.isDark(context)
                      ? Colors.white
                      : const Color(0xFF0B1524),
                ),
              ),
              const SizedBox(height: 8),
              if (logoImage != null)
                Center(
                  child: Image.memory(
                    logoImage,
                    width: 96,
                    height: 96,
                  ),
                ),
              if (logoImage != null) const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickLogo,
                      icon: const Icon(Icons.upload),
                      label: Text(
                          logoImage == null ? 'رفع لوجو خاص' : 'تغيير اللوجو'),
                    ),
                  ),
                  if (logoImage != null) ...<Widget>[
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          state.saveInvoiceSettings(clearLogo: true);
                          setState(() {});
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('حذف اللوجو'),
                      ),
                    ),
                  ],
                ],
              ),
              SwitchListTile(
                title: const Text('إظهار اللوجو أعلى الفاتورة'),
                value: state.showLogoOnInvoice,
                contentPadding: EdgeInsets.zero,
                onChanged: (value) =>
                    state.saveInvoiceSettings(showLogoOnInvoice: value),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const SectionHeading(title: 'التحديثات'),
        const SizedBox(height: 10),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'الإصدار الحالي: $appVersion+$appBuildNumber',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: Ui.isDark(context)
                      ? Colors.white
                      : const Color(0xFF0B1524),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _checkingUpdate ? null : _checkUpdate,
                  icon: const Icon(Icons.system_update),
                  label: Text(_checkingUpdate ? 'جارٍ الفحص…' : 'فحص التحديثات'),
                ),
              ),
              if (_updateStatus.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  _updateStatus,
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 12.5),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'ملاحظة: التطبيق شغال من المتصفح (وتقدر تثبّته على شاشة الموبايل من قائمة المتصفح)، والنسخة الحية واحدة للجميع؛ '
                'لا يوجد رجوع لإصدار سابق من داخل التطبيق.',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11.5,
                  height: 1.5,
                  color: Ui.muted(context),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const SectionHeading(title: 'عن التطبيق'),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Column(
            children: <Widget>[
              _dataRow(
                icon: Icons.info_outline,
                tone: TileTone.blue,
                title: 'كهرباء المباني: من الصفر للاحتراف',
                subtitle:
                    'الإصدار $appVersion+$appBuildNumber · موسوعة تعليمية تعمل دون إنترنت',
                divider: false,
                onTap: () {},
              ),
              _dataRow(
                icon: Icons.person_outline,
                tone: TileTone.blue,
                title: 'صاحب التطبيق: محمود',
                subtitle: 'موسوعة الكهرباء للمباني',
                onTap: () {},
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          color: AppColors.warningBg(context),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(Icons.warning, color: Colors.orange),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'إخلاء مسؤولية',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'التطبيق تعليمي، والتنفيذ الفعلي مسؤولية الفني والمهندس، '
                      'وأعمال الكهرباء خطر على الحياة. كل نتيجة حاسبة استرشادية، '
                      'وكل سعر بتاريخه ومكتوب عليه «استرشادي».',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        height: 1.6,
                        color: Ui.muted(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Center(
          child: Text(
            '© محمود — كهرباء المباني',
            style: TextStyle(fontFamily: 'Cairo', fontSize: 12),
          ),
        ),
      ],
    );
  }
}

/// حوار لزق نص JSON. الكنترولر مملوك للـ State بتاع الحوار ويتكنسل
/// في dispose بتاعه — مش بعد await showDialog (كان بيقع أثناء
/// أنيميشن الخروج).
class _PasteJsonDialog extends StatefulWidget {
  const _PasteJsonDialog();

  @override
  State<_PasteJsonDialog> createState() => _PasteJsonDialogState();
}

class _PasteJsonDialogState extends State<_PasteJsonDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('استيراد التقدم'),
      content: TextField(
        controller: _controller,
        maxLines: 6,
        decoration: const InputDecoration(
          labelText: 'نص التقدم',
          border: OutlineInputBorder(),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('دمج'),
        ),
      ],
    );
  }
}
