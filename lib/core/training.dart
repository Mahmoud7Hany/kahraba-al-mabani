// ══ training.dart — منطق التدريب التفاعلي ══
// بيعمل إيه: توصيل الأسلاك بنفسك: المستخدم يضغط طرف ثم الطرف الثاني، والتطبيق يتحقق من كل توصيلة فوراً.
// أهم اللي جواه: WireNode وWireExercise وWireCheck وTrainingQuizQuestion وisCorrectPair وwireSegmentHitsRect ومقاسات العُقد.
// تعدّل إيه فين: تمارين جديدة أو التوصيلات الصحيحة: من هنا؛ لوحة الرسم نفسها في training_page.
// بيعتمد على: dart:math وdart:ui — وبيستخدمه training_page.

// training.dart — منطق التدريب التفاعلي (دوال نقية قابلة للاختبار)
// التدريب مش صور ثابتة: المستخدم يوصّل الأسلاك بنفسه — يضغط على
// طرف ثم على الطرف الثاني، والتطبيق يتحقق من كل توصيلة فوراً.
// العقد (nodes) بإحداثيات نسبية 0..1 داخل لوحة الرسم.
import 'dart:math' as math;
import 'dart:ui';

/// طرف واحد في تمرين التوصيل (مصدر، مفتاح، لمبة، قاطع...).
class WireNode {
  const WireNode({
    required this.id,
    required this.label,
    required this.x,
    required this.y,
  });
  final String id;
  final String label;

  /// الإحداثيات النسبية داخل لوحة التدريب (0..1).
  final double x;
  final double y;
}

/// زوج توصيلة متوقع (طرفان يُوصَّلان بسلك).
typedef WirePair = (String, String);

/// تمرين توصيل كامل.
class WireExercise {
  const WireExercise({
    required this.id,
    required this.title,
    required this.desc,
    required this.nodes,
    required this.expected,
    required this.hint,
  });
  final String id;
  final String title;
  final String desc;
  final List<WireNode> nodes;

  /// التوصيلات الصحيحة (كل زوج طرفين).
  final List<WirePair> expected;
  final String hint;
}

/// ترتيب زوج بشكل قياسي (الأصغر أولاً) عشان المقارنة.
String _pairKey(String a, String b) =>
    a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';

/// نتيجة فحص توصيلات المستخدم.
class WireCheck {
  const WireCheck({
    required this.correct,
    required this.wrong,
    required this.missing,
  });
  final int correct;
  final int wrong;
  final int missing;

  /// اكتمل التمرين (كل التوصيلات الصحيحة ولا خطأ)؟
  bool get isComplete => wrong == 0 && missing == 0 && correct > 0;
}

/// افحص توصيلات المستخدم مقابل المتوقع.
WireCheck checkWires(WireExercise ex, List<WirePair> made) {
  final expectedKeys = ex.expected.map((p) => _pairKey(p.$1, p.$2)).toSet();
  final madeKeys = made.map((p) => _pairKey(p.$1, p.$2)).toSet();
  final correct = madeKeys.intersection(expectedKeys).length;
  final wrong = madeKeys.difference(expectedKeys).length;
  final missing = expectedKeys.difference(madeKeys).length;
  return WireCheck(correct: correct, wrong: wrong, missing: missing);
}

/// هل الزوج ده صحيح في التمرين؟
bool isCorrectPair(WireExercise ex, String a, String b) {
  final key = _pairKey(a, b);
  return ex.expected
      .map((p) => _pairKey(p.$1, p.$2))
      .contains(key);
}

// ---------------------------------------------------------------------------
// راوتر الأسلاك (دوال نقية قابلة للاختبار) — إصلاح 1.4.1:
// الأسلاك القديمة كانت بتمشي من مركز العقدة لمركزها بخط منتصف ثابت،
// فكانت بتعدّي من تحت أشكال أجهزة تالتة (وتختفي وراها) وبتتداخل
// مع بعضها (سلكا المفتاحين على نفس الخط بالظبط).
// الراوتر الجديد: (أ) مسارات بتتفادى مستطيلات العقد التالتة،
// (ب) الأطراف تنتهي عند حافة شكل الجهاز مش مركزه،
// (ج) ممرات (lanes) للقطع المتطابقة عشان تبان خطين متوازيين.
// ---------------------------------------------------------------------------

