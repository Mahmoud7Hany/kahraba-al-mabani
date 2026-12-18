// ══ search_page.dart — البحث الموحد ══
// بيعمل إيه: بحث واحد في كل حاجة: الفصول والمجلدات والعملاء والشغلانات والفواتير والحاسبات والمراجع، مع نتائج مجمّعة بالعدد الصحيح.
// أهم اللي جواه: _Hit وSearchPage و_SearchPageState.
// تعدّل إيه فين: أنواع النتائج أو ترتيبها: من هنا؛ التطبيع في normalize.dart وصيغة العدد في counts.dart؛ أي مصدر جديد للبحث يتضاف في دوال البحث هنا.
// بيعتمد على: content.dart وnormalize.dart وcounts.dart، وكل الشاشات اللي بيتنقل لها من نتيجة.

// search_page.dart — البحث الموحد (المرحلة 6: تنظيم القوائم 18/12/2026)
// قبل كده البحث كان بيدوّر في فصول الموسوعة بس، وأي حاجة تانية (حاسبة،
// مرجع، عميل، فاتورة، شغلانة) كان لازم تفتح تبويبها وتدوّر فيها لوحدك.
// دلوقتي بحث واحد من الشريط العلوي بيلاقي كل الأنواع، بنتائج مجمّعة تحت
// عنوان كل نوع، وفلاتر نطاق فوق النتايج، والحاجات اللي اتشالت من
// الرئيسية (الأدوات) ليها مداخل بتوصّلها لمكانها الجديد.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../core/calculator.dart';
import '../../core/calculators.dart';
import '../../core/counts.dart';
import '../../core/normalize.dart';
import '../../data/content.dart';
import '../billing/client_detail_page.dart';
import '../billing/invoices_page.dart';
import '../calculators/calculators_page.dart';
import '../jobs/jobs_page.dart';
import '../library/my_library_page.dart';
import '../references/references_page.dart';
import '../work/work_page.dart';

/// نتيجة واحدة في البحث الموحد.
class _Hit {
  const _Hit(
    this.group,
    this.title,
    this.subtitle,
    this.icon,
    this.tone,
    this.onTap,
  );
  final String group;
  final String title;
  final String subtitle;
  final IconData icon;
  final TileTone tone;
  final VoidCallback onTap;
}

/// صفحة البحث الموحد — تُفتح من أيقونة البحث في الشريط العلوي.
class SearchPage extends StatefulWidget {
  const SearchPage({
    super.key,
    required this.state,
    required this.onOpenChapter,
  });
  final AppState state;
  final void Function(ChapterRef ref, String volumeId) onOpenChapter;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  static const List<(String, String)> _groups = <(String, String)>[
    ('jumps', 'أماكن سريعة'),
    ('library', 'الموسوعة'),
    ('calc', 'الحاسبات'),
    ('refs', 'المراجع'),
    ('jobs', 'الشغل'),
    ('clients', 'العملاء'),
    ('invoices', 'الفواتير'),
  ];

  static const List<(String, String)> _scopes = <(String, String)>[
    ('all', 'الكل'),
    ('library', 'الموسوعة'),
    ('calc', 'الحاسبات'),
    ('refs', 'المراجع'),
    ('jobs', 'الشغل'),
    ('clients', 'العملاء'),
    ('invoices', 'الفواتير'),
  ];

  static const List<String> _suggestions = <String>[
    'تأريض',
    'قاطع',
    'هبوط جهد',
    'مقايسة',
    'فاتورة',
    'عميل',
  ];

  final TextEditingController _controller = TextEditingController();
  String _query = '';
  String _scope = 'all';
  List<Volume> _volumes = <Volume>[];
  Map<String, dynamic>? _refs;
  final Map<String, String> _chapterText = <String, String>{};
  final List<String> _recent = <String>[];

