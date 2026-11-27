// library_page.dart — المكتبة وصفحة المجلد
// كروت المجلدات الثمانية مع التقدم، وفلتر، وبحث داخل المكتبة.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/normalize.dart';
import '../../data/content.dart';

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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'ابحث في المكتبة...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<String>(
            segments: const <ButtonSegment<String>>[
              ButtonSegment(value: 'all', label: Text('الكل')),
              ButtonSegment(value: 'started', label: Text('بدأت فيه')),
              ButtonSegment(value: 'done', label: Text('مكتمل')),
            ],
            selected: <String>{_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: _volumes.length,
                  itemBuilder: (context, index) {
                    final v = _volumes[index];
                    final done = v.chapters
                        .where((c) => widget.state.completedChapters.contains(c.id))
                        .length;
                    final progress = v.chapters.isEmpty
                        ? 0.0
                        : done / v.chapters.length;
                    if (_filter == 'started' && done == 0) {
                      return const SizedBox.shrink();
                    }
                    if (_filter == 'done' && done != v.chapters.length) {
                      return const SizedBox.shrink();
                    }
                    if (_query.isNotEmpty &&
                        !arabicContains(
                            '${v.title} ${v.chapters.map((c) => c.title).join(' ')}',
                            _query)) {
                      return const SizedBox.shrink();
                    }
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primary,
                          child: Text('${v.order}',
                              style: const TextStyle(color: Colors.white)),
                        ),
                        title: Text(v.title),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const SizedBox(height: 4),
                            LinearProgressIndicator(
                              value: progress,
                              color: AppColors.amber,
                              backgroundColor: Colors.grey.shade300,
                              minHeight: 6,
                              borderRadius: BorderRadius.circular(3),
                            ),
                            const SizedBox(height: 4),
                            Text(
                                '${v.chapters.length} فصول • $done مكتملة • تقدم ${(progress * 100).toInt()}%'),
                          ],
                        ),
                        trailing: const Icon(Icons.arrow_back_ios, size: 16),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => VolumePage(
                              volume: v,
                              state: widget.state,
                              onOpenChapter: widget.onOpenChapter,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// صفحة المجلد: قائمة فصوله والخاتمة، وزر "ابدأ من الأول".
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
      appBar: AppBar(title: Text(volume.title)),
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
                    '${volume.chapters.length} فصول • مدة قراءة تقديرية ${volume.chapters.length * 9} دقيقة',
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
                    const Icon(Icons.arrow_back_ios, size: 16),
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
        trailing: const Icon(Icons.arrow_back_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