/// أبعاد شكل الجهاز في اللوحة (مستطيل مدور) — مصدر واحد للرسام والراوتر.
const double wireNodeWidth = 52.0;
const double wireNodeHeight = 40.0;

/// هامش حول شكل الجهاز: الأسلاك لا تقترب منه (منطقة ممنوعة).
const double wireNodeClearance = 8.0;

/// إزاحة ممرات القطع المتطابقة (خطان متوازيان بدل خط واحد).
const double wireLaneOffset = 7.0;

/// مستطيل العقدة (شكل الجهاز) مع هامش الأمان — منطقة ممنوعة على الأسلاك.
Rect nodeObstacleRect(Offset center) => Rect.fromCenter(
      center: center,
      width: wireNodeWidth + wireNodeClearance * 2,
      height: wireNodeHeight + wireNodeClearance * 2,
    );

/// مستطيل شكل الجهاز نفسه (من غير هامش) — لفحص نهاية السلك عند الحافة.
Rect wireNodeRect(Offset center) => Rect.fromCenter(
      center: center,
      width: wireNodeWidth,
      height: wireNodeHeight,
    );

/// هل قطعة مستقيمة (أفقية أو عمودية) تتقاطع مع مستطيل؟
/// (المسارات كلها زوايا قائمة؛ أي قطعة مائلة تُفحص بالعيّنات.)
bool wireSegmentHitsRect(Offset a, Offset b, Rect rect) {
  if ((a.dy - b.dy).abs() < 0.5) {
    // أفقية.
    final y = a.dy;
    if (y < rect.top || y > rect.bottom) return false;
    final lo = math.min(a.dx, b.dx);
    final hi = math.max(a.dx, b.dx);
    return lo <= rect.right && hi >= rect.left;
  }
  if ((a.dx - b.dx).abs() < 0.5) {
    // عمودية.
    final x = a.dx;
    if (x < rect.left || x > rect.right) return false;
    final lo = math.min(a.dy, b.dy);
    final hi = math.max(a.dy, b.dy);
    return lo <= rect.bottom && hi >= rect.top;
  }
  // مائلة (لا تحدث في مساراتنا) — عيّنات على طولها.
  for (var i = 0; i <= 10; i++) {
    final p = Offset(
      a.dx + (b.dx - a.dx) * i / 10,
      a.dy + (b.dy - a.dy) * i / 10,
    );
    if (rect.contains(p)) return true;
  }
  return false;
}

/// عدد تقاطعات مسار (قائمة نقاط) مع مستطيلات العوائق.
int _countObstacleHits(List<Offset> pts, List<Rect> obstacles) {
  var hits = 0;
  for (var i = 0; i < pts.length - 1; i++) {
    for (final rect in obstacles) {
      if (wireSegmentHitsRect(pts[i], pts[i + 1], rect)) hits++;
    }
  }
  return hits;
}

/// طول مسار (مجموع أطوال قطعه).
double _polylineLength(List<Offset> pts) {
  var len = 0.0;
  for (var i = 0; i < pts.length - 1; i++) {
    len += (pts[i + 1] - pts[i]).distance;
  }
  return len;
}

/// أزل النقاط المكررة المتتالية من مسار.
List<Offset> _dedupePoints(List<Offset> pts) {
  final out = <Offset>[];
  for (final p in pts) {
    if (out.isEmpty || (out.last - p).distance > 0.5) out.add(p);
  }
  return out;
}

/// نقطة خروج السلك من حافة شكل الجهاز: من المركز في اتجاه
/// النقطة التالية — أفقياً من الحافة اليمنى/اليسرى، أو عمودياً
/// من الحافة العلوية/السفلية (حسب اتجاه أول قطعة).
Offset _edgePoint(Offset center, Offset toward) {
  final d = toward - center;
  if (d.dx.abs() >= d.dy.abs()) {
    if (d.dx == 0) return center;
    return Offset(
      center.dx + (d.dx > 0 ? wireNodeWidth / 2 : -wireNodeWidth / 2),
      center.dy,
    );
  }
  if (d.dy == 0) return center;
  return Offset(
    center.dx,
    center.dy + (d.dy > 0 ? wireNodeHeight / 2 : -wireNodeHeight / 2),
  );
}

