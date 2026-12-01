// search_page.dart — البحث العام
// بحث فوري مع تطبيع عربي، وتظليل الكلمة، وفلتر بالمجلد،
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../core/normalize.dart';
import '../../data/content.dart';

/// صفحة البحث العام في كل الفصول.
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
  String _query = '';
  String _volumeFilter = 'all';
  List<Volume> _volumes = <Volume>[];
  final List<String> _recent = <String>[];

  @override
  void initState() {
    super.initState();
    ContentService.instance.loadVolumes().then((v) {
      if (mounted) setState(() => _volumes = v);
    });
  }

  List<(ChapterRef, String)> _results() {
    if (_query.trim().isEmpty) return <(ChapterRef, String)>[];
    final out = <(ChapterRef, String)>[];
    for (final v in _volumes) {
      if (_volumeFilter != 'all' && v.id != _volumeFilter) continue;
      for (final c in v.chapters) {
        if (arabicContains(c.title, _query)) {
          out.add((c, v.id));
        }
      }
    }
    // بحث في نصوص الفصول الكاملة الثلاثة.
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final results = _results();
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'ابحث... (جرّب: أرضي، قاطع، تأريض)',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) => setState(() => _query = value),
            onSubmitted: (value) {
              if (value.trim().isNotEmpty && !_recent.contains(value)) {
                setState(() => _recent.insert(0, value));
              }
            },
          ),
        ),
        if (_volumes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonFormField<String>(
              value: _volumeFilter,
              // موسّع عشان قيمة الاختيار (عنوان مجلد طويل) ما تفيضش
              // بره الشاشة من الشمال — كان بيعمل overflow 592px عند 360.
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'فلتر بالمجلد',
                border: OutlineInputBorder(),
              ),
              items: <DropdownMenuItem<String>>[
                const DropdownMenuItem(
                  value: 'all',
                  child: Text(
                    'كل المجلدات',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ..._volumes.map(
                  (v) => DropdownMenuItem(
                    value: v.id,
                    child: Text(
                      v.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (value) =>
                  setState(() => _volumeFilter = value ?? 'all'),
            ),
          ),
        const SizedBox(height: 8),
        Expanded(
          child: _query.trim().isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    const Text('عمليات بحث سابقة',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    if (_recent.isEmpty)
                      const Text('لا توجد عمليات بحث بعد'),
                    ..._recent.map((q) => ListTile(
                          leading: const Icon(Icons.history),
                          title: Text(q),
                          onTap: () => setState(() => _query = q),
                        )),
                  ],
                )
              : results.isEmpty
                  ? const Center(child: Text('لا توجد نتائج مطابقة'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        final (ref, volumeId) = results[index];
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.menu_book),
                            title: _highlightedTitle(ref.title, _query),
                            subtitle: Text('فصل في المجلد $volumeId'),
                            onTap: () => widget.onOpenChapter(ref, volumeId),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  /// تظليل كلمة البحث في العنوان بعد التطبيع.
  Widget _highlightedTitle(String title, String query) {
    final normalizedTitle = normalizeArabic(title);
    final normalizedQuery = normalizeArabic(query);
    final start = normalizedTitle.indexOf(normalizedQuery);
    if (start < 0 || normalizedQuery.isEmpty) return Text(title);
    final end = start + normalizedQuery.length;
    return RichText(
      text: TextSpan(
        style: DefaultTextStyle.of(context).style,
        children: <TextSpan>[
          TextSpan(text: title.substring(0, start)),
          TextSpan(
            text: title.substring(start, end),
            style: const TextStyle(
              backgroundColor: Colors.amber,
              // أسود على الكهرماني في الحالتين — النص الفاتح
              // في الغامق لا يُقرأ على خلفية كهرمانية.
              color: Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
          TextSpan(text: title.substring(end)),
        ],
      ),
    );
  }
}
