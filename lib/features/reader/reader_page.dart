// ══ reader_page.dart — قارئ الفصل ══
// بيعمل إيه: يعرض الفصل بلوكاته (نص/قائمة/جدول/رسمة/ملاحظة)، مع السابق والتالي وملاحظات الفصل.
// أهم اللي جواه: ReaderPage و_ReaderPageState و_PrevNextRow.
// تعدّل إيه فين: شكل عرض البلوكات أو أزرار التنقل: من هنا؛ نص الفصل في assets/content؛ الملاحظات في app_state.
// بيعتمد على: content.dart وapp_state وquiz_page.

// reader_page.dart — قارئ الفصول
// يعرض كل أنواع البلوكات: فقرة، عنوان، جدول، صورة، تنبيه، شارة أرضي،
// قائمة مراجعة، اختبار. مع تقدم القراءة، وتكبير الخط، والوضع الليلي،
// والعلامة المرجعية، والملاحظات، والتنقل بين الفصول.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/progress.dart';
import '../../data/content.dart';
import '../quiz/quiz_page.dart';
import '../../app/ui.dart';
import '../../core/counts.dart';

/// صفحة قراءة فصل كامل.
class ReaderPage extends StatefulWidget {
  const ReaderPage({
    super.key,
    required this.ref,
    required this.volumeId,
    required this.state,
    required this.onOpenChapter,
  });
  final ChapterRef ref;
  final String volumeId;
  final AppState state;
  final void Function(ChapterRef ref, String volumeId) onOpenChapter;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  Chapter? _chapter;
  bool _loading = true;
  double _scrollProgress = 0;
  /// موضع لسه مستني يترجع: بنحاول في أول إطار وبعدين مع كل تغيّر في
  /// المقاييس — أحياناً المحتوى لسه ما اتخطّطش فـmaxScrollExtent = 0
  /// في أول إطار، والقفزة بتضيع (19/12/2026).
  double? _pendingRestore;
  final ScrollController _scrollController = ScrollController();
  List<ChapterRef> _siblings = <ChapterRef>[];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      final max = _scrollController.position.maxScrollExtent;
      if (max > 0) {
        // تعديل 19/12/2026 (عيب 10): بنحفظ الإزاحة بالبكسل نفسها، لأن
        // النسبة بتتغيّر مع ارتفاع المحتوى فمش بترجّع نفس المكان.
        widget.state.saveChapterScroll(widget.ref.id, _scrollController.offset);
        _recomputeProgress();
      }
    });
    _load();
  }

  Future<void> _load() async {
    final chapter =
        await ContentService.instance.loadChapter(widget.ref, widget.volumeId);
    final volumes = await ContentService.instance.loadVolumes();
    // المجلد ممكن يكون اتغيّر أو اتشال بين نسختين — بدل ما نرمي
    // StateError بنرجع لأول مجلد متاح.
    final volume = volumes.firstWhere(
      (v) => v.id == widget.volumeId,
      orElse: () => volumes.first,
    );
    widget.state.setLastRead(widget.ref.id);
    if (mounted) {
      setState(() {
        _chapter = chapter;
        _siblings = volume.chapters;
        _loading = false;
      });
      // استرجاع موضع الوقوف بعد ما المحتوى يتخطّط (مش قبلها — المقاس
      // مش معروف قبل الرسم).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        final saved = widget.state.scrollFor(widget.ref.id);
        final max = _scrollController.position.maxScrollExtent;
        if (saved > 1) {
          _pendingRestore = saved;
          // المحتوى ساعات لسه بيتخطّط بعد أول إطار — بنحاول كذا مرة
          // لحد ما maxScrollExtent يبقى أكبر من صفر (19/12/2026).
          _retryRestore(0);
        }
        if (saved > 1 && max > 0) {
          _pendingRestore = null;
          _scrollController.jumpTo(saved.clamp(0.0, max));
          // 19/12/2026 (عيب 3أ): بعد القفزة بنعيد حساب النسبة من الموضع
          // الفعلي — قبل كده كانت بتتحسب قبل ما المحتوى يتخطّط كامل
          // فتظهر 7% وبعد لحظة تبقى 12% على نفس المكان.
          if (_scrollController.hasClients) {
            final newMax = _scrollController.position.maxScrollExtent;
            if (newMax > 0) {
              setState(() {
                _scrollProgress =
                    (_scrollController.offset / newMax).clamp(0.0, 1.0);
              });
            }
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _showNoteDialog() {
    final controller =
        TextEditingController(text: widget.state.noteFor(widget.ref.id));
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ملاحظتي على الفصل'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'اكتب ملاحظتك هنا…',
            border: OutlineInputBorder(),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              widget.state.saveNote(widget.ref.id, controller.text);
              Navigator.of(context).pop();
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return Scaffold(
      appBar: BrandAppBar(showBack: true, title: widget.ref.title,
        // تعديل 18/12/2026 (إصلاح عيب): الأزرار بقت مدوّرة 40px بدل
        // IconButton العريض، فاسم الفصل بقى يبان أكتر قبل ما يتقصّر.
        actions: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AppBarRoundButton(
                icon: state.bookmarks.contains(widget.ref.id)
                    ? Icons.bookmark
                    : Icons.bookmark_border,
                tooltip: 'حفظ علامة مرجعية',
                onPressed: () => state.toggleBookmark(widget.ref.id),
              ),
              const SizedBox(width: 6),
              AppBarRoundButton(
                icon: Icons.note_add,
                tooltip: 'إضافة ملاحظة',
                onPressed: _showNoteDialog,
              ),
              const SizedBox(width: 6),
              // زر الوضع الليلي يبدّل الثيم الغامق الكامل للتطبيق كله
              // (ويتحفظ) بدل وضع ليلي محلي كان يخفي النصوص.
              AppBarRoundButton(
                icon: state.darkMode ? Icons.light_mode : Icons.dark_mode,
                tooltip: 'الوضع الليلي',
                onPressed: () => state.setDarkMode(!state.darkMode),
              ),
              const SizedBox(width: 6),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: _scrollProgress,
            color: AppColors.amber,
            backgroundColor: Colors.transparent,
            minHeight: 4,
          ),
        ),),
      // خلفية ونصوص القارئ من الثيم (فاتح/غامق) — لا لون أسود ثابت.
      // 19/12/2026 (عيب 1): بنسمع لتغيّر مقاييس السكرول ونعيد حساب نسبة
      // التقدم منه — النسبة كانت بتتحسب وقت السكرول بس، والمقاييس كانت
      // لسه بتتغيّر بعد استرجاع الموضع، فالشريط يزوغ على نفس المكان.
      body: NotificationListener<ScrollMetricsNotification>(
        onNotification: (notification) {
          _recomputeProgress();
          return false;
        },
        child: SafeArea(
        top: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: <Widget>[
                  // فهرس جانبي مبسط: أقسام الفصل (العناوين)
                  Text(
                    _chapter!.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'مدة القراءة التقديرية: ${minutesPhrase(_chapter!.readingMinutes)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  ..._chapter!.blocks.map((b) => _buildBlock(b)),
                  const SizedBox(height: 24),
                  // أزرار الإنهاء
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            final quizBlock = _chapter!.blocks.firstWhere(
                              (b) => b.type == 'quiz',
                              orElse: () => ContentBlock(<String, dynamic>{}),
                            );
                            if (quizBlock.raw.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'لا يوجد اختبار لهذا الفصل بعد'),
                                ),
                              );
                              return;
                            }
                            final questions =
                                (quizBlock.raw['questions'] as List)
                                    .map((e) => QuizQuestion.fromJson(
                                        e as Map<String, dynamic>))
                                    .toList();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => QuizPage(
                                  title: 'اختبار: ${_chapter!.title}',
                                  questions: questions,
                                  quizId: quizBlock.raw['id'] as String? ??
                                      _chapter!.id,
                                  state: state,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.quiz),
                          label: const Text('ابدأ الاختبار'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // تعديل 18/12/2026 (إصلاح عيب): الزرار بيفضل مسجّل
                      // بعد الإنهاء (علامة صح + «تم إنهاء الفصل») بدل ما
                      // يرجع لحالته الأولى، وقائمة المجلد بتحدّث فوراً.
                      Expanded(
                        child: state.completedChapters
                                .contains(widget.ref.id)
                            ? OutlinedButton.icon(
                                onPressed: null,
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: AppColors.success
                                        .withOpacity(0.6),
                                  ),
                                ),
                                icon: const Icon(Icons.check_circle,
                                    color: AppColors.success),
                                label: const Text('تم إنهاء الفصل'),
                              )
                            : OutlinedButton.icon(
                                onPressed: () {
                                  state.markChapterCompleted(
                                      widget.ref.id);
                                  setState(() {});
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(
                                    const SnackBar(
                                      content:
                                          Text('تم تسجيل الفصل كمكتمل'),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.check_circle),
                                label: const Text('أنهيت الفصل'),
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // التنقل بين الفصول
                  _PrevNextRow(
                    siblings: _siblings,
                    currentId: widget.ref.id,
                    onOpen: (ref) => widget.onOpenChapter(ref, widget.volumeId),
                  ),
                  const SizedBox(height: 16),
                  // تكبير وتصغير الخط
                  // تعديل 18/12/2026 (إصلاح عيب): مسافة أمان تحت الصف
                  // عشان ما يلزقش في آخر الشاشة أو تحت شريط الجيستشر.
                  SizedBox(height: 8 + MediaQuery.of(context).padding.bottom),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      IconButton(
                        icon: const Icon(Icons.text_decrease),
                        onPressed: () =>
                            state.setFontScale(state.fontScale - 0.1),
                        tooltip: 'تصغير الخط',
                      ),
                      Text('حجم الخط ${(state.fontScale * 100).toInt()}%'),
                      IconButton(
                        icon: const Icon(Icons.text_increase),
                        onPressed: () =>
                            state.setFontScale(state.fontScale + 0.1),
                        tooltip: 'تكبير الخط',
                      ),
                    ],
                  ),
                ],
              ),
        ),
      ),
    );
  }

  /// محاولات استرجاع الموضع: كل 120ms لحد 12 محاولة، وبتقف أول ما تنجح.
  void _retryRestore(int attempt) {
    if (!mounted || _pendingRestore == null) return;
    if (attempt > 12) {
      _pendingRestore = null;
      return;
    }
    Future<void>.delayed(const Duration(milliseconds: 120), () {
      if (!mounted || _pendingRestore == null) return;
      _recomputeProgress();
      if (_pendingRestore != null) _retryRestore(attempt + 1);
    });
  }

  /// إعادة حساب نسبة التقدم من offset الحالي و maxScrollExtent الحالي
  /// (نفس المصدر اللي بيحدد الموضع الفعلي). آمنة قبل التخطيط.
  void _recomputeProgress() {
    if (!mounted || !_scrollController.hasClients) return;
    final maxNow = _scrollController.position.maxScrollExtent;
    final pending = _pendingRestore;
    if (pending != null && maxNow > 0) {
      _pendingRestore = null;
      _scrollController.jumpTo(pending.clamp(0.0, maxNow));
      return; // الإشعار الجاي بعد القفزة بيحدّث النسبة
    }
    final value = progressFraction(_scrollController.offset,
        _scrollController.position.maxScrollExtent);
    if ((value - _scrollProgress).abs() > 0.001) {
      setState(() => _scrollProgress = value);
    }
  }

  /// بناء بلوك واحد حسب نوعه.
  Widget _buildBlock(ContentBlock block) {
    final raw = block.raw;
    switch (block.type) {
      case 'heading':
        final level = (raw['level'] as num?)?.toInt() ?? 2;
        return Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Text(
            raw['text'] as String? ?? '',
            style: TextStyle(
              fontSize: (level == 2 ? 20 : 17),
              fontWeight: FontWeight.bold,
              // عنوان كهرماني في الغامق وأزرق في الفاتح — مقروء في الحالتين.
              color: AppColors.primaryText(context),
            ),
          ),
        );
      case 'table':
        final headers = (raw['headers'] as List).map((e) => e.toString()).toList();
        final rows = (raw['rows'] as List)
            .map((r) => (r as List).map((e) => e.toString()).toList())
            .toList();
        return Card(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              // حدود واضحة في الفاتح والغامق.
              border: TableBorder.all(
                color: Theme.of(context).dividerColor,
              ),
              headingRowColor: WidgetStateProperty.all(
                AppColors.infoBg(context),
              ),
              columns: headers
                  .map((h) => DataColumn(
                        label: Text(h,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ))
                  .toList(),
              rows: rows
                  .map((r) => DataRow(
                        cells: r.map((c) => DataCell(Text(c))).toList(),
                      ))
                  .toList(),
            ),
          ),
        );
      case 'image':
        return Card(
          child: Column(
            children: <Widget>[
              Image.asset(
                'assets/images/app-icon.png',
                height: 120,
                errorBuilder: (ctx, err, stack) =>
                    const Icon(Icons.image, size: 64),
              ),
              if (raw['caption'] != null)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(raw['caption'] as String,
                      style: Theme.of(context).textTheme.bodySmall),
                ),
            ],
          ),
        );
      case 'callout':
        final variant = raw['variant'] as String? ?? 'note';
        final color = switch (variant) {
          'danger' => AppColors.danger,
          'tip' => AppColors.success,
          'example' => AppColors.primary,
          'summary' => AppColors.amber,
          _ => AppColors.warning,
        };
        // في الغامق: خلفية داكنة مناسبة ونص فاتح (ألوان مفتّحة).
        final darkBg = switch (variant) {
          'danger' => const Color(0xFF4A1A1A),
          'tip' => const Color(0xFF1B3A1F),
          'example' => const Color(0xFF14273D),
          'summary' => const Color(0xFF3A2A00),
          _ => const Color(0xFF3A2A00),
        };
        final darkText = switch (variant) {
          'danger' => const Color(0xFFEF9A9A),
          'tip' => const Color(0xFFA5D6A7),
          'example' => const Color(0xFF90CAF9),
          'summary' => const Color(0xFFFFB300),
          _ => const Color(0xFFFFCC80),
        };
        final icon = switch (variant) {
          'danger' => Icons.warning,
          'tip' => Icons.lightbulb,
          'example' => Icons.calculate,
          'summary' => Icons.summarize,
          _ => Icons.info,
        };
        final titleColor = AppColors.tintedText(context, color, darkText);
        return Card(
          color: AppColors.calloutBg(
            context,
            color.withOpacity(0.1),
            darkBg,
          ),
          child: ListTile(
            leading: Icon(icon, color: titleColor),
            title: Text(raw['title'] as String? ?? '',
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: titleColor)),
            subtitle: Text(raw['text'] as String? ?? ''),
          ),
        );
      case 'earthBadge':
        // شارة الأرضي: إلزامي (أحمر)، اختياري (كهرماني)، غير موجود (رمادي).
        // قاعدة ثابتة: الأرضي مش بديل، والتفاضلي بيقلل الخطر بس.
        final status = raw['status'] as String? ?? 'mandatory';
        final color = switch (status) {
          'mandatory' => AppColors.danger,
          'optional' => AppColors.amber,
          _ => Colors.grey,
        };
        final label = switch (status) {
          'mandatory' => 'الأرضي: إلزامي',
          'optional' => 'الأرضي: اختياري',
          _ => 'الأرضي: مش موجود',
        };
        final darkBg = status == 'mandatory'
            ? const Color(0xFF4A1A1A)
            : const Color(0xFF3A2A00);
        final darkText = status == 'mandatory'
            ? const Color(0xFFEF9A9A)
            : const Color(0xFFFFB300);
        final badgeColor = AppColors.tintedText(context, color, darkText);
        return Card(
          color: AppColors.calloutBg(
            context,
            color.withOpacity(0.1),
            darkBg,
          ),
          child: ListTile(
            leading: Icon(Icons.electrical_services, color: badgeColor),
            title: Text(label,
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: badgeColor)),
            subtitle: Text(
              '${raw['device'] ?? ''} — ${raw['note'] ?? ''}',
            ),
          ),
        );
      case 'checklist':
        final items =
            (raw['items'] as List).map((e) => e.toString()).toList();
        final id = raw['id'] as String? ?? _chapter!.id;
        final saved = widget.state.checklistState(id, items.length);
        final doneCount = saved.where((e) => e).length;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        raw['title'] as String? ?? 'قائمة مراجعة',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text('$doneCount من ${items.length}'),
                    IconButton(
                      icon: const Icon(Icons.refresh, size: 18),
                      tooltip: 'إعادة تعيين',
                      onPressed: () => widget.state.resetChecklist(id),
                    ),
                  ],
                ),
                LinearProgressIndicator(
                  value: items.isEmpty ? 0 : doneCount / items.length,
                  color: AppColors.success,
                  backgroundColor: AppColors.adaptive(context,
                      Colors.grey.shade300, const Color(0xFF3A3A3A)),
                ),
                // تعديل 18/12/2026 (إصلاح عيب): لما الفصل يتسجّل مكتمل،
                // الكارت بيقولها صراحةً بدل ما يفضل شكل القائمة زي ما هو.
                if (widget.state.completedChapters
                    .contains(widget.ref.id)) ...<Widget>[
                  const SizedBox(height: 8),
                  const Row(
                    children: <Widget>[
                      Icon(Icons.check_circle,
                          size: 16, color: AppColors.success),
                      SizedBox(width: 6),
                      Text(
                        'الفصل مسجّل كمكتمل',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                ...items.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  return CheckboxListTile(
                    title: Text(item),
                    value: saved[index],
                    onChanged: (value) => widget.state
                        .setChecklistItem(id, index, value ?? false),
                  );
                }),
              ],
            ),
          ),
        );
      case 'quiz':
        return Card(
          color: AppColors.infoBg(context),
          child: ListTile(
            leading: Icon(Icons.quiz,
                color: AppColors.primaryText(context)),
            title: const Text('اختبار الفصل'),
            subtitle: const Text('اختبر فهمك في نهاية الفصل'),
          ),
        );
      case 'paragraph':
      default:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            raw['text'] as String? ?? '',
            style: const TextStyle(fontSize: 16, height: 1.7),
          ),
        );
    }
  }
}