/// قصّ طرفي مسار عند حافتي شكلي الجهاز (الأول والأخير).
List<Offset> _trimEndpoints(List<Offset> pts, Offset a, Offset b) {
  if (pts.length < 2) return pts;
  final out = List<Offset>.from(pts);
  out[0] = _edgePoint(a, pts[1]);
  out[out.length - 1] = _edgePoint(b, pts[pts.length - 2]);
  return _dedupePoints(out);
}

/// مرشّح مسار elbow واحد: أفقي-أولاً (خط منتصف عمودي عند midX)
/// أو عمودي-أولاً (خط منتصف أفقي عند midY)، مع إزاحة خط المنتصف.
/// يرجع null لو النقطتان متطابقتان.
List<Offset>? _candidatePoints(
  Offset a,
  Offset b,
  Size board,
  bool horizontalFirst,
  double shift,
) {
  if ((a - b).distance < 0.5) return null;
  if (horizontalFirst) {
    if ((a.dy - b.dy).abs() < 0.5) return <Offset>[a, b];
    var midX = (a.dx + b.dx) / 2 + shift;
    midX = midX.clamp(12.0, board.width - 12.0);
    return _dedupePoints(<Offset>[
      a,
      Offset(midX, a.dy),
      Offset(midX, b.dy),
      b,
    ]);
  }
  if ((a.dx - b.dx).abs() < 0.5) return <Offset>[a, b];
  var midY = (a.dy + b.dy) / 2 + shift;
  midY = midY.clamp(12.0, board.height - 12.0);
  return _dedupePoints(<Offset>[
    a,
    Offset(a.dx, midY),
    Offset(b.dx, midY),
    b,
  ]);
}

/// نقاط مسار سلك (زوايا قائمة) بين مركزين بال بكسل، بتتفادى
/// مستطيلات عقد تالتة: يجرّب اتجاهي الـ elbow (أفقي-أولاً /
/// عمودي-أولاً) وينقّل خط المنتصف (±24px بخطوات) لممر فاضي،
/// ويرجع أول مسار بلا أي تقاطع مع العوائق (الأقرب للطبيعي أولاً).
/// لو مفيش مسار نظيف، يرجع الأقل تقاطعاً (احتياطي — لا يحدث
/// في تماريننا). الأطراف تنتهي عند حافة شكل الجهاز مش مركزه.
/// [others] مراكز العقد التالتة (من غير الطرفين).
List<Offset> routeWirePoints(
  Offset a,
  Offset b,
  Size board,
  List<Offset> others,
) {
  final obstacles = others.map(nodeObstacleRect).toList();
  List<Offset>? fallback;
  var fallbackHits = 1 << 30;
  var fallbackLen = double.infinity;
  // خط المنتصف الطبيعي أولاً، ثم إزاحات متزايدة ±24px.
  for (var k = 0; k <= 8; k++) {
    final shifts = k == 0 ? <double>[0] : <double>[k * 24.0, -k * 24.0];
    for (final horizontalFirst in <bool>[true, false]) {
      for (final shift in shifts) {
        final candidate = _candidatePoints(
          a,
          b,
          board,
          horizontalFirst,
          shift,
        );
        if (candidate == null) continue;
        final trimmed = _trimEndpoints(candidate, a, b);
        final hits = _countObstacleHits(trimmed, obstacles);
        if (hits == 0) return trimmed;
        final len = _polylineLength(trimmed);
        if (hits < fallbackHits ||
            (hits == fallbackHits && len < fallbackLen)) {
          fallback = trimmed;
          fallbackHits = hits;
          fallbackLen = len;
        }
      }
    }
  }
  return fallback ?? <Offset>[a, b];
}

/// وصف قطعة من مسار (لتجميع المتطابقات في الممرات).
class _SegmentDesc {
  _SegmentDesc(this.wire, this.seg, this.horizontal, this.coord, this.lo,
      this.hi);
  final int wire;
  final int seg;
  final bool horizontal;
  final double coord;
  final double lo;
  final double hi;
}