  @override
  void initState() {
    super.initState();
    ContentService.instance.loadVolumes().then((v) async {
      if (!mounted) return;
      setState(() => _volumes = v);
      for (final volume in v) {
        for (final chapter in volume.chapters) {
          final full =
              await ContentService.instance.loadChapter(chapter, volume.id);
          _chapterText[chapter.id] = '${chapter.title} ${full.searchText}';
        }
      }
      if (mounted) setState(() {});
    });
    ContentService.instance.loadQuickReferences().then((data) {
      if (mounted) setState(() => _refs = data);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _push(Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  /// صفحة مصطلح مسرد مستقلة (19/12/2026 — عيب 12): شريط واحد بس،
  /// والمصطلح نفسه هو أول حاجة على الشاشة — مش صفحة المراجع العامة.
  void _openGlossaryTerm(String arabic, String english) {
    final matches = kGlossaryTerms
        .where((g) => g.$1 == arabic || g.$2 == english)
        .toList();
    _push(Scaffold(
      appBar: BrandAppBar(showBack: true, title: 'المصطلح · $arabic'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: <Widget>[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  arabic,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Ui.isDark(context)
                        ? Colors.white
                        : const Color(0xFF0B1524),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  english,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.amber,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'من مسرد المصطلحات (عربي — إنجليزي).',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    color: Ui.muted(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const SectionHeading(title: 'مصطلحات قريبة'),
          const SizedBox(height: 8),
          ...matches.map((g) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: <Widget>[
                      const IconTile(
                          icon: Icons.translate, tone: TileTone.green, size: 36),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${g.$1} — ${g.$2}',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ),
    ));
  }

  void _openReferences(String section, {String? glossaryTerm}) {
    _push(Scaffold(
      appBar: BrandAppBar(
        showBack: true,
        title: glossaryTerm == null ? 'المراجع' : 'المراجع · $glossaryTerm',
      ),
      body: ReferencesPage(
        state: widget.state,
        initialSection: section,
        initialGlossaryTerm: glossaryTerm,
      ),
    ));
  }

  void _openLibrary(int tab) {
    _push(Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'مكتبتي'),
      body: MyLibraryPage(
        state: widget.state,
        onOpenChapter: widget.onOpenChapter,
        initialTab: tab,
      ),
    ));
  }

  void _openCalculators() {
    _push(Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'الحاسبات'),
      body: CalculatorsPage(state: widget.state),
    ));
  }

  void _openWork() {
    _push(Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'الشغل'),
      body: WorkPage(state: widget.state),
    ));
  }

  /// كل النتايج المطابقة، مرتّبة بالمجموعة.
  List<_Hit> _hits() {
    final q = _query.trim();
    if (q.isEmpty) return <_Hit>[];
    final hits = <_Hit>[];
    bool on(String group) => _scope == 'all' || _scope == group;
    final refs = _refs;

    // ---------- الموسوعة: فصول ----------
    if (on('library')) {
      for (final volume in _volumes) {
        for (final chapter in volume.chapters) {
          if (arabicContains(chapter.title, q) ||
              arabicContains(_chapterText[chapter.id] ?? '', q)) {
            hits.add(_Hit(
              'library',
              chapter.title,
              'فصل · ${volume.title}',
              Icons.menu_book,
              TileTone.blue,
              () => widget.onOpenChapter(chapter, volume.id),
            ));
          }
        }
      }
    }

    // ---------- الحاسبات ----------
    if (on('calc')) {
      for (final def in allCalculators) {
        if (arabicContains(def.title, q) ||
            arabicContains(def.desc, q) ||
            arabicContains(def.category, q) ||
            arabicContains('حاسبة حاسبات', q)) {
          hits.add(_Hit(
            'calc',
            def.title,
            'حاسبة · ${def.category}',
            Icons.calculate_outlined,
            TileTone.blue,
            () => _push(CalculatorScreen(def: def, state: widget.state)),
          ));
        }
      }
    }

    // ---------- المراجع: مسرد + طوارئ + أسلاك + منحنيات + أقسام ----------
    if (on('refs')) {
      for (final term in kGlossaryTerms) {
        if (arabicContains(term.$1, q) ||
            arabicContains(term.$2, q) ||
            arabicContains('مصطلح مسرد', q)) {
          hits.add(_Hit(
            'refs',
            term.$1,
            'مصطلح · ${term.$2}',
            Icons.translate,
            TileTone.green,
            () => _openGlossaryTerm(term.$1, term.$2),
          ));
        }
      }
      if (refs != null) {
        for (final item in (refs['emergencyNumbers'] as List? ?? <dynamic>[])) {
          final map = item as Map;
          final service = map['service'] as String? ?? '';
          final number = map['number'] as String? ?? '';
          if (arabicContains(service, q) || number.contains(q)) {
            hits.add(_Hit(
              'refs',
              service,
              'رقم طوارئ · $number',
              Icons.emergency,
              TileTone.red,
              () => _openReferences('emergency'),
            ));
          }
        }
        for (final item in (refs['wireColors'] as List? ?? <dynamic>[])) {
          final map = item as Map;
          final color = map['color'] as String? ?? '';
          final wire = map['wire'] as String? ?? '';
          if (arabicContains(color, q) || arabicContains(wire, q)) {
            hits.add(_Hit(
              'refs',
              'سلك $color',
              'ألوان الأسلاك · $wire',
              Icons.cable,
              TileTone.amber,
              () => _openReferences('wires'),
            ));
          }
        }
        for (final item in (refs['mcbCurves'] as List? ?? <dynamic>[])) {
          final map = item as Map;
          final curve = map['curve'] as String? ?? '';
          final use = map['use'] as String? ?? '';
          if (arabicContains(use, q) ||
              (q.length == 1 && curve.toLowerCase() == q.toLowerCase())) {
            hits.add(_Hit(
              'refs',
              'منحنى $curve',
              'القواطع · $use',
              Icons.show_chart,
              TileTone.amber,
              () => _openReferences('breakers'),
            ));
          }
        }
      }
      const sectionJumps = <(String, String, String)>[
        ('الميدان', 'field', 'عدة وسلامة وأعطال'),
        ('أرقام الطوارئ', 'emergency', 'مطافئ وإسعاف وشرطة'),
        ('ألوان الأسلاك', 'wires', 'النظام المصري الموحد'),
        ('منحنيات القاطع', 'breakers', 'B و C و D'),
        ('الأمبيرية والمقاطع', 'ampacity', 'جدول المقاطع'),
        ('المسرد', 'glossary', 'مصطلحات عربي — إنجليزي'),
      ];
      for (final section in sectionJumps) {
        if (arabicContains(section.$1, q) || arabicContains(section.$3, q)) {
          hits.add(_Hit(
            'refs',
            section.$1,
            'قسم في المراجع · ${section.$3}',
            Icons.arrow_outward,
            TileTone.green,
            () => _openReferences(section.$2),
          ));
        }
      }
    }

    // ---------- الشغل: شغلانات ----------
    if (on('jobs')) {
      for (final job in widget.state.jobs) {
        if (arabicContains(job.customerName, q) ||
            arabicContains(job.typeTitle, q) ||
            arabicContains(job.notes, q) ||
            arabicContains(job.scope, q) ||
            arabicContains('شغلانة شغل', q)) {
          hits.add(_Hit(
            'jobs',
            job.customerName.isEmpty ? 'شغلانة بدون اسم' : job.customerName,
            'شغلانة · ${job.typeTitle}',
            Icons.work_outline,
            TileTone.blue,
            () => _push(JobsPage(state: widget.state)),
          ));
        }
      }
      for (final job in widget.state.accountJobs) {
        final client = widget.state.accountClients
            .where((c) => c.id == job.clientId)
            .firstOrNull;
        if (arabicContains(job.description, q) ||
            arabicContains(client?.name ?? '', q)) {
          if (client == null) continue;
          hits.add(_Hit(
            'jobs',
            job.description,
            'شغلانة · ${client.name}',
            Icons.handshake_outlined,
            TileTone.blue,
            () => _push(
                ClientDetailPage(state: widget.state, client: client)),
          ));
        }
      }
    }

    // ---------- العملاء ----------
    if (on('clients')) {
      for (final client in widget.state.accountClients) {
        if (arabicContains(client.name, q) ||
            arabicContains(client.phone, q) ||
            arabicContains(client.address, q) ||
            arabicContains('عميل عملاء', q)) {
          hits.add(_Hit(
            'clients',
            client.name,
            client.phone.isEmpty ? 'عميل' : 'عميل · ${client.phone}',
            Icons.person_outline,
            TileTone.green,
            () => _push(
                ClientDetailPage(state: widget.state, client: client)),
          ));
        }
      }
    }

    // ---------- الفواتير ----------
    if (on('invoices')) {
      for (final invoice in widget.state.invoices) {
        final client = widget.state.accountClients
            .where((c) => c.id == invoice.clientId)
            .firstOrNull;
        final clientName = client?.name ?? 'عميل محذوف';
        final total = formatMoney(invoice.total,
            symbol: widget.state.currencySymbol);
        final labels = invoice.lines.map((l) => l.label).join(' ');
        if (arabicContains(clientName, q) ||
            arabicContains(labels, q) ||
            arabicContains(invoice.date, q) ||
            arabicContains('فاتورة فواتير', q) ||
            total.replaceAll(',', '').contains(q.replaceAll(',', ''))) {
          hits.add(_Hit(
            'invoices',
            'فاتورة $clientName',
            '${formatDateIso(invoice.date)} · $total',
            Icons.receipt_long,
            TileTone.amber,
            () => _push(
                InvoiceDetailPage(state: widget.state, invoice: invoice)),
          ));
        }
      }
    }

    // ---------- أماكن سريعة: اللي كان في «الأدوات» ومكانه الجديد ----------
    if (_scope == 'all') {
      final jumps = <(String, String, IconData, VoidCallback)>[
        (
          'عدة وسلامة وأعطال',
          'المراجع › الميدان',
          Icons.build_circle,
          () => _openReferences('field')
        ),
        (
          'ملاحظاتي',
          'الموسوعة › مكتبتي › الملاحظات',
          Icons.edit_note,
          () => _openLibrary(1)
        ),
        (
          'المفضلة',
          'الموسوعة › مكتبتي › المفضلة',
          Icons.bookmark_border,
          () => _openLibrary(0)
        ),
        (
          'تقدّمي',
          'الموسوعة › مكتبتي › التقدّم',
          Icons.insights,
          () => _openLibrary(2)
        ),
        (
          'حاسبة المقايسة',
          'الحاسبات › المقايسة و BOQ',
          Icons.request_quote_outlined,
          _openCalculators
        ),
        (
          'حاسب الغرف',
          'الحاسبات › حاسب الغرف',
          Icons.meeting_room_outlined,
          _openCalculators
        ),
        (
          'حسابات العملاء',
          'الشغل › الحسابات',
          Icons.people_alt_outlined,
          _openWork
        ),
        (
          'بدء شغل جديد',
          'الشغل › شغلي',
          Icons.play_lesson_outlined,
          () => _push(JobsPage(state: widget.state))
        ),
        (
          'الفواتير',
          'الشغل › الفواتير',
          Icons.receipt_outlined,
          () => _push(InvoicesPage(state: widget.state))
        ),
      ];
      for (final jump in jumps) {
        if (arabicContains(jump.$1, q) || arabicContains(jump.$2, q)) {
          hits.add(_Hit('jumps', jump.$1, jump.$2, jump.$3, TileTone.amber,
              jump.$4));
        }
      }
    }

    return hits;
  }

  void _setQuery(String value) {
    setState(() => _query = value);
  }

  void _commitRecent(String value) {
    final q = value.trim();
    if (q.isEmpty) return;
    setState(() {
      _recent.remove(q);
      _recent.insert(0, q);
      if (_recent.length > 5) _recent.removeLast();
    });
  }

  @override
  Widget build(BuildContext context) {
    final hits = _hits();
    final scopeLabel = _scopes
        .firstWhere((s) => s.$1 == _scope, orElse: () => _scopes.first)
        .$2;
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 14),
            decoration: InputDecoration(
              hintText: 'ابحث في كل حاجة: فصل، حاسبة، مرجع، عميل، فاتورة',
              hintStyle: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12.5,
                color: Ui.muted(context),
              ),
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      tooltip: 'مسح',
                      onPressed: () {
                        _controller.clear();
                        _setQuery('');
                      },
                    ),
              filled: true,
              fillColor: Ui.surface(context),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: _setQuery,
            onSubmitted: _commitRecent,
          ),
        ),
        // فلاتر النطاق — تختار النوع بدل ما تدوّر في كل حاجة.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: _scopes
                .map((scope) => Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: FilterPill(
                        label: scope.$2,
                        selected: _scope == scope.$1,
                        onTap: () => setState(() => _scope = scope.$1),
                      ),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _query.trim().isEmpty
              ? _emptyQuery(context)
              : hits.isEmpty
                  ? _noResults(context, scopeLabel)
                  : _results(context, hits),
        ),
      ],
    );
  }

  /// قبل ما تكتب — إرشاد وأمثلة.
  Widget _emptyQuery(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        const SizedBox(height: 8),
        const Center(child: IconTile(icon: Icons.travel_explore, size: 56)),
        const SizedBox(height: 10),
        const Text(
          'ابحث في كل التطبيق',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'فصل من الموسوعة، حاسبة، مرجع، عميل، فاتورة، أو شغلانة — '
          'كله من مكان واحد.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 12.5,
            height: 1.6,
            color: Ui.muted(context),
          ),
        ),
        const SizedBox(height: 18),
        Text('جرّب كلمة من دي',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: Ui.muted(context),
            )),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _suggestions
              .map((q) => FilterPill(
                    label: q,
                    selected: false,
                    onTap: () {
                      _controller.text = q;
                      _controller.selection =
                          TextSelection.collapsed(offset: q.length);
                      _commitRecent(q);
                      _setQuery(q);
                    },
                  ))
              .toList(),
        ),
        if (_recent.isNotEmpty) ...<Widget>[
          const SizedBox(height: 20),
          Text('عمليات بحث سابقة',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: Ui.muted(context),
              )),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _recent
                .map((q) => FilterPill(
                      label: q,
                      selected: false,
                      onTap: () {
                        _controller.text = q;
                        _controller.selection =
                            TextSelection.collapsed(offset: q.length);
                        _setQuery(q);
                      },
                    ))
                .toList(),
          ),
        ],
      ],
    );
  }

  /// مفيش نتائج — خطوة عملية، مش رسالة بس.
  Widget _noResults(BuildContext context, String scopeLabel) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        const SizedBox(height: 8),
        const Center(child: IconTile(icon: Icons.search_off, size: 56)),
        const SizedBox(height: 10),
        Text(
          'مفيش نتائج لـ«${_query.trim()}»'
          '${_scope == 'all' ? '' : ' في $scopeLabel'}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _scope == 'all'
              ? 'جرّب كلمة أقصر، أو شيل التشكيل والهمزات — «أرضي» بتلاقي '
                  '«تأريض»، و«RCD» بتلاقي «قاطع تفاضلي».'
              : 'الكلمة مش موجودة في $scopeLabel. دوّر في كل الأقسام، '
                  'أو جرّب كلمة أقصر.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 12.5,
            height: 1.6,
            color: Ui.muted(context),
          ),
        ),
        if (_scope != 'all') ...<Widget>[
          const SizedBox(height: 14),
          PrimaryButton(
            label: 'ابحث في كل الأقسام',
            icon: Icons.search,
            onPressed: () => setState(() => _scope = 'all'),
          ),
        ],
        const SizedBox(height: 18),
        Text('جرّب كلمة من دي',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: Ui.muted(context),
            )),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _suggestions
              .map((q) => FilterPill(
                    label: q,
                    selected: false,
                    onTap: () {
                      _controller.text = q;
                      _controller.selection =
                          TextSelection.collapsed(offset: q.length);
                      _commitRecent(q);
                      _setQuery(q);
                    },
                  ))
              .toList(),
        ),
      ],
    );
  }

  /// النتايج مجمّعة تحت عنوان كل نوع، والعدد جنب العنوان.
  Widget _results(BuildContext context, List<_Hit> hits) {
    final groups = <String, List<_Hit>>{};
    for (final hit in hits) {
      groups.putIfAbsent(hit.group, () => <_Hit>[]).add(hit);
    }
    final usedGroups =
        _groups.where((g) => (groups[g.$1] ?? <_Hit>[]).isNotEmpty).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            '${resultsPhrase(hits.length)} في '
            '${sectionsPhrase(usedGroups.length)}',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Ui.muted(context),
            ),
          ),
        ),
        for (final group in usedGroups) ...<Widget>[
          _groupHeader(context, group.$2, groups[group.$1]!.length),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: <Widget>[
                for (var i = 0;
                    i < _shown(groups[group.$1]!).length;
                    i++)
                  _hitRow(
                    context,
                    _shown(groups[group.$1]!)[i],
                    divider: i != _shown(groups[group.$1]!).length - 1,
                  ),
                if (groups[group.$1]!.length > 12)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      'فيه ${resultsPhrase(groups[group.$1]!.length - 12)} '
                      'كمان — اكتب كلمة أدق.',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        color: Ui.muted(context),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  List<_Hit> _shown(List<_Hit> hits) =>
      hits.length <= 12 ? hits : hits.sublist(0, 12);

  Widget _groupHeader(BuildContext context, String label, int count) {
    return Row(
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Ui.isDark(context)
                ? Colors.white
                : const Color(0xFF0B1524),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
          decoration: BoxDecoration(
            color: AppColors.amber.withOpacity(0.18),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            _num(count),
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFFB07A00),
            ),
          ),
        ),
      ],
    );
  }

  Widget _hitRow(BuildContext context, _Hit hit, {required bool divider}) {
    return Column(
      children: <Widget>[
        InkWell(
          onTap: hit.onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: <Widget>[
                IconTile(icon: hit.icon, tone: hit.tone, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _highlighted(context, hit.title),
                      const SizedBox(height: 2),
                      Text(
                        hit.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                const TrailingChevron(size: 13),
              ],
            ),
          ),
        ),
        if (divider) Divider(height: 1, color: Ui.line(context)),
      ],
    );
  }

  /// تظليل الكلمة في العنوان (بعد التطبيع، ومع التشكيل في الأصل).
  Widget _highlighted(BuildContext context, String title) {
    final style = TextStyle(
      fontFamily: 'Cairo',
      fontSize: 13.5,
      fontWeight: FontWeight.w800,
      color: Ui.isDark(context) ? Colors.white : const Color(0xFF0B1524),
    );
    final q = normalizeArabic(_query).trim();
    final normalized = normalizeArabic(title);
    final start = q.isEmpty ? -1 : normalized.indexOf(q);
    if (start < 0) return Text(title, style: style);
    // موضع الكلمة في النص الأصلي: التشكيل بيتشال في التطبيع، فبنعدّ
    // الحروف الأصلية اللي بتفضل بعد الحذف.
    final original = _originalRange(title, start, q.length);
    if (original == null) return Text(title, style: style);
    return RichText(
      text: TextSpan(
        style: style,
        children: <TextSpan>[
          TextSpan(text: title.substring(0, original.$1)),
          TextSpan(
            text: title.substring(original.$1, original.$2),
            style: _highlightStyle(context, style.color),
          ),
          TextSpan(text: title.substring(original.$2)),
        ],
      ),
    );
  }

  /// شكل الكلمة المطلوبة: 0 = نص كهرماني، 1 = خلفية كهرمانية خفيفة.
  static const int _highlightVariant = 0;

  TextStyle _highlightStyle(BuildContext context, Color? base) {
    if (_highlightVariant == 1) {
      return TextStyle(
        backgroundColor: AppColors.amber.withOpacity(0.22),
        color: base,
        fontWeight: FontWeight.w900,
      );
    }
    return TextStyle(
      color: Ui.isDark(context)
          ? const Color(0xFFFFC94D)
          : const Color(0xFFB07A00),
      fontWeight: FontWeight.w900,
    );
  }

  /// تحويل مدى في النص المطبَّع إلى مدى في النص الأصلي.
  (int, int)? _originalRange(String text, int start, int length) {
    final index = <int>[];
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (RegExp('[ً-ٕٓ-ٰٟـ]').hasMatch(ch)) continue;
      index.add(i);
    }
    if (start + length > index.length) return null;
    return (index[start], index[start + length - 1] + 1);
  }

  String _num(int value) => groupDigits(value.toDouble());
}
