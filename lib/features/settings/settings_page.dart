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
import '../../core/app_version.dart';
import '../../core/backup.dart';
import '../../core/web_file.dart';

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

  /// بطاقة اختيار التأريض في خطط الشغل: المختارة بلون primary ونص
  /// أبيض، والضغط يحفظ الاختيار ويحدّث البطاقات فوراً.
  Widget _earthingOptionCard({
    required bool value,
    required String title,
    required String desc,
  }) {
    final selected = widget.state.withEarthing == value;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return Card(
      color: selected ? AppColors.primary : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          widget.state.setWithEarthing(value);
          setState(() {});
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: selected ? onPrimary : null,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                desc,
                style: TextStyle(color: selected ? onPrimary : null),
              ),
            ],
          ),
        ),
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('استعادة نسخة احتياطية؟'),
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
                '• ${parsed.clients.length} عميل، ${parsed.jobs.length} شغلانة، '
                '${parsed.payments.length} دفعة\n'
                '• ${parsed.invoices.length} فاتورة، '
                '${parsed.materials.length} كشف خامات\n'
                '• حاسب الغرف: ${parsed.calcRooms.length} غرفة، '
                '${parsed.calcItems.length} بند\n'
                '• التقدم والعلامات والإعدادات ستُستبدل أيضاً',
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
            child: const Text('استعادة'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    state.restoreFullBackup(parsed);
    // زامِن حقول النص مع القيم المستعادة (وإلا تفضل شايفة القديم).
    _syncControllersFromState();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تمت الاستعادة: ${parsed.clients.length} عميل، '
          '${parsed.invoices.length} فاتورة، '
          '${parsed.payments.length} دفعة — كل البيانات رجعت',
        ),
      ),
    );
    setState(() {});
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: <Widget>[
        const Text('المظهر',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: const <ButtonSegment<String>>[
            ButtonSegment<String>(
              value: 'auto',
              icon: Icon(Icons.brightness_auto),
              label: Text('تلقائي'),
            ),
            ButtonSegment<String>(
              value: 'light',
              icon: Icon(Icons.light_mode),
              label: Text('فاتح'),
            ),
            ButtonSegment<String>(
              value: 'dark',
              icon: Icon(Icons.dark_mode),
              label: Text('ليلي'),
            ),
          ],
          selected: <String>{state.themePreference},
          onSelectionChanged: (selection) =>
              state.setThemePreference(selection.first),
        ),
        const SizedBox(height: 4),
        const Text(
          'التلقائي يتبع وضع النظام. وزر القمر/الشمس في الشريط العلوي يبدّل بين الفاتح والليلي بسرعة.',
        ),
        ListTile(
          title: const Text('حجم الخط'),
          subtitle: Slider(
            value: state.fontScale,
            min: 0.85,
            max: 1.4,
            divisions: 11,
            label: '${(state.fontScale * 100).toInt()}%',
            onChanged: state.setFontScale,
          ),
        ),
        SwitchListTile(
          title: const Text('أرقام عربية هندية (١٢٣)'),
          subtitle: const Text('الافتراضي: أرقام لاتينية (123)'),
          value: state.arabicDigits,
          onChanged: state.setArabicDigits,
        ),
        const Divider(),
        const Text('التأريض في خطط الشغل',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        // اختيار التأريض: يحدد هل خطط التأسيس والخامات والحاسبات
        // والقوائم تشمل التأريض أم لا (الـ RCD حماية إضافية فقط
        // وليس بديلاً عن الأرضي في كل الأحوال).
        _earthingOptionCard(
          value: true,
          title: 'بتوصيل أرضي',
          desc: 'المعيار الآمن — تأريض لكل الدوائر',
        ),
        const SizedBox(height: 8),
        _earthingOptionCard(
          value: false,
          title: 'من غير أرضي',
          desc:
              'الخطة والخامات من غير تأريض — الـ RCD حماية إضافية فقط وليس بديلاً عن الأرضي',
        ),
        const Divider(),
        const Text('البيانات',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ListTile(
          leading: const Icon(Icons.backup),
          // IgnorePointer حول النص: النقر على نص عربي داخل صف قابل
          // للنقر قد يبتلعه عطل hit-test محرك الويب (مثل زر «التالي»)،
          // فالنص لا يستقبل الضغطة والصف نفسه يستقبلها عبر InkWell.
          title: const IgnorePointer(
              child: Text('حفظ نسخة احتياطية كاملة')),
          subtitle: IgnorePointer(
            child: Text(
              'ينزّل ملفاً واحداً فيه كل شيء — العملاء والفواتير '
              'والحاسب والإعدادات والتقدم'
              '${state.accountsBackupAt == null ? '' : ' — آخر نسخة: ${state.accountsBackupAt!.substring(0, 10)}'}',
            ),
          ),
          onTap: _exportFullBackup,
        ),
        ListTile(
          leading: const Icon(Icons.restore),
          title: const IgnorePointer(child: Text('استعادة من ملف')),
          subtitle: const IgnorePointer(
            child: Text(
                'يرجّع كل شيء من ملف نسخة احتياطية — يستبدل البيانات '
                'الحالية بعد تأكيدك، والملف الغلط لا يغيّر شيئاً'),
          ),
          onTap: _importFullBackup,
        ),
        ListTile(
          leading: const Icon(Icons.backup_outlined),
          title: const IgnorePointer(
              child: Text('نسخ احتياطي (تصدير التقدم)')),
          subtitle: const IgnorePointer(
              child: Text('ينسخ التقدم والعلامات كـ JSON')),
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
        ListTile(
          leading: const Icon(Icons.delete_forever, color: Colors.red),
          title: const IgnorePointer(child: Text('مسح التقدم')),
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
        const Divider(),
        const Text('بيانات الفاتورة',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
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
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text('لوجو الفاتورة',
                    style: TextStyle(fontWeight: FontWeight.bold)),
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
                  onChanged: (value) => state.saveInvoiceSettings(
                      showLogoOnInvoice: value),
                ),
              ],
            ),
          ),
        ),
        const Divider(),
        const Text('التحديثات',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'الإصدار الحالي: $appVersion+$appBuildNumber',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _checkingUpdate ? null : _checkUpdate,
                    icon: const Icon(Icons.system_update),
                    label: Text(_checkingUpdate
                        ? 'جارٍ الفحص…'
                        : 'فحص التحديثات'),
                  ),
                ),
                if (_updateStatus.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(_updateStatus),
                ],
                const SizedBox(height: 8),
                const Text(
                  'ملاحظة: التطبيق يعمل كصفحة ويب (PWA) والنسخة الحية واحدة للجميع؛ '
                  'لا يوجد رجوع لإصدار سابق من داخل التطبيق.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
        const Divider(),
        const Text('عن التطبيق',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const ListTile(
          leading: Icon(Icons.info),
          title: Text('كهرباء المباني: من الصفر للاحتراف'),
          subtitle: Text(
              'الإصدار $appVersion+$appBuildNumber • موسوعة تعليمية تعمل دون إنترنت'),
        ),
        const ListTile(
          leading: Icon(Icons.person),
          title: Text('صاحب التطبيق: محمود'),
        ),
        Card(
          color: AppColors.warningBg(context),
          child: const ListTile(
            leading: Icon(Icons.warning, color: Colors.orange),
            title: Text('إخلاء مسؤولية'),
            subtitle: Text(
              'التطبيق تعليمي، والتنفيذ الفعلي مسؤولية الفني والمهندس، وأعمال الكهرباء خطر على الحياة. كل نتيجة حاسبة استرشادية، وكل سعر بتاريخه ومكتوب عليه "استرشادي".',
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Center(
          child: Text(
            '© محمود — كهرباء المباني',
            style: TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }
}
