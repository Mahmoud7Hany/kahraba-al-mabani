// تعديل 18/12/2026: تنفيذ التصميم المعتمد للموسوعة — عنوان الشاشة
// ووصفها، البحث أولاً، الفلتر كشرائح صغيرة، وكارت لكل مجلد فيه
// سطر التقدم وشريط رفيع والرقم في مربع.
// library_page.dart — المكتبة وصفحة المجلد
// كروت المجلدات الثمانية مع التقدم، وفلتر، وبحث داخل المكتبة.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../app/ui.dart';
import '../../core/normalize.dart';
import '../../core/counts.dart';
import '../../data/content.dart';
import '../training/training_page.dart';
import 'my_library_page.dart';

/// صفحة المكتبة: كل المجلدات مع التقدم والفلتر والبحث.
class LibraryPage extends StatefulWidget {
  const LibraryPage({
    super.key,
    required this.state,
    required this.onOpenChapter,
  });
  final AppState state;
  final void Function(ChapterRef ref, String volumeId) onOpenChapter;

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  List<Volume> _volumes = <Volume>[];
  bool _loading = true;
  String _filter = 'all'; // all | started | done
  String _query = '';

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

  /// كل فصول الموسوعة مفهرسة بالمعرّف — عشان «كمّل من حيث وقفت».
  Map<String, (ChapterRef, String)> get _chapterIndex {
    final map = <String, (ChapterRef, String)>{};
    for (final v in _volumes) {
      for (final c in v.chapters) {
        map[c.id] = (c, v.id);
      }
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final total = _volumes.fold<int>(0, (s, v) => s + v.chapters.length);
    final done = widget.state.completedChapters.length;
    final percent = total == 0 ? 0 : (done / total * 100).round();
    final lastId = widget.state.lastReadChapter;
    final last = lastId == null ? null : _chapterIndex[lastId];

    final visible = _volumes.where((v) {
      final d = v.chapters
          .where((c) => widget.state.completedChapters.contains(c.id))
          .length;
      if (_filter == 'started' && d == 0) return false;
      if (_filter == 'done' && d != v.chapters.length) return false;
      if (_query.isNotEmpty &&
          !arabicContains(
              '${v.title} ${v.chapters.map((c) => c.title).join(' ')}',
              _query)) {
        return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: <Widget>[
        // تقدمك: أهم رقم في الشاشة، وتحته زر «كمّل من حيث وقفت».
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const IconTile(
                      icon: Icons.insights, tone: TileTone.blue, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'تقدمك',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12,
                            color: Ui.muted(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _loading
                              ? 'من الصفر للاحتراف'
                              : '$done من $total فصل مكتمل',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Ui.isDark(context)
                                ? Colors.white
                                : const Color(0xFF0B1524),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!_loading)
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
              if (last != null) ...<Widget>[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: PrimaryButton(
                    label: 'كمّل من حيث وقفت',
                    icon: Icons.play_arrow,
                    onPressed: () => widget.onOpenChapter(last.$1, last.$2),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  last.$1.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11.5,
                    color: Ui.muted(context),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        SearchBox(
          hint: 'ابحث في ${_volumes.length} مجلدات...',
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 10),
        PillTabs(
          labels: const <String>['الكل', 'بدأت فيه', 'مكتمل'],
          index: switch (_filter) {
            'started' => 1,
            'done' => 2,
            _ => 0,
          },
          onChanged: (i) => setState(() {
            _filter = switch (i) {
              1 => 'started',
              2 => 'done',
              _ => 'all',
            };
          }),
        ),
        const SizedBox(height: 18),
        SectionHeading(title: 'المجلدات', actionLabel: '${visible.length} من ${_volumes.length}'),
        const SizedBox(height: 10),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (visible.isEmpty)
          AppCard(
            child: Text(
              'مفيش مجلد مطابق لـ«$_query» — جرّب كلمة تانية',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                color: Ui.muted(context),
              ),
            ),
          )
        else
          for (final v in visible) _volumeCard(context, v),
        const SizedBox(height: 18),
        const SectionHeading(title: 'زيادة على المجلدات'),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Column(
            children: <Widget>[
              _linkRow(
                context,
                icon: Icons.fitness_center,
                tone: TileTone.green,
                title: 'تدريب عملي',
                subtitle: 'وصّل الأسلاك بنفسك — تمارين بدرجات',
                divider: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TrainingPage(state: widget.state),
                  ),
                ),
              ),
              _linkRow(
                context,
                icon: Icons.bookmarks,
                tone: TileTone.amber,
                title: 'مكتبتي',
                subtitle:
                    '${widget.state.bookmarks.length} في المفضلة — ${widget.state.freeNotes.length + widget.state.chapterNotes.length} ملاحظة',
                divider: false,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MyLibraryPage(
                      state: widget.state,
                      onOpenChapter: widget.onOpenChapter,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _volumeCard(BuildContext context, Volume v) {
    final done = v.chapters
        .where((c) => widget.state.completedChapters.contains(c.id))
        .length;
    final progress = v.chapters.isEmpty ? 0.0 : done / v.chapters.length;
    final dark = Ui.isDark(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => VolumePage(
              volume: v,
              state: widget.state,
              onOpenChapter: widget.onOpenChapter,
            ),
          ),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    v.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      height: 1.4,
                      color: dark ? Colors.white : const Color(0xFF0B1524),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${chaptersPhrase(v.chapters.length)} · $done مكتملة · ${(progress * 100).round()}% تقدم',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11.5,
                      color: Ui.muted(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ThinProgress(value: progress),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: dark
                    ? const Color(0xFF1B2A44)
                    : const Color(0xFFE8EEFA),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Text(
                '${v.order}',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w800,
                  color: dark ? const Color(0xFF7FB0FF) : AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            TrailingChevron(size: 14, color: Ui.muted(context)),
          ],
        ),
      ),
    );
  }

  Widget _linkRow(
    BuildContext context, {
    required IconData icon,
    required TileTone tone,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required bool divider,
  }) {
    return Column(
      children: <Widget>[
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: <Widget>[
                IconTile(icon: icon, tone: tone, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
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
                        subtitle,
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
                const TrailingChevron(size: 14),
              ],
            ),
          ),
        ),
        if (divider) Divider(height: 1, color: Ui.line(context)),
      ],
    );
  }
}

/// صفحة المجلد: قائمة فصوله والخاتمة، وزر "ابدأ من الأول".
/// عنوان قصير لهيدر صفحة المجلد: «المجلد 1» — العنوان الكامل في الكارت.
String _volumeHeaderTitle(Volume volume) {
  final n = int.tryParse(volume.id.replaceAll(RegExp(r'[^0-9]'), ''));
  return n == null ? 'المجلد' : 'المجلد $n';
}

class VolumePage extends StatelessWidget {
  const VolumePage({
    super.key,
    required this.volume,
    required this.state,
    required this.onOpenChapter,
  });
  final Volume volume;
  final AppState state;
  final void Function(ChapterRef ref, String volumeId) onOpenChapter;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BrandAppBar(title: _volumeHeaderTitle(volume), showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          Card(
            color: AppColors.primary,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    volume.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${chaptersPhrase(volume.chapters.length)} · مدة قراءة تقديرية ${volume.chapters.length * 9} دقيقة',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () {
                      if (volume.chapters.isNotEmpty) {
                        onOpenChapter(volume.chapters.first, volume.id);
                      }
                    },
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('ابدأ من الأول'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.amber,
                      foregroundColor: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...volume.chapters.map((c) {
            final done = state.completedChapters.contains(c.id);
            final marked = state.bookmarks.contains(c.id);
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      done ? AppColors.success : AppColors.primary,
                  child: done
                      ? const Icon(Icons.check, color: Colors.white)
                      : Text('${c.order}',
                          style: const TextStyle(color: Colors.white)),
                ),
                title: Text(c.title),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (marked)
                      const Icon(Icons.bookmark, color: AppColors.amber),
                    const TrailingChevron(size: 16),
                  ],
                ),
                onTap: () => onOpenChapter(c, volume.id),
              ),
            );
          }),
          const SizedBox(height: 16),
          const Card(
            child: ListTile(
              leading: Icon(Icons.emoji_events, color: AppColors.amber),
              title: Text('خاتمة المجلد: تدريبات واختبار شامل'),
              subtitle: Text('أكمل كل فصول المجلد لفتح اختباره الشامل'),
            ),
          ),
        ],
      ),
    );
  }
}

/// كارت فصل صغير يُستخدم في الرئيسية والبحث.
class ChapterTile extends StatelessWidget {
  const ChapterTile({
    super.key,
    required this.ref,
    required this.volumeId,
    required this.onTap,
  });
  final ChapterRef ref;
  final String volumeId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.menu_book, color: AppColors.primary),
        title: Text(ref.title),
        trailing: const TrailingChevron(size: 16),
        onTap: onTap,
      ),
    );
  }
}
