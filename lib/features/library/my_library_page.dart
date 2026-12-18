// ══ my_library_page.dart — مكتبتي ══
// بيعمل إيه: الفصول اللي المستخدم حفظها أو بدأها، في قائمة واحدة يرجع لها بسرعة.
// أهم اللي جواه: MyLibraryPage و_MyLibraryPageState.
// تعدّل إيه فين: طريقة الترتيب أو الفلترة: من هنا؛ المصدر هو app_state (المفضلة وسجل القراءة) وcontent.dart.
// بيعتمد على: app_state وcontent.dart وapp/ui.dart.

// my_library_page.dart — «مكتبتي»: المفضلة + الملاحظات + التقدّم.
// تعديل 18/12/2026 (تنظيم القوائم): كانت «المفضلة» و«ملاحظاتي» و«تقدّمي»
// متفرقين في تبويب «الأدوات»، و«ملاحظاتي» كانت بتفضل فاضية لأن مفيش
// صفحة ملاحظات أصلًا. دلوقتي التلاتة في صفحة واحدة بثلاث تابات،
// والملاحظات بقت حقيقية: تكتب، تعدّل، وتمسح.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../data/content.dart';

/// صفحة مكتبتي (تُفتح من تبويب الموسوعة).
class MyLibraryPage extends StatefulWidget {
  const MyLibraryPage({
    super.key,
    required this.state,
    required this.onOpenChapter,
    this.initialTab = 0,
  });
  final AppState state;
  final void Function(ChapterRef ref, String volumeId) onOpenChapter;

  /// التاب اللي تفتح عليه (من البحث الموحد): 0 مفضلة، 1 ملاحظات، 2 تقدّم.
  final int initialTab;

  @override
  State<MyLibraryPage> createState() => _MyLibraryPageState();
}

