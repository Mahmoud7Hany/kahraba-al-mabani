// reader_page.dart — قارئ الفصول
// يعرض كل أنواع البلوكات: فقرة، عنوان، جدول، صورة، تنبيه، شارة أرضي،
// قائمة مراجعة، اختبار. مع تقدم القراءة، وتكبير الخط، والوضع الليلي،
// والعلامة المرجعية، والملاحظات، والتنقل بين الفصول.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../data/content.dart';
import '../quiz/quiz_page.dart';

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
  final ScrollController _scrollController = ScrollController();
  List<ChapterRef> _siblings = <ChapterRef>[];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      final max = _scrollController.position.maxScrollExtent;
      if (max > 0) {
        setState(() {
          _scrollProgress =
              (_scrollController.offset / max).clamp(0.0, 1.0);
        });
      }
    });
    _load();
  }

  Future<void> _load() async {
    final chapter =
        await ContentService.instance.loadChapter(widget.ref, widget.volumeId);
    final volumes = await ContentService.instance.loadVolumes();
    final volume = volumes.firstWhere((v) => v.id == widget.volumeId);
    widget.state.setLastRead(widget.ref.id);
    if (mounted) {
      setState(() {
        _chapter = chapter;
        _siblings = volume.chapters;
        _loading = false;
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
            hintText: 'اكتب ملاحظتك هنا...',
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
    final fontScale = state.fontScale;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.ref.title),
        actions: <Widget>[
          IconButton(
            icon: Icon(
              state.bookmarks.contains(widget.ref.id)
                  ? Icons.bookmark
                  : Icons.bookmark_border,
            ),
            tooltip: 'حفظ علامة مرجعية',
            onPressed: () => state.toggleBookmark(widget.ref.id),
          ),
          IconButton(
            icon: const Icon(Icons.note_add),
            tooltip: 'إضافة ملاحظة',
            onPressed: _showNoteDialog,
          ),
          IconButton(
            // زر الوضع الليلي يبدّل الثيم الغامق الكامل للتطبيق كله
            // (ويتحفظ) بدل وضع ليلي محلي كان يخفي النصوص.
            icon: Icon(
              state.darkMode ? Icons.light_mode : Icons.dark_mode,
            ),
            tooltip: 'الوضع الغامق',
            onPressed: () => state.setDarkMode(!state.darkMode),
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
        ),
      ),
      // خلفية ونصوص القارئ من الثيم (فاتح/غامق) — لا لون أسود ثابت.
      body: SafeArea(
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
                          fontSize: 22 * fontScale,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'مدة القراءة التقديرية: ${_chapter!.readingMinutes} دقائق',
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
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            state.markChapterCompleted(widget.ref.id);
                            ScaffoldMessenger.of(context).showSnackBar(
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
    );
  }

  /// بناء بلوك واحد حسب نوعه.
  Widget _buildBlock(ContentBlock block) {
    final raw = block.raw;
    final fontScale = widget.state.fontScale;
    switch (block.type) {
      case 'heading':
        final level = (raw['level'] as num?)?.toInt() ?? 2;
        return Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Text(
            raw['text'] as String? ?? '',
            style: TextStyle(
              fontSize: (level == 2 ? 20 : 17) * fontScale,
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
            style: TextStyle(fontSize: 16 * fontScale, height: 1.7),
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
    return Row(
      children: <Widget>[
        if (next != null)
          Expanded(
            child: OutlinedButton(
              onPressed: () => onOpen(next),
              child: Text('التالي: ${next.title}',
                  overflow: TextOverflow.ellipsis),
            ),
          ),
        if (prev != null) ...<Widget>[
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton(
              onPressed: () => onOpen(prev),
              child: Text('السابق: ${prev.title}',
                  overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
      ],
    );
  }
}
