// ══ projects.dart — المشاريع المحفوظة ══
// بيعمل إيه: مشروع محفوظ = نوع + غرف + أدوار + اسم + آخر تعديل، محفوظ JSON في SharedPreferences ويدخل النسخة الاحتياطية.
// أهم اللي جواه: SavedProject وnewProjectId وdefaultProjectName وprojectsToJson.
// تعدّل إيه فين: أي حقل جديد في المشروع: هنا + app_state + backup.dart؛ الاسم الافتراضي للمشروع في defaultProjectName.
// بيعتمد على: core/founding.dart — وبيستخدمه app_state وprojects_page.

// projects.dart — نموذج المشاريع المحفوظة (صفحة «مشاريعي»)
// مشروع محفوظ = نوع + غرف + أدوار + اسم + آخر تعديل.
// القائمة تُحفظ JSON في SharedPreferences (مفتاح 'savedProjects')
// وتدخل النسخة الاحتياطية الكاملة، وتُحمَّل بتسامح (عنصر تالف
// يُتخطَّى بدل أن يوقّع التحميل كله).
import 'dart:convert';

import 'founding.dart';

/// مشروع تأسيس محفوظ.
class SavedProject {
  const SavedProject({
    required this.id,
    required this.name,
    required this.type,
    required this.rooms,
    required this.floors,
    required this.lastModified,
    this.withEarthing = true,
  });

  /// معرّف فريد (لا يتكرر أبداً).
  final String id;

  /// اسم يعرض في القائمة (قابل للتعديل من المعالج).
  final String name;

  /// نوع المشروع: 'apartment' أو 'house' أو 'villa' أو 'shop'.
  final String type;

  /// عدد الغرف (1..12).
  final int rooms;

  /// عدد الأدوار (1..5).
  final int floors;

  /// آخر تعديل (يُحدَّث عند الحفظ مرة أخرى بنفس النوع والغرف والأدوار).
  final DateTime lastModified;

  /// اختيار التأريض المحفوظ مع المشروع: بتوصيل أرضي (true)
  /// أو من غير أرضي (false) — يُسترجع عند فتح المشروع.
  final bool withEarthing;

  /// عنوان النوع بالعربي (شقة/بيت/فيلا/محل) — 'مشروع' لو نوع غريب.
  String get typeTitle {
    for (final t in projectTypes) {
      if (t.id == type) return t.title;
    }
    return 'مشروع';
  }

  /// نسخة معدَّلة (لتحديث الاسم أو التاريخ أو التأريض عند إعادة الحفظ).
  SavedProject copyWith({
    String? name,
    String? type,
    int? rooms,
    int? floors,
    DateTime? lastModified,
    bool? withEarthing,
  }) {
    return SavedProject(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      rooms: rooms ?? this.rooms,
      floors: floors ?? this.floors,
      lastModified: lastModified ?? this.lastModified,
      withEarthing: withEarthing ?? this.withEarthing,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'type': type,
        'rooms': rooms,
        'floors': floors,
        'lastModified': lastModified.toIso8601String(),
        'withEarthing': withEarthing,
      };

  /// تحليل عنصر واحد بتسامح: أي حقل ناقص أو تالف يرمي
  /// FormatException فيُتخطَّى العنصر كله عند التحميل.
  factory SavedProject.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final type = json['type'];
    final rooms = json['rooms'];
    final floors = json['floors'];
    final rawDate = json['lastModified'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('مشروع بلا معرّف');
    }
    if (name is! String || name.isEmpty) {
      throw const FormatException('مشروع بلا اسم');
    }
    if (type is! String || type.isEmpty) {
      throw const FormatException('مشروع بلا نوع');
    }
    if (rooms is! num || floors is! num) {
      throw const FormatException('مشروع بلا غرف/أدوار');
    }
    final date = rawDate is String
        ? DateTime.tryParse(rawDate) ?? DateTime.now()
        : DateTime.now();
    // حقل قديم من غير withEarthing (نسخ 1.4.0) → بتوصيل أرضي.
    final rawEarthing = json['withEarthing'];
    return SavedProject(
      id: id,
      name: name,
      type: type,
      rooms: rooms.toInt().clamp(1, 12),
      floors: floors.toInt().clamp(1, 5),
      lastModified: date,
      withEarthing: rawEarthing is bool ? rawEarthing : true,
    );
  }
}

/// معرّف جديد فريد لمشروع محفوظ.
String newProjectId() =>
    'proj_${DateTime.now().millisecondsSinceEpoch}';

/// الاسم المشتق تلقائياً لمشروع جديد: النوع + الغرف + التاريخ.
/// مثال: «شقة — 3 غرف — 30/11/2026» (يُملأ به حقل الاسم في
/// المعالج، والمستخدم يقدر يعدّله قبل الحفظ).
String defaultProjectName(String type, int rooms, DateTime when) {
  String title = 'مشروع';
  for (final t in projectTypes) {
    if (t.id == type) title = t.title;
  }
  final day = when.day.toString().padLeft(2, '0');
  final month = when.month.toString().padLeft(2, '0');
  return '$title — $rooms غرف — $day/$month/${when.year}';
}

/// تحليل قائمة مشاريع من JSON المخزن بتسامح: نص تالف أو قائمة
/// فيها عناصر تالفة ترجع قائمة (ربما فارغة) ولا ترمي أبداً.
List<SavedProject> projectsFromJson(String? raw) {
  if (raw == null || raw.isEmpty) return <SavedProject>[];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return <SavedProject>[];
    final out = <SavedProject>[];
    for (final entry in decoded) {
      if (entry is! Map<String, dynamic>) continue;
      try {
        out.add(SavedProject.fromJson(entry));
      } catch (_) {
        // عنصر تالف يُتخطَّى — باقي المشاريع سليمة.
      }
    }
    return out;
  } catch (_) {
    return <SavedProject>[];
  }
}

/// ترميز قائمة مشاريع إلى JSON نصي للحفظ.
String projectsToJson(List<SavedProject> projects) =>
    jsonEncode(projects.map((p) => p.toJson()).toList());