/// أزح القطع المتطابقة (نفس الاتجاه ونفس الإحداثي وتداخل في
/// المدى) ±7px عشان تبان خطين متوازيين واضحين بدل خط واحد
/// فوق التاني. الإزاحة بتنقّل نقطتي القطعة عمودياً عليها؛
/// والنقطة المشتركة مع القطعة المجاورة بتنزلق على طولها
/// (الزوايا قائمة) فالمسار يفضل متصلاً. تُرجع قوائم جديدة.
/// (لو سلك واحد شارك بقطعتين مختلفتين في مجموعتين، ركنه
/// ممكن يميل بسيطاً — لا يحدث في تماريننا.)
List<List<Offset>> applyWireLanes(List<List<Offset>> wires) {
  final out = wires.map((w) => List<Offset>.from(w)).toList();
  // اجمع كل القطع (تجاهل الأقصر من 1px).
  final descs = <_SegmentDesc>[];
  for (var wi = 0; wi < out.length; wi++) {
    final pts = out[wi];
    for (var s = 0; s < pts.length - 1; s++) {
      final p = pts[s];
      final q = pts[s + 1];
      if ((q - p).distance < 1.0) continue;
      if ((p.dy - q.dy).abs() < 0.5) {
        descs.add(_SegmentDesc(
          wi,
          s,
          true,
          p.dy,
          math.min(p.dx, q.dx),
          math.max(p.dx, q.dx),
        ));
      } else if ((p.dx - q.dx).abs() < 0.5) {
        descs.add(_SegmentDesc(
          wi,
          s,
          false,
          p.dx,
          math.min(p.dy, q.dy),
          math.max(p.dy, q.dy),
        ));
      }
    }
  }
  // اتحاد القطع المتطابقة المتداخلة (من أسلاك مختلفة) في مجموعات.
  final parent = List<int>.generate(descs.length, (i) => i);
  int find(int x) {
    while (parent[x] != x) {
      parent[x] = parent[parent[x]];
      x = parent[x];
    }
    return x;
  }

  void union(int x, int y) {
    parent[find(x)] = find(y);
  }

  for (var i = 0; i < descs.length; i++) {
    for (var j = i + 1; j < descs.length; j++) {
      final d1 = descs[i];
      final d2 = descs[j];
      if (d1.wire == d2.wire) continue;
      if (d1.horizontal != d2.horizontal) continue;
      if ((d1.coord - d2.coord).abs() >= 1.0) continue;
      // تداخل في المدى بأكثر من 1px؟
      if (math.min(d1.hi, d2.hi) - math.max(d1.lo, d2.lo) <= 1.0) continue;
      union(i, j);
    }
  }
  final groups = <int, List<_SegmentDesc>>{};
  for (var i = 0; i < descs.length; i++) {
    groups.putIfAbsent(find(i), () => <_SegmentDesc>[]).add(descs[i]);
  }
  for (final group in groups.values) {
    if (group.length < 2) continue;
    // ترتيب ثابت (سلك ثم قطعة) عشان الإزاحة حتمية.
    group.sort((x, y) {
      final c = x.wire.compareTo(y.wire);
      return c != 0 ? c : x.seg.compareTo(y.seg);
    });
    final n = group.length;
    for (var k = 0; k < n; k++) {
      // n=2 → -7/+7؛ n=3 → -14/0/+14 (تباعد 14px بين الممرات).
      final offset = (k - (n - 1) / 2) * 2 * wireLaneOffset;
      if (offset == 0) continue;
      final d = group[k];
      final pts = out[d.wire];
      if (d.horizontal) {
        pts[d.seg] = pts[d.seg].translate(0, offset);
        pts[d.seg + 1] = pts[d.seg + 1].translate(0, offset);
      } else {
        pts[d.seg] = pts[d.seg].translate(offset, 0);
        pts[d.seg + 1] = pts[d.seg + 1].translate(offset, 0);
      }
    }
  }
  return out;
}

/// مسارات مجموعة أسلاك في تمرين (بالترتيب نفسه): كل سلك
/// يُوجَّه متفادياً العقد التالتة، وبعدين تُطبَّق الممرات على
/// المجموعة كلها. الزوج اللي طرفه مش موجود يرجع مساراً فارغاً
/// (يتخطاه الرسام) عشان الترتيب يفضل مطابقاً للأزواج.
List<List<Offset>> routeExerciseWires(
  WireExercise ex,
  List<WirePair> pairs,
  Size size,
) {
  final centers = <String, Offset>{
    for (final n in ex.nodes) n.id: Offset(n.x * size.width, n.y * size.height),
  };
  final routed = <List<Offset>>[];
  for (final pair in pairs) {
    final a = centers[pair.$1];
    final b = centers[pair.$2];
    if (a == null || b == null) {
      routed.add(<Offset>[]);
      continue;
    }
    final others = ex.nodes
        .where((n) => n.id != pair.$1 && n.id != pair.$2)
        .map((n) => centers[n.id]!)
        .toList();
    routed.add(routeWirePoints(a, b, size, others));
  }
  return applyWireLanes(routed);
}

