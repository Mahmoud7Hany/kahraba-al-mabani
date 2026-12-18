// ══ references_page.dart — المراجع ══
// بيعمل إيه: مراجع سريعة للكهربائي: جداول ومقاطع وألوان وروابط لأدوات الميدان، في مكان واحد.
// أهم اللي جواه: ReferencesPage و_ReferencesPageState.
// تعدّل إيه فين: أي مرجع أو جدول أو ترتيب: من هنا؛ بعض الجداول جاية من core/field_kit.dart.
// بيعتمد على: content.dart وfield_kit.dart وfield_page.

// references_page.dart — المراجع السريعة (تبويب المراجع)
// تعديل 18/12/2026 (تنظيم القوائم): الصفحة كانت 6 أقسام ورا بعض في
// سكرول واحد طويل، والمسرد في آخرها، و«عدة وسلامة وأعطال» كانت في
// تبويب الأدوات. دلوقتي: فهرس شرائح فوق بينقلك للقسم على طول،
// وقسم «الميدان» (عدة وسلامة وأعطال) بقى هنا، والمسرد له مدخل من
// الفهرس بدل ما تنزل لآخر الصفحة.
// ألوان الأسلاك، منحنيات MCB، جداول الأمبيرية، درجات IP و IK،
// أرقام الطوارئ الصحيحة، ومسرد المصطلحات عربي إنجليزي.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../data/content.dart';
import '../../app/ui.dart';
import '../field/field_page.dart';

/// صفحة المراجع السريعة.
/// [embedded] = true عندما تكون تبويباً داخل الـ Shell (بلا Scaffold
/// أو AppBar خاصين بها) — false عند فتحها كصفحة مستقلة.
/// مسرد المصطلحات — عام عشان البحث الموحد يفتش فيه من غير تكرار.
const List<(String, String)> kGlossaryTerms = <(String, String)>[
    ('قاطع', 'Circuit Breaker (MCB)'),
    ('قاطع تفاضلي', 'RCD / RCCB'),
    ('أرضي', 'Earth / Ground'),
    ('تأريض', 'Earthing'),
    ('فاز', 'Phase (Live)'),
    ('نيوترال', 'Neutral'),
    ('هبوط جهد', 'Voltage Drop'),
    ('معامل القدرة', 'Power Factor'),
    ('لوحة توزيع', 'Distribution Board'),
    ('كابل', 'Cable'),
    ('ماسورة', 'Conduit'),
    ('إنفرتر', 'Inverter'),
    ('بطارية', 'Battery'),
    ('مولد', 'Generator'),
    ('أمبير', 'Ampere'),
    ('فولت', 'Volt'),
    ('واط', 'Watt'),
    ('لومن', 'Lumen'),
    ('لوكس', 'Lux'),
    ('بريزة', 'Socket / Outlet'),
    ('بارة', 'Busbar — شريط نحاس بتتجمع عليه الأسلاك'),
];

class ReferencesPage extends StatefulWidget {
  const ReferencesPage({
    super.key,
    this.embedded = false,
    this.state,
    this.initialSection,
    this.initialGlossaryTerm,
  });
  final bool embedded;
  final AppState? state;

  /// قسم يُفتح عليه الصفحة مباشرة (من البحث الموحد).
  final String? initialSection;

  /// مصطلح مسرد يُفتح عليه البحث مباشرة (من نتيجة البحث الموحد)
  /// — 19/12/2026 (عيب 12): قبل كده كان بيفتح قسم «الميدان» والمصطلح
  /// نفسه مايبانش.
  final String? initialGlossaryTerm;

  @override
  State<ReferencesPage> createState() => _ReferencesPageState();
}

class _ReferencesPageState extends State<ReferencesPage> {
  Map<String, dynamic>? _refs;
  late String _glossaryQuery = widget.initialGlossaryTerm ?? '';
  final ScrollController _scroll = ScrollController();
  final Map<String, GlobalKey> _sectionKeys = <String, GlobalKey>{};
  String _activeSection = 'field';

  static const List<(String, String)> _sections = <(String, String)>[
    ('field', 'الميدان'),
    ('emergency', 'الطوارئ'),
    ('wires', 'الأسلاك'),
    ('breakers', 'القواطع'),
    ('ampacity', 'الأمبيرية'),
    ('glossary', 'المسرد'),
  ];

  GlobalKey _keyFor(String id) =>
      _sectionKeys.putIfAbsent(id, () => GlobalKey());

