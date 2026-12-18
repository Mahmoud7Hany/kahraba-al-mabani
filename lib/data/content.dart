// ══ content.dart — تحميل الموسوعة ══
// بيعمل إيه: نماذج المحتوى (مجلد/فصل/بلوك/سؤال) وتحميله من ملفات assets/content/ وعرضه كما هو دون إعادة صياغة.
// أهم اللي جواه: ChapterRef وVolume وContentBlock وChapter وQuizQuestion وContentService (تحميل المجلدات والفصول وعناوينها).
// تعدّل إيه فين: محتوى الفصول نفسه في assets/content/*.json (مش هنا)؛ أي تعديل في شكل القراءة أو حقول الفصل من هذا الملف.
// بيعتمد على: assets/content/ (volumes.json والفصول) — وبيستخدمه reader_page وquiz_page وlibrary_page والبحث.

// content.dart — نماذج المحتوى وتحميله من ملفات JSON
// المحتوى يعيش في assets/content/، والتطبيق يعرضه كما هو دون إعادة صياغة.
// الفصول الـ39 الباقية تُضاف بنفس الـ schema من نص الموسوعة الفعلي.
import 'dart:convert';
import 'package:flutter/services.dart';

/// مرجع فصل داخل المجلد (العنوان والترتيب ومدة القراءة).
class ChapterRef {
  ChapterRef({
    required this.id,
    required this.order,
    required this.title,
    this.readingMinutes = 0,
  });
  factory ChapterRef.fromJson(Map<String, dynamic> json) => ChapterRef(
        id: json['id'] as String,
        order: (json['order'] as num).toInt(),
        title: json['title'] as String,
        readingMinutes: (json['readingMinutes'] as num?)?.toInt() ?? 0,
      );
  final String id;
  final int order;
  final String title;

  /// مدة قراءة الفصل بالدقايق — بتتجمع في كارت المجلد بدل التخمين.
  final int readingMinutes;
}