/// تمارين التوصيل المتاحة.
final List<WireExercise> wireExercises = <WireExercise>[
  const WireExercise(
    id: 'lamp-switch',
    title: 'وصّل لمبة بمفتاح',
    desc:
        'الفاز يدخل المفتاح، والمفتاح يخرج للمبة، واللمبة ترجع للنيوترال، والأرضي يوصل لجسم اللمبة.',
    nodes: <WireNode>[
      WireNode(id: 'L', label: 'فاز (L)', x: 0.15, y: 0.2),
      WireNode(id: 'N', label: 'نيوترال (N)', x: 0.15, y: 0.8),
      WireNode(id: 'E', label: 'أرضي (E)', x: 0.15, y: 0.5),
      WireNode(id: 'sw-in', label: 'مفتاح دخول', x: 0.5, y: 0.2),
      WireNode(id: 'sw-out', label: 'مفتاح خروج', x: 0.5, y: 0.45),
      WireNode(id: 'lamp-in', label: 'لمبة دخول', x: 0.85, y: 0.2),
      WireNode(id: 'lamp-out', label: 'لمبة خروج', x: 0.85, y: 0.8),
      WireNode(id: 'lamp-e', label: 'لمبة أرضي', x: 0.85, y: 0.5),
    ],
    expected: <WirePair>[
      ('L', 'sw-in'),
      ('sw-out', 'lamp-in'),
      ('lamp-out', 'N'),
      ('E', 'lamp-e'),
    ],
    hint: 'ابدأ من الفاز للمفتاح، ثم من المفتاح للمبة، ثم ارجع بالنيوترال.',
  ),
  const WireExercise(
    id: 'two-way',
    title: 'لمبة بمفتاحين (ديفاتير)',
    desc:
        'مفتاحا الديفاتير يتبادلان السلكين الوسيطين، واللمبة بين المفتاح الثاني والنيوترال.',
    nodes: <WireNode>[
      // الأعمدة موزعة (مصادر 0.10، مفتاح1 0.36، مفتاح2 0.64، لمبة 0.90)
      // والصفوف متباعدة عمودياً عشان التسميات تحت الأشكال متتداخلش.
      WireNode(id: 'L', label: 'فاز (L)', x: 0.10, y: 0.16),
      WireNode(id: 'N', label: 'نيوترال (N)', x: 0.10, y: 0.78),
      WireNode(id: 's1-in', label: 'مفتاح 1 دخول', x: 0.36, y: 0.16),
      WireNode(id: 's1-a', label: 'مفتاح 1 أ', x: 0.36, y: 0.48),
      WireNode(id: 's1-b', label: 'مفتاح 1 ب', x: 0.36, y: 0.80),
      WireNode(id: 's2-a', label: 'مفتاح 2 أ', x: 0.64, y: 0.48),
      WireNode(id: 's2-b', label: 'مفتاح 2 ب', x: 0.64, y: 0.80),
      WireNode(id: 's2-out', label: 'مفتاح 2 خروج', x: 0.64, y: 0.16),
      WireNode(id: 'lamp-in', label: 'لمبة دخول', x: 0.90, y: 0.16),
      WireNode(id: 'lamp-out', label: 'لمبة خروج', x: 0.90, y: 0.78),
    ],
    expected: <WirePair>[
      ('L', 's1-in'),
      ('s1-a', 's2-a'),
      ('s1-b', 's2-b'),
      ('s2-out', 'lamp-in'),
      ('lamp-out', 'N'),
    ],
    hint: 'الفاز يدخل المفتاح الأول، والسلكان الوسيطان بين المفتاحين، والخروج للمبة.',
  ),
  const WireExercise(
    id: 'socket-earth',
    title: 'وصّل مأخذ (بريزة) مع التأريض',
    desc:
        'الفاز والنيوترال والأرضي — كل واحد في مكانه الصح في البريزة، والأرضي إلزامي.',
    nodes: <WireNode>[
      WireNode(id: 'L', label: 'فاز (L)', x: 0.15, y: 0.2),
      WireNode(id: 'N', label: 'نيوترال (N)', x: 0.15, y: 0.55),
      WireNode(id: 'E', label: 'أرضي (E)', x: 0.15, y: 0.85),
      WireNode(id: 'so-L', label: 'بريزة فاز', x: 0.85, y: 0.2),
      WireNode(id: 'so-N', label: 'بريزة نيوترال', x: 0.85, y: 0.55),
      WireNode(id: 'so-E', label: 'بريزة أرضي', x: 0.85, y: 0.85),
    ],
    expected: <WirePair>[
      ('L', 'so-L'),
      ('N', 'so-N'),
      ('E', 'so-E'),
    ],
    hint: 'كل سلك لمكانه المطابق في البريزة — والأرضي لا يُستغنى عنه أبداً.',
  ),
  const WireExercise(
    id: 'mcb-board',
    title: 'وصّل قاطع MCB في اللوحة',
    desc:
        'الفاز يدخل القاطع من فوق، ويخرج من تحت للدائرة، والنيوترال على البارة.',
    nodes: <WireNode>[
      WireNode(id: 'L', label: 'فاز رئيسي', x: 0.15, y: 0.2),
      WireNode(id: 'N', label: 'نيوترال بارة', x: 0.15, y: 0.8),
      WireNode(id: 'mcb-in', label: 'قاطع دخول', x: 0.5, y: 0.2),
      WireNode(id: 'mcb-out', label: 'قاطع خروج', x: 0.5, y: 0.55),
      WireNode(id: 'cir', label: 'دائرة الإنارة', x: 0.88, y: 0.55),
      WireNode(id: 'cir-n', label: 'دائرة نيوترال', x: 0.88, y: 0.8),
    ],
    expected: <WirePair>[
      ('L', 'mcb-in'),
      ('mcb-out', 'cir'),
      ('cir-n', 'N'),
    ],
    hint: 'دخول القاطع من فوق دائماً، والخروج من تحت للدائرة.',
  ),
];