  void _jumpTo(String id) {
    setState(() => _activeSection = id);
    final ctx = _keyFor(id).currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        alignment: 0.02,
      );
    }
  }

  @override
  void initState() {
    super.initState();
    final wanted = widget.initialSection;
    if (wanted != null && _sections.any((s) => s.$1 == wanted)) {
      _activeSection = wanted;
    }
    ContentService.instance.loadQuickReferences().then((data) {
      if (!mounted) return;
      setState(() => _refs = data);
      if (wanted != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _jumpTo(wanted);
        });
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// مسرد المصطلحات عربي إنجليزي.
  static const List<(String, String)> glossary = kGlossaryTerms;

  @override
  Widget build(BuildContext context) {
    final refs = _refs;
    final body = refs == null
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: <Widget>[
              // فهرس بينقلك للقسم على طول بدل سكرول طويل.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _sections
                      .map((s) => Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: FilterPill(
                              label: s.$2,
                              selected: _activeSection == s.$1,
                              onTap: () => _jumpTo(s.$1),
                            ),
                          ))
                      .toList(),
                ),
              ),
              const SizedBox(height: 18),

              // ---------- الميدان ----------
              _sectionTitle(context, 'field', 'الميدان', 'عدة وسلامة وأعطال'),
              const SizedBox(height: 8),
              if (widget.state != null)
                AppCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FieldPage(state: widget.state!),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      const IconTile(
                        icon: Icons.build_circle,
                        tone: TileTone.green,
                        size: 44,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'عدة وسلامة وأعطال',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: Ui.isDark(context)
                                    ? Colors.white
                                    : const Color(0xFF0B1524),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'قائمة العدة، قواعد السلامة، ودليل الأعطال',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 11.5,
                                color: Ui.muted(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      const TrailingChevron(size: 14),
                    ],
                  ),
                ),

              // ---------- أرقام الطوارئ ----------
              _sectionTitle(context, 'emergency', 'أرقام الطوارئ',
                  'الأرقام الرسمية في مصر'),
              const SizedBox(height: 8),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: Column(
                  children: <Widget>[
                    for (var i = 0;
                        i < (refs['emergencyNumbers'] as List).length;
                        i++)
                      _emergencyRow(
                        context,
                        refs['emergencyNumbers'] as List,
                        i,
                      ),
                  ],
                ),
              ),
              if (refs['verification'] != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  (refs['verification'] as Map)['note'] as String? ?? '',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11.5,
                    height: 1.6,
                    color: Ui.muted(context),
                  ),
                ),
              ],

              // ---------- ألوان الأسلاك ----------
              _sectionTitle(context, 'wires', 'ألوان الأسلاك',
                  'النظام المصري الموحد'),
              const SizedBox(height: 8),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: Column(
                  children: <Widget>[
                    for (var i = 0;
                        i < (refs['wireColors'] as List).length;
                        i++)
                      _wireRow(context, refs['wireColors'] as List, i),
                  ],
                ),
              ),

              // ---------- القواطع ----------
              _sectionTitle(context, 'breakers', 'منحنيات القاطع (MCB)',
                  'أي منحنى تستخدم في إيه'),
              const SizedBox(height: 8),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: Column(
                  children: <Widget>[
                    for (var i = 0;
                        i < (refs['mcbCurves'] as List).length;
                        i++)
                      _curveRow(context, refs['mcbCurves'] as List, i),
                  ],
                ),
              ),

              // ---------- الأمبيرية ----------
              _sectionTitle(context, 'ampacity', 'الأمبيرية والمقاطع',
                  'جدول استرشادي'),
              const SizedBox(height: 8),
              AppCard(
                child: Text(
                  '1.5 مم² ← 16 أمبير · 2.5 مم² ← 21 أمبير · 4 مم² ← 28 أمبير · 6 مم² ← 36 أمبير · 10 مم² ← 50 أمبير · 16 مم² ← 66 أمبير · 25 مم² ← 88 أمبير · 35 مم² ← 110 أمبير',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12.5,
                    height: 1.9,
                    color: Ui.isDark(context)
                        ? const Color(0xFFD7DEE8)
                        : const Color(0xFF1F2937),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              AppCard(
                child: Text(
                  'درجات الحماية:\nIP44 مقاوم لرذاذ الماء — IP55 مقاوم لنفث الماء — IP65 مقاوم للغبار ونفث الماء — IP67 غمر مؤقت. IK08 مقاومة صدمات 5 جول — IK10 مقاومة صدمات 20 جول.',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12.5,
                    height: 1.9,
                    color: Ui.isDark(context)
                        ? const Color(0xFFD7DEE8)
                        : const Color(0xFF1F2937),
                  ),
                ),
              ),
              if ((refs['safetyNote'] as String? ?? '').isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.dangerBg(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(Icons.warning_amber_rounded,
                          size: 18, color: AppColors.danger),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          refs['safetyNote'] as String,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11.5,
                            height: 1.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // ---------- المسرد ----------
              _sectionTitle(context, 'glossary', 'مسرد المصطلحات',
                  'عربي — إنجليزي'),
              const SizedBox(height: 8),
              SearchBox(
                hint: 'ابحث في ${glossary.length} مصطلح…',
                onChanged: (value) => setState(() => _glossaryQuery = value),
              ),
              const SizedBox(height: 8),
              ...glossary
                  .where((g) =>
                      _glossaryQuery.isEmpty ||
                      g.$1.contains(_glossaryQuery) ||
                      g.$2.toLowerCase().contains(_glossaryQuery.toLowerCase()))
                  .map((g) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: AppCard(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  g.$1,
                                  style: TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Ui.isDark(context)
                                        ? Colors.white
                                        : const Color(0xFF0B1524),
                                  ),
                                ),
                              ),
                              Text(
                                g.$2,
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 12,
                                  color: Ui.muted(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )),
            ],
          );
    if (widget.embedded) return body;
    return Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'مراجع سريعة'),
      body: body,
    );
  }

  Widget _sectionTitle(
      BuildContext context, String id, String title, String subtitle) {
    return Row(
      key: _keyFor(id),
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Ui.isDark(context)
                  ? Colors.white
                  : const Color(0xFF0B1524),
            ),
          ),
        ),
        Text(
          subtitle,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 11.5,
            color: Ui.muted(context),
          ),
        ),
      ],
    );
  }

  Widget _emergencyRow(BuildContext context, List items, int i) {
    final item = items[i] as Map<String, dynamic>;
    final isElectric = item['number'] == '121';
    final isAmbulance = item['number'] == '123';
    final tone = isAmbulance
        ? TileTone.red
        : isElectric
            ? TileTone.blue
            : TileTone.amber;
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: <Widget>[
              Container(
                width: 48,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tone == TileTone.red
                      ? (Ui.isDark(context)
                          ? const Color(0xFF3A1A1A)
                          : const Color(0xFFFDE8E8))
                      : tone == TileTone.blue
                          ? (Ui.isDark(context)
                              ? const Color(0xFF1B2A44)
                              : const Color(0xFFE8EEFA))
                          : (Ui.isDark(context)
                              ? const Color(0xFF33280D)
                              : const Color(0xFFFDF0D8)),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  item['number'] as String,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: tone == TileTone.red
                        ? (Ui.isDark(context)
                            ? const Color(0xFFF08A8A)
                            : AppColors.danger)
                        : tone == TileTone.blue
                            ? (Ui.isDark(context)
                                ? const Color(0xFF7FB0FF)
                                : AppColors.primary)
                            : (Ui.isDark(context)
                                ? const Color(0xFFFFC94D)
                                : const Color(0xFFC8860D)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item['service'] as String,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Ui.isDark(context)
                            ? Colors.white
                            : const Color(0xFF0B1524),
                      ),
                    ),
                    if ((item['when'] as String? ?? '').isNotEmpty)
                      Text(
                        item['when'] as String,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11.5,
                          height: 1.45,
                          color: Ui.muted(context),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (i != items.length - 1) Divider(height: 1, color: Ui.line(context)),
      ],
    );
  }

  Widget _wireRow(BuildContext context, List items, int i) {
    final item = items[i] as Map<String, dynamic>;
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            children: <Widget>[
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: Color(int.parse((item['colorHex'] as String)
                      .replaceFirst('#', '0xFF'))),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: Ui.line(context)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item['wire'] as String,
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
                item['color'] as String,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11.5,
                  color: Ui.muted(context),
                ),
              ),
            ],
          ),
        ),
        if (i != items.length - 1) Divider(height: 1, color: Ui.line(context)),
      ],
    );
  }

  Widget _curveRow(BuildContext context, List items, int i) {
    final item = items[i] as Map<String, dynamic>;
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Ui.isDark(context)
                      ? const Color(0xFF33280D)
                      : const Color(0xFFFDF0D8),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  item['curve'] as String,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: Ui.isDark(context)
                        ? const Color(0xFFFFC94D)
                        : const Color(0xFFC8860D),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item['use'] as String,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    height: 1.45,
                    color: Ui.isDark(context)
                        ? Colors.white
                        : const Color(0xFF0B1524),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (i != items.length - 1) Divider(height: 1, color: Ui.line(context)),
      ],
    );
  }
}