/// مجلد (جزء) من الموسوعة.
class Volume {
  Volume({
    required this.id,
    required this.order,
    required this.title,
    required this.color,
    required this.chapters,
  });
  factory Volume.fromJson(Map<String, dynamic> json) => Volume(
        id: json['id'] as String,
        order: (json['order'] as num).toInt(),
        title: json['title'] as String,
        color: json['color'] as String? ?? '#0D47A1',
        chapters: (json['chapters'] as List)
            .map((e) => ChapterRef.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
  final String id;
  final int order;
  final String title;
  final String color;
  final List<ChapterRef> chapters;
}

/// بلوك محتوى واحد داخل فصل (فقرة، عنوان، جدول، تنبيه، شارة أرضي...).
class ContentBlock {
  ContentBlock(this.raw);
  factory ContentBlock.fromJson(Map<String, dynamic> json) =>
      ContentBlock(json);
  final Map<String, dynamic> raw;
  String get type => raw['type'] as String? ?? 'paragraph';
}

/// فصل كامل بمحتواه.
class Chapter {
  Chapter({
    required this.id,
    required this.volumeId,
    required this.order,
    required this.title,
    required this.readingMinutes,
    required this.searchText,
    required this.blocks,
  });
  factory Chapter.fromJson(Map<String, dynamic> json) => Chapter(
        id: json['id'] as String,
        volumeId: json['volumeId'] as String? ?? '',
        order: (json['order'] as num?)?.toInt() ?? 1,
        title: json['title'] as String,
        readingMinutes: (json['readingMinutes'] as num?)?.toInt() ?? 5,
        searchText: json['searchText'] as String? ?? '',
        blocks: (json['blocks'] as List? ?? <dynamic>[])
            .map((e) => ContentBlock.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
  final String id;
  final String volumeId;
  final int order;
  final String title;
  final int readingMinutes;
  final String searchText;
  final List<ContentBlock> blocks;
}

/// سؤال اختبار واحد.
class QuizQuestion {
  QuizQuestion({
    required this.q,
    required this.options,
    required this.answer,
    required this.explain,
  });
  factory QuizQuestion.fromJson(Map<String, dynamic> json) => QuizQuestion(
        q: json['q'] as String,
        options: (json['options'] as List).map((e) => e as String).toList(),
        answer: (json['answer'] as num).toInt(),
        explain: json['explain'] as String? ?? '',
      );
  final String q;
  final List<String> options;
  final int answer;
  final String explain;
}

/// خدمة تحميل المحتوى من الـ assets.
class ContentService {
  static final ContentService instance = ContentService._();
  ContentService._();

  List<Volume>? _volumes;
  final Map<String, Chapter> _chapterCache = <String, Chapter>{};

  /// تحميل خريطة المجلدات والفصول (volumes.json).
  Future<List<Volume>> loadVolumes() async {
    if (_volumes != null) return _volumes!;
    final raw = await rootBundle.loadString('assets/content/volumes.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _volumes = (decoded['volumes'] as List)
        .map((e) => Volume.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    return _volumes!;
  }

  /// كل مراجع الفصول الـ42 مرتبة.
  Future<List<ChapterRef>> allChapters() async {
    final volumes = await loadVolumes();
    final all = <ChapterRef>[];
    for (final v in volumes) {
      all.addAll(v.chapters);
    }
    return all;
  }

  /// عنوان فصل من مرجعه.
  Future<String> chapterTitle(String id) async {
    final all = await allChapters();
    return all
        .firstWhere((c) => c.id == id, orElse: () => ChapterRef(id: id, order: 1, title: id))
        .title;
  }

  /// تحميل فصل كامل. إن لم يوجد ملف JSON للفصل بعد، يُبنى فصل هيكلي
  /// صادق: مقدمة عن موضوع الفصل + تنبيه أن النص الكامل يضاف من الموسوعة،
  /// دون اختراع نص موسوعي أو أسئلة من عندنا.
  Future<Chapter> loadChapter(ChapterRef ref, String volumeId) async {
    if (_chapterCache.containsKey(ref.id)) return _chapterCache[ref.id]!;
    try {
      final raw =
          await rootBundle.loadString('assets/content/${ref.id}.json');
      final chapter = Chapter.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      _chapterCache[ref.id] = chapter;
      return chapter;
    } catch (_) {
      final chapter = Chapter(
        id: ref.id,
        volumeId: volumeId,
        order: ref.order,
        title: ref.title,
        readingMinutes: 5,
        searchText: ref.title,
        blocks: <ContentBlock>[
          ContentBlock(<String, dynamic>{
            'type': 'paragraph',
            'text':
                'هذا الفصل يغطي موضوع «${ref.title}» خطوة بخطوة كما ورد في الموسوعة: الشرح المبسط، والجداول، والرسومات، والتدريب العملي، والاختبار، وقائمة المراجعة.',
          }),
          ContentBlock(<String, dynamic>{
            'type': 'callout',
            'variant': 'note',
            'title': 'ملاحظة',
            'text':
                'النص الكامل لهذا الفصل يُضاف من نص الموسوعة الفعلي بنفس هذا الهيكل، ولم يُختصر أو يُعاد صياغته هنا.',
          }),
          ContentBlock(<String, dynamic>{
            'type': 'checklist',
            'id': '${ref.id}-cl1',
            'title': 'قائمة مراجعة الفصل',
            'items': <String>[
              'قرأت الفصل كاملاً',
              'فهمت النقاط الأساسية',
              'راجعت جدول المراجعة السريعة المرتبط بالفصل',
            ],
          }),
        ],
      );
      _chapterCache[ref.id] = chapter;
      return chapter;
    }
  }

  /// تحميل المراجع السريعة (أرقام الطوارئ، ألوان الأسلاك، منحنيات MCB).
  Future<Map<String, dynamic>> loadQuickReferences() async {
    final raw =
        await rootBundle.loadString('assets/content/quick_references.json');
    return jsonDecode(raw) as Map<String, dynamic>;
  }
}