/// التنقل للفصل السابق والتالي.
class _PrevNextRow extends StatelessWidget {
  const _PrevNextRow({
    required this.siblings,
    required this.currentId,
    required this.onOpen,
  });
  final List<ChapterRef> siblings;
  final String currentId;
  final void Function(ChapterRef ref) onOpen;

  @override
  Widget build(BuildContext context) {
    final index = siblings.indexWhere((c) => c.id == currentId);
    final prev = index > 0 ? siblings[index - 1] : null;
    final next =
        index >= 0 && index < siblings.length - 1 ? siblings[index + 1] : null;
    // تعديل 18/12/2026 (إصلاح عيب): الكلمة («السابق»/«التالي») بقت في
    // سطر لوحدها كاملة، واسم الفصل تحتها بحجم أصغر بيتقصّر بأناقة —
    // قبل كده كان النص كله في سطر واحد فالاتنين بيتقطعوا.
    Widget button(String label, ChapterRef ref) {
      return OutlinedButton(
        onPressed: () => onOpen(ref),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              ref.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'Cairo', fontSize: 11),
            ),
          ],
        ),
      );
    }

    return Row(
      children: <Widget>[
        if (next != null) Expanded(child: button('التالي', next)),
        if (prev != null) ...<Widget>[
          const SizedBox(width: 8),
          Expanded(child: button('السابق', prev)),
        ],
      ],
    );
  }
}