class _MyLibraryPageState extends State<MyLibraryPage> {
  late int _tab = widget.initialTab.clamp(0, 2);
  List<Volume> _volumes = <Volume>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    ContentService.instance.loadVolumes().then((v) {
      if (mounted) {
        setState(() {
          _volumes = v;
          _loading = false;
        });
      }
    });
  }

  /// خريطة معرّف الفصل → (الفصل، معرّف المجلد) عشان نعرض العناوين.
  Map<String, (ChapterRef, String)> get _chapterIndex {
    final map = <String, (ChapterRef, String)>{};
    for (final v in _volumes) {
      for (final c in v.chapters) {
        map[c.id] = (c, v.id);
      }
    }
    return map;
  }

  Future<void> _editNote({String? key, String initial = ''}) async {
    final controller = TextEditingController(text: initial);
    final result = await showDialog<String?>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(key == null ? 'ملاحظة جديدة' : 'تعديل الملاحظة'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 3,
          maxLines: 8,
          textDirection: TextDirection.rtl,
          decoration: const InputDecoration(
            hintText: 'اكتب اللي عايز تفتكره — زي مقاس، أو سعر، أو حاجة اتقالت في الشغل',
            border: OutlineInputBorder(),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    if (key == null) {
      widget.state.addFreeNote(result);
    } else {
      widget.state.updateFreeNote(key, result);
    }
  }

  Future<void> _confirmDelete(String key) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('مسح الملاحظة؟'),
        content: const Text('مش هتقدر ترجّعها بعد المسح.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('امسح'),
          ),
        ],
      ),
    );
    if (ok == true) widget.state.deleteFreeNote(key);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) => Scaffold(
        appBar: const BrandAppBar(title: 'مكتبتي', showBack: true),
        body: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: PillTabs(
                labels: const <String>['المفضلة', 'الملاحظات', 'التقدّم'],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : switch (_tab) {
                      0 => _bookmarksTab(context),
                      1 => _notesTab(context),
                      _ => _progressTab(context),
                    },
            ),
          ],
        ),
      ),
    );
  }

  // ---------- المفضلة ----------
  Widget _bookmarksTab(BuildContext context) {
    final index = _chapterIndex;
    final items = widget.state.bookmarks
        .where((id) => index.containsKey(id))
        .map((id) => index[id]!)
        .toList();
    if (items.isEmpty) {
      return _emptyState(
        context,
        icon: Icons.bookmark_border,
        title: 'مفيش فصول في المفضلة',
        body: 'افتح أي فصل واضغط علامة الحفظ، وهتلاقيه هنا على طول.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final (ref, volumeId) = items[i];
        return AppCard(
          onTap: () => widget.onOpenChapter(ref, volumeId),
          child: Row(
            children: <Widget>[
              const IconTile(icon: Icons.bookmark, tone: TileTone.amber, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      ref.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                        color: Ui.isDark(context)
                            ? Colors.white
                            : const Color(0xFF0B1524),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'فصل ${ref.order}',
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
        );
      },
    );
  }

  // ---------- الملاحظات ----------
  Widget _notesTab(BuildContext context) {
    final free = widget.state.freeNotes;
    final chapterNotes = widget.state.chapterNotes;
    final index = _chapterIndex;
    if (free.isEmpty && chapterNotes.isEmpty) {
      return _emptyState(
        context,
        icon: Icons.edit_note,
        title: 'مفيش ملاحظات لسه',
        body: 'اكتب أي حاجة عايز تفتكرها — مقاس، سعر، أو اتفاق مع زبون.',
        actionLabel: 'اكتب ملاحظة',
        onAction: () => _editNote(),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: <Widget>[
        PrimaryButton(
          label: 'ملاحظة جديدة',
          icon: Icons.add,
          onPressed: () => _editNote(),
        ),
        if (free.isNotEmpty) ...<Widget>[
          const SizedBox(height: 18),
          const SectionHeading(title: 'ملاحظاتي'),
          const SizedBox(height: 8),
          for (final note in free)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: () => _editNote(key: note.key, initial: note.value),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const IconTile(icon: Icons.sticky_note_2, tone: TileTone.amber, size: 38),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        note.value,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13.5,
                          height: 1.55,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'مسح',
                      icon: Icon(Icons.delete_outline,
                          size: 18, color: Ui.muted(context)),
                      onPressed: () => _confirmDelete(note.key),
                    ),
                  ],
                ),
              ),
            ),
        ],
        if (chapterNotes.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          const SectionHeading(title: 'ملاحظات الفصول'),
          const SizedBox(height: 8),
          for (final note in chapterNotes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: index.containsKey(note.key)
                    ? () {
                        final (ref, volumeId) = index[note.key]!;
                        widget.onOpenChapter(ref, volumeId);
                      }
                    : null,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const IconTile(icon: Icons.menu_book, tone: TileTone.blue, size: 38),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            index[note.key]?.$1.title ?? note.key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Ui.muted(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            note.value,
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 13.5,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }

  // ---------- التقدّم ----------
  Widget _progressTab(BuildContext context) {
    final total =
        _volumes.fold<int>(0, (s, v) => s + v.chapters.length);
    final done = widget.state.completedChapters.length;
    final percent = total == 0 ? 0 : (done / total * 100).round();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: <Widget>[
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const IconTile(icon: Icons.insights, tone: TileTone.blue, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '$done من $total فصل مكتمل',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Ui.isDark(context)
                            ? Colors.white
                            : const Color(0xFF0B1524),
                      ),
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.amber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ThinProgress(value: total == 0 ? 0 : done / total),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SectionHeading(title: 'التقدّم في كل مجلد'),
        const SizedBox(height: 8),
        for (final v in _volumes)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    v.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Ui.isDark(context)
                          ? Colors.white
                          : const Color(0xFF0B1524),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Builder(builder: (context) {
                    final d = v.chapters
                        .where((c) =>
                            widget.state.completedChapters.contains(c.id))
                        .length;
                    return Row(
                      children: <Widget>[
                        Expanded(
                          child: ThinProgress(
                            value: v.chapters.isEmpty
                                ? 0
                                : d / v.chapters.length,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '$d/${v.chapters.length}',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11.5,
                            color: Ui.muted(context),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _emptyState(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String body,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 44, color: Ui.muted(context)),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Ui.isDark(context) ? Colors.white : const Color(0xFF0B1524),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12.5,
                height: 1.5,
                color: Ui.muted(context),
              ),
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 16),
              SizedBox(
                width: 200,
                child: PrimaryButton(
                  label: actionLabel,
                  icon: Icons.add,
                  onPressed: onAction,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