/// سؤال اختبار برسوم (اختر التوصيلة الصحيحة).
class TrainingQuizQuestion {
  const TrainingQuizQuestion({
    required this.q,
    required this.options,
    required this.answer,
    required this.explain,
  });
  final String q;
  final List<String> options;
  final int answer;
  final String explain;
}

/// أسئلة «اختر التوصيلة الصحيحة».
const List<TrainingQuizQuestion> trainingQuiz = <TrainingQuizQuestion>[
  TrainingQuizQuestion(
    q: 'لمبة لا تضيء، والمفتاح سليم — أول حاجة تفحصها؟',
    options: <String>[
      'تتأكد أن الفاز واصل للمفتاح والنيوترال واصل للمبة',
      'تغيّر اللمبة فوراً من غير فحص',
      'تزود مقطع السلك',
    ],
    answer: 0,
    explain: 'افصل التيار أولاً، ثم قِس وجود الجهد عند المفتاح وعند اللمبة.',
  ),
  TrainingQuizQuestion(
    q: 'أي توصيلة صحيحة للبريزة؟',
    options: <String>[
      'فاز ونيوترال فقط من غير أرضي',
      'فاز ونيوترال وأرضي — كل سلك في مكانه',
      'أرضي مكان الفاز',
    ],
    answer: 1,
    explain: 'البريزة لازم تأريض — جهاز من غير أرضي مش آمن حتى مع وجود RCD.',
  ),
  TrainingQuizQuestion(
    q: 'القاطع بيفصل كل ما تشغّل السخان — السبب الأقرب؟',
    options: <String>[
      'تيار السخان أكبر من أمبيرية القاطع أو السلك',
      'المفتاح بعيد عن السخان',
      'لون السلك مش مناسب',
    ],
    answer: 0,
    explain: 'احسب تيار السخان، وتأكد أن Ib ≤ In ≤ Iz قبل ما تغيّر القاطع.',
  ),
  TrainingQuizQuestion(
    q: 'في الديفاتير، السلكان الوسيطان بين المفتاحين وظيفتهما؟',
    options: <String>[
      'تغذية اللمبة مباشرة',
      'تبادل المسار بين المفتاحين عشان أي مفتاح يشغّل ويطفي',
      'تأريض المفتاحين',
    ],
    answer: 1,
    explain: 'الديفاتير يخليك تشغّل وتطفي اللمبة من مكانين مختلفين.',
  ),
];

/// مسافة بين نقطتين (لأي حسابات هندسية مستقبلية في التدريب).
