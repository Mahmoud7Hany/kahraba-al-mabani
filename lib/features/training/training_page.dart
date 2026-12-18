// ══ training_page.dart — التدريب العملي ══
// بيعمل إيه: لوحة توصيل الأسلاك (سحب وضغط)، تحقق فوري من كل توصيلة، واختبار قصير بعد التمرين.
// أهم اللي جواه: TrainingPage وWireExerciseScreen و_WireBoardPainter وTrainingQuizScreen.
// تعدّل إيه فين: شكل اللوحة والرسم: من هنا؛ التوصيلات الصحيحة والتحقق في core/training.dart.
// بيعتمد على: core/training.dart وapp_state.

// training_page.dart — التدريب التفاعلي
// المستخدم يوصّل الأسلاك بنفسه: يضغط على طرف ثم على الطرف الثاني،
// أو يسحب من طرف لطرف، والتطبيق يتحقق من كل توصيلة فوراً
// (صح بعلامة صح / غلط بعلامة غلط)، مع تلميح وزر تحقق وإعادة
// وزر لعرض الحل. وأسئلة «اختر التوصيلة الصحيحة».
// النتائج تتحفظ (SharedPreferences).
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/training.dart';
import '../../app/ui.dart';
import '../../core/counts.dart';

/// صفحة قائمة التدريب.
class TrainingPage extends StatelessWidget {
  const TrainingPage({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'التدريب التفاعلي'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          Card(
            color: AppColors.infoBg(context),
            child: ListTile(
              leading: const Icon(Icons.sports_esports,
                  color: AppColors.primary),
              title: const Text('تدرّب بإيدك — مش مجرد صور'),
              subtitle: Text(
                'وصّل الأسلاك بنفسك: اضغط على طرف ثم على الطرف الثاني. متوسط نتيجتك: ${state.averageTrainingScore.toStringAsFixed(0)}%',
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'تمارين توصيل الأسلاك',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...wireExercises.map((ex) {
            final best = state.trainingScore(ex.id);
            return Card(
              child: ListTile(
                leading: const Icon(Icons.cable, color: AppColors.primary),
                title: Text(ex.title),
                subtitle: Text(
                  '${ex.desc}\n${best == null ? 'لم تُحل بعد' : 'أفضل نتيجة: ${best.toStringAsFixed(0)}%'}',
                ),
                isThreeLine: true,
                trailing: const TrailingChevron(size: 16),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => WireExerciseScreen(
                      exercise: ex,
                      state: state,
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 20),
          const Text(
            'اختر التوصيلة الصحيحة',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.quiz, color: AppColors.amber),
              title: const Text('أسئلة برسوم التوصيل'),
              subtitle: Text(
                '${questionsPhrase(trainingQuiz.length)} — ${state.trainingScore('quiz') == null ? 'لم تُحل بعد' : 'أفضل نتيجة: ${state.trainingScore('quiz')!.toStringAsFixed(0)}%'}',
              ),
              trailing: const TrailingChevron(size: 16),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TrainingQuizScreen(state: state),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// ترتيب زوج بشكل قياسي (الأصغر أولاً) عشان المقارنة بلا اتجاه.
String _pairKey(String a, String b) =>
    a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';

/// هل الطرف ده نيوترال؟ (المصدر N أو طرف ينتهي بـ -n).
bool _isNeutralId(String id) =>
    id == 'N' || id.endsWith('-n') || id.endsWith('-N');

/// هل الطرف ده أرضي؟ (المصدر E أو طرف ينتهي بـ -e).
bool _isEarthId(String id) =>
    id == 'E' || id.endsWith('-e') || id.endsWith('-E');

/// لون سلك من طرف واحد (للمعاينة أثناء السحب).
Color _wireColorForSingle(String id) {
  if (_isNeutralId(id)) return const Color(0xFF1565C0);
  if (_isEarthId(id)) return const Color(0xFF388E3C);
  return const Color(0xFFC62828);
}

/// لون السلك بلون المصدر: فيه نيوترال → أزرق، فيه أرضي → أخضر،
/// غير كده → أحمر (فاز).
Color _wireBaseColor(String a, String b) {
  if (_isNeutralId(a) || _isNeutralId(b)) {
    return const Color(0xFF1565C0);
  }
  if (_isEarthId(a) || _isEarthId(b)) {
    return const Color(0xFF388E3C);
  }
  return const Color(0xFFC62828);
}

/// نقاط مسار السلك (زوايا قائمة): أفقي ← عمودي ← أفقي
/// لو المسافة الأفقية أكبر، وإلا عمودي ← أفقي ← عمودي.
List<Offset> _elbowPoints(Offset a, Offset b) {
  final dx = (b.dx - a.dx).abs();
  final dy = (b.dy - a.dy).abs();
  if (dx >= dy) {
    final midX = (a.dx + b.dx) / 2;
    return <Offset>[
      a,
      Offset(midX, a.dy),
      Offset(midX, b.dy),
      b,
    ];
  }
  final midY = (a.dy + b.dy) / 2;
  return <Offset>[
    a,
    Offset(a.dx, midY),
    Offset(b.dx, midY),
    b,
  ];
}

/// مسار سلك بزوايا قائمة وحواف مدورة (منحنيات quadratic عند الزوايا).
Path _elbowPath(Offset a, Offset b) => _pathFromPoints(_elbowPoints(a, b));

/// مسار من قائمة نقاط جاهزة (من الراوتر): زوايا قائمة وحواف مدورة.
Path _pathFromPoints(List<Offset> pts) {
  final path = Path();
  if (pts.isEmpty) return path;
  path.moveTo(pts[0].dx, pts[0].dy);
  for (var i = 1; i < pts.length - 1; i++) {
    final prev = pts[i - 1];
    final corner = pts[i];
    final next = pts[i + 1];
    final d1 = (corner - prev).distance;
    final d2 = (next - corner).distance;
    // نصف قطر الزاوية لا يتجاوز نصف أقصر قطعة مجاورة.
    final r = math.min(12.0, math.min(d1, d2) / 2);
    if (r <= 0.5) {
      path.lineTo(corner.dx, corner.dy);
      continue;
    }
    final dir1 = (corner - prev) / d1;
    final dir2 = (next - corner) / d2;
    final p1 = corner - dir1 * r;
    final p2 = corner + dir2 * r;
    path.lineTo(p1.dx, p1.dy);
    path.quadraticBezierTo(corner.dx, corner.dy, p2.dx, p2.dy);
  }
  path.lineTo(pts.last.dx, pts.last.dy);
  return path;
}

/// ارسم مساراً متقطعاً (مقاطع يدوية) — للسلك الغلط وسلك الحل والمعاينة.
void _drawDashedPath(Canvas canvas, Path path, Paint paint) {
  const dash = 10.0;
  const gap = 7.0;
  for (final metric in path.computeMetrics()) {
    var dist = 0.0;
    while (dist < metric.length) {
      final end = math.min(dist + dash, metric.length);
      canvas.drawPath(metric.extractPath(dist, end), paint);
      dist += dash + gap;
    }
  }
}

/// نقطة منتصف المسار (لمكان شارة الصح/الغلط).
Offset _pathMidpoint(Path path) {
  for (final metric in path.computeMetrics()) {
    final tangent = metric.getTangentForOffset(metric.length / 2);
    if (tangent != null) return tangent.position;
  }
  return Offset.zero;
}

/// مسافة نقطة من قطعة مستقيمة (بال بكسل) — لحذف السلك بالضغط عليه.
double _pointSegmentDistance(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
  if (lenSq == 0) return (p - a).distance;
  var t = ((p - a).dx * ab.dx + (p - a).dy * ab.dy) / lenSq;
  t = t.clamp(0.0, 1.0);
  final closest = a + ab * t;
  return (p - closest).distance;
}

/// شاشة تمرين توصيل واحد: لوحة عقد وأسلاك يرسمها المستخدم.
class WireExerciseScreen extends StatefulWidget {
  const WireExerciseScreen({
    super.key,
    required this.exercise,
    required this.state,
  });
  final WireExercise exercise;
  final AppState state;

  @override
  State<WireExerciseScreen> createState() => _WireExerciseScreenState();
}

class _WireExerciseScreenState extends State<WireExerciseScreen> {
  final List<WirePair> _made = <WirePair>[];
  String? _selectedId;
  String _message =
      'اضغط على طرف ثم على الطرف الثاني، أو اسحب من طرف لطرف، لتوصيلهما.';

  /// إظهار الحل (التوصيلات المتوقعة الناقصة كأسلاك متقطعة) أم لا.
  bool _showSolution = false;

  /// حالة السحب: الطرف اللي بدأ منه، وموضع الإصبع الحالي بالبكسل.
  String? _dragFromId;
  Offset? _dragCurrent;
  Offset? _dragStartPos;
  bool _dragMoved = false;

  /// مقاس اللوحة (من LayoutBuilder) لتحويل إحداثيات المؤشر.
  Size? _boardSize;

  WireCheck get _check => checkWires(widget.exercise, _made);

  WireNode? _nodeById(String id) {
    for (final n in widget.exercise.nodes) {
      if (n.id == id) return n;
    }
    return null;
  }

  /// أقرب عقدة لنقطة بالبكسل (عتبة 0.16 في الإحداثيات النسبية).
  WireNode? _nearestNode(Offset local, Size size) {
    final rx = local.dx / size.width;
    final ry = local.dy / size.height;
    WireNode? nearest;
    var best = 0.16;
    for (final node in widget.exercise.nodes) {
      final d = math.sqrt(math.pow(node.x - rx, 2) + math.pow(node.y - ry, 2));
      if (d < best) {
        best = d;
        nearest = node;
      }
    }
    return nearest;
  }

  /// كوّن زوج توصيلة (منع التكرار، رسالة صح/غلط، حفظ النتيجة عند الاكتمال).
  void _addPair(String aId, String bId) {
    setState(() {
      final pair = (aId, bId);
      final exists = _made.any((p) =>
          (p.$1 == pair.$1 && p.$2 == pair.$2) ||
          (p.$1 == pair.$2 && p.$2 == pair.$1));
      if (!exists) {
        _made.add(pair);
        if (isCorrectPair(widget.exercise, pair.$1, pair.$2)) {
          _message = 'صح! التوصيلة دي مظبوطة.';
        } else {
          _message =
              'التوصيلة دي غلط (بالأحمر) — اضغط على السلك لحذفه وراجع التلميح.';
        }
      }
      _selectedId = null;
      if (_check.isComplete) {
        widget.state.saveTrainingScore(widget.exercise.id, 100);
        _message = 'ممتاز! أكملت التمرين كله صح.';
      }
    });
  }

  /// ضغطة على عقدة: اختيار / إلغاء اختيار / إكمال زوج مع المختارة.
  void _handleNodeTap(String nodeId) {
    final node = _nodeById(nodeId);
    if (node == null) return;
    if (_selectedId == null) {
      setState(() {
        _selectedId = nodeId;
        _message = 'اخترت «${node.label}» — اضغط الآن على الطرف الثاني.';
      });
    } else if (_selectedId == nodeId) {
      setState(() {
        _selectedId = null;
        _message = 'ألغيت الاختيار.';
      });
    } else {
      _addPair(_selectedId!, nodeId);
    }
  }

  /// حذف سلك بالضغط عليه في أي نقطة على طوله (مسافة نقطة-لقطعة ~16px).
  /// يستخدم نفس مسارات الراوتر (بعد الممرات) اللي اترسم بيها السلك.
  void _tryDeleteWireAt(Offset local, Size size) {
    final paths = routeExerciseWires(widget.exercise, _made, size);
    for (var i = 0; i < _made.length; i++) {
      final pts = paths[i];
      var minD = double.infinity;
      for (var s = 0; s < pts.length - 1; s++) {
        minD = math.min(minD, _pointSegmentDistance(local, pts[s], pts[s + 1]));
      }
      if (minD < 16) {
        setState(() {
          _made.removeAt(i);
          _message = 'تم حذف السلك — جرّب توصيلة تانية.';
        });
        return;
      }
    }
  }

  /// أول زوج صحيح ناقص (بالترتيب في expected) — للتلميح خطوة بخطوة.
  String? _nextStepText() {
    if (_check.isComplete) return null;
    final madeKeys = _made.map((p) => _pairKey(p.$1, p.$2)).toSet();
    for (final pair in widget.exercise.expected) {
      if (madeKeys.contains(_pairKey(pair.$1, pair.$2))) continue;
      final a = _nodeById(pair.$1);
      final b = _nodeById(pair.$2);
      if (a == null || b == null) continue;
      return 'الخطوة التالية: وصّل «${a.label}» بـ «${b.label}»';
    }
    return null;
  }

  void _cancelDrag() {
    if (_dragFromId == null && _dragCurrent == null) return;
    setState(() {
      _dragFromId = null;
      _dragCurrent = null;
      _dragStartPos = null;
      _dragMoved = false;
    });
  }

  /// نزول المؤشر: لو قرب عقدة يبدأ سحباً (أو ضغطة محتملة).
  void _onPointerDown(Offset local) {
    final size = _boardSize;
    if (size == null) return;
    _dragStartPos = local;
    _dragMoved = false;
    final node = _nearestNode(local, size);
    if (node != null) {
      setState(() {
        _dragFromId = node.id;
        _dragCurrent = local;
      });
    } else {
      _dragFromId = null;
      _dragCurrent = null;
    }
  }

  /// حركة المؤشر: تحديث سلك المعاينة، وتسجيل أن الحركة سحب لا ضغطة.
  void _onPointerMove(Offset local) {
    if (_dragFromId == null) return;
    if (_dragStartPos != null &&
        (local - _dragStartPos!).distance > 10) {
      _dragMoved = true;
    }
    setState(() => _dragCurrent = local);
  }

  /// رفع المؤشر: إنهاء السحب بتكوين زوج، أو ضغطة اختيار/إلغاء/حذف.
  void _onPointerUp(Offset local) {
    final size = _boardSize;
    if (size == null) return;
    final fromId = _dragFromId;
    final moved = _dragMoved;
    final startPos = _dragStartPos;
    _dragFromId = null;
    _dragCurrent = null;
    _dragStartPos = null;
    _dragMoved = false;
    if (fromId != null) {
      if (moved) {
        // سحب: لو انتهى قرب عقدة تانية يكوّن الزوج.
        final target = _nearestNode(local, size);
        if (target != null && target.id != fromId) {
          _addPair(fromId, target.id);
        } else {
          setState(() {});
        }
        return;
      }
      // ضغطة على نفس العقدة بدون حركة: اختيار/إلغاء زي قبل.
      _handleNodeTap(fromId);
      return;
    }
    // ضغطة على مساحة فاضية (بدون حركة): جرّب حذف سلك تحتها.
    if (startPos != null && (local - startPos).distance < 12) {
      _tryDeleteWireAt(local, size);
    }
  }

  /// زر مضغوط بأيقونة ونص قصير (عشان الأربعة أزرار تتسع في صف واحد).
  Widget _boardButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool primary = false,
  }) {
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Icon(icon, size: 16),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
    if (primary) {
      return ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4),
        ),
        child: child,
      );
    }
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final check = _check;
    final nextStep = _nextStepText();
    // معاينة السحب: من مركز عقدة البداية لموضع الإصبع.
    Offset? previewFrom;
    Color? previewColor;
    if (_dragFromId != null &&
        _dragCurrent != null &&
        _boardSize != null) {
      final from = _nodeById(_dragFromId!);
      if (from != null) {
        previewFrom = Offset(
          from.x * _boardSize!.width,
          from.y * _boardSize!.height,
        );
        previewColor = _wireColorForSingle(from.id);
      }
    }
    return Scaffold(
      appBar: BrandAppBar(showBack: true, title: widget.exercise.title),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          Text(widget.exercise.desc, style: const TextStyle(height: 1.6)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final height = width * 0.75;
                  _boardSize = Size(width, height);
                  return Listener(
                    // Listener (مش GestureDetector) عشان السحب لا يتصارع
                    // مع سكرول الـ ListView.
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) => _onPointerDown(e.localPosition),
                    onPointerMove: (e) => _onPointerMove(e.localPosition),
                    onPointerUp: (e) => _onPointerUp(e.localPosition),
                    onPointerCancel: (_) => _cancelDrag(),
                    child: SizedBox(
                      width: width,
                      height: height,
                      child: CustomPaint(
                        painter: _WireBoardPainter(
                          exercise: widget.exercise,
                          made: _made,
                          // أثناء السحب يبان الطرف اللي بدأنا منه مختاراً.
                          selectedId: _selectedId ?? _dragFromId,
                          dark: Theme.of(context).brightness ==
                              Brightness.dark,
                          showSolution: _showSolution,
                          previewFrom: previewFrom,
                          previewTo: _dragCurrent,
                          previewColor: previewColor,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: check.isComplete
                ? AppColors.successBg(context)
                : AppColors.infoBg(context),
            child: ListTile(
              isThreeLine: true,
              leading: Icon(
                check.isComplete ? Icons.check_circle : Icons.info,
                color: check.isComplete
                    ? AppColors.success
                    : AppColors.primary,
              ),
              title: Text(_message),
              subtitle: Text(
                // «2 من 4» — صيغة عربية لا تتعكس.
                'توصيلات صحيحة: ${check.correct} من ${widget.exercise.expected.length} · غلط: ${check.wrong} · ناقص: ${check.missing}'
                '${nextStep == null ? '' : '\n$nextStep'}',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _boardButton(
                  icon: Icons.lightbulb,
                  label: 'تلميح',
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('تلميح'),
                      content: Text(widget.exercise.hint),
                      actions: <Widget>[
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('فهمت'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _boardButton(
                  icon: Icons.refresh,
                  label: 'إعادة',
                  onPressed: () => setState(() {
                    _made.clear();
                    _selectedId = null;
                    _message =
                        'بدأت من جديد — اضغط على طرف ثم الطرف الثاني، أو اسحب من طرف لطرف.';
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _boardButton(
                  icon: Icons.visibility,
                  label: _showSolution ? 'إخفاء الحل' : 'اعرض الحل',
                  onPressed: () => setState(() {
                    _showSolution = !_showSolution;
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _boardButton(
                  icon: Icons.check,
                  label: 'تحقق',
                  primary: true,
                  onPressed: () {
                    final c = _check;
                    final score = widget.exercise.expected.isEmpty
                        ? 0.0
                        : c.correct / widget.exercise.expected.length * 100;
                    widget.state.saveTrainingScore(
                        widget.exercise.id, score);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          c.isComplete
                              ? 'ممتاز! التمرين كامل صح.'
                              : 'صح ${c.correct} من ${widget.exercise.expected.length} — كمّل الباقي.',
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'الألوان: الفاز أحمر · النيوترال أزرق · الأرضي أخضر · علامة الصح للتوصيلة الصحيحة وعلامة الغلط للغلط — اضغط على أي سلك لحذفه، أو اسحب من طرف لطرف',
            style: TextStyle(fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }
}

/// رسّام لوحة التوصيل: أشكال الأجهزة والأسلاك (زوايا قائمة) والحل والمعاينة.
class _WireBoardPainter extends CustomPainter {
  _WireBoardPainter({
    required this.exercise,
    required this.made,
    required this.selectedId,
    required this.dark,
    this.showSolution = false,
    this.previewFrom,
    this.previewTo,
    this.previewColor,
  });
  final WireExercise exercise;
  final List<WirePair> made;
  final String? selectedId;
  final bool dark;

  /// إظهار التوصيلات المتوقعة الناقصة كأسلاك متقطعة كهرمانية باهتة.
  final bool showSolution;

  /// سلك المعاينة أثناء السحب (من مركز عقدة البداية لإصبع المستخدم).
  final Offset? previewFrom;
  final Offset? previewTo;
  final Color? previewColor;

  Color _nodeColor(String id) {
    if (id == 'L') return const Color(0xFFB71C1C);
    if (id == 'N') return const Color(0xFF1565C0);
    if (id == 'E') return const Color(0xFF7CB342);
    if (id.startsWith('so-E') || id.endsWith('-e')) {
      return const Color(0xFF7CB342);
    }
    return const Color(0xFFFFB300);
  }

  /// شارة منتصف السلك: علامة صح (خطان) أو غلط (خطان متقاطعان)
  /// مرسومة بخطوط Canvas داخل دائرة صغيرة — مش حروف (CanvasKit).
  /// الشارة نفسها بتوضّح أن السلك قابل للحذف بالضغط عليه.
  void _drawWireBadge(Canvas canvas, Offset center, bool correct) {
    final color =
        correct ? const Color(0xFF2E7D32) : const Color(0xFFC62828);
    // دائرة بيضاء بحد ملوّن عشان تبان في الوضعين الفاتح والليلي.
    canvas.drawCircle(center, 10, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      10,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (correct) {
      // علامة صح: خطان.
      final path = Path()
        ..moveTo(center.dx - 4.5, center.dy + 0.5)
        ..lineTo(center.dx - 1, center.dy + 4)
        ..lineTo(center.dx + 5, center.dy - 3.5);
      canvas.drawPath(path, paint);
    } else {
      // علامة غلط: خطان متقاطعان.
      canvas.drawLine(
        center + const Offset(-3.5, -3.5),
        center + const Offset(3.5, 3.5),
        paint,
      );
      canvas.drawLine(
        center + const Offset(-3.5, 3.5),
        center + const Offset(3.5, -3.5),
        paint,
      );
    }
  }

  /// رمز الجهاز داخل المستطيل، مرسوم بخطوط Canvas (مش إيموجي ومش نص).
  void _drawNodeIcon(Canvas canvas, String id) {
    final white = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final whiteFill = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    if (id == 'L' || id == 'N' || id == 'E') {
      // المصدر: حرف واحد أبيض عريض — TextPainter بحرف واحد آمن في CanvasKit.
      final span = TextSpan(
        text: id,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      );
      final tp = TextPainter(
        text: span,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    } else if (id.startsWith('sw-') ||
        id.startsWith('s1-') ||
        id.startsWith('s2-')) {
      // مفتاح مفتوح: خط أفقي (ثابت) + خط مائل (متحرك) + نقطتا تلامس.
      canvas.drawLine(const Offset(-14, 8), const Offset(14, 8), white);
      canvas.drawLine(const Offset(-14, 8), const Offset(10, -10), white);
      canvas.drawCircle(const Offset(-14, 8), 2.5, whiteFill);
      canvas.drawCircle(const Offset(14, 8), 2.5, whiteFill);
    } else if (id.startsWith('lamp-')) {
      // لمبة: دائرة + أشعة قصيرة حولها.
      canvas.drawCircle(const Offset(0, 1), 9, white);
      for (final deg in <double>[-90, -150, -30, 180, 0]) {
        final rad = deg * math.pi / 180;
        final dir = Offset(math.cos(rad), math.sin(rad));
        final from = const Offset(0, 1) + dir * 12;
        final to = const Offset(0, 1) + dir * 16;
        canvas.drawLine(from, to, white);
      }
    } else if (id.startsWith('so-')) {
      // بريزة: نقطتان فوق + نقطة أرضي صغيرة تحت.
      canvas.drawCircle(const Offset(-7, -5), 3.2, whiteFill);
      canvas.drawCircle(const Offset(7, -5), 3.2, whiteFill);
      canvas.drawCircle(const Offset(0, 10), 2.5, whiteFill);
    } else if (id.startsWith('mcb-')) {
      // قاطع: مستطيل صغير + خط عمودي (مفتاح القاطع).
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: 20,
            height: 24,
          ),
          const Radius.circular(3),
        ),
        white,
      );
      canvas.drawLine(const Offset(0, -12), const Offset(0, 12), white);
    } else if (id.startsWith('cir')) {
      // دائرة: دائرة صغيرة بخط متعرج جواها.
      canvas.drawCircle(Offset.zero, 10, white);
      final zig = Path()
        ..moveTo(-7, 2)
        ..lineTo(-3.5, -4)
        ..lineTo(0, 4)
        ..lineTo(3.5, -4)
        ..lineTo(7, 2);
      canvas.drawPath(zig, white);
    } else {
      // أي طرف تاني: دائرة صغيرة.
      canvas.drawCircle(Offset.zero, 8, white);
    }
  }

  /// ارسم عقدة واحدة كشكل جهاز (مستطيل مدور 52×40) مع رمزها وتسميتها.
  void _drawNode(Canvas canvas, WireNode node, Size size) {
    final center = Offset(node.x * size.width, node.y * size.height);
    final selected = node.id == selectedId;
    // العقدة المختارة تكبر بسيطاً (الأبعاد من ثوابت الراوتر).
    final scale = selected ? 1.08 : 1.0;
    final w = wireNodeWidth * scale;
    final h = wireNodeHeight * scale;
    final rect = Rect.fromCenter(center: center, width: w, height: h);
    final color = _nodeColor(node.id);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(10)),
      Paint()..color = color,
    );
    // حد فاتح في الليلي (وغامق خفيف في الفاتح) عشان الشكل يبان.
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(10)),
      Paint()
        ..color = dark ? Colors.white54 : Colors.black26
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke,
    );
    if (selected) {
      // إطار كهرماني سميك حول العقدة المختارة.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.inflate(4),
          const Radius.circular(13),
        ),
        Paint()
          ..color = const Color(0xFFFFB300)
          ..strokeWidth = 3.5
          ..style = PaintingStyle.stroke,
      );
    }
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    _drawNodeIcon(canvas, node.id);
    canvas.restore();
    // التسمية تحت الشكل بخط 11 وبعرض أقصى 90px عشان متتداخلش.
    final span = TextSpan(
      text: node.label,
      style: TextStyle(
        color: dark ? const Color(0xFFEDEDED) : const Color(0xFF1A1A1A),
        fontSize: 11,
        fontWeight: FontWeight.bold,
      ),
    );
    final tp = TextPainter(
      text: span,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout(maxWidth: 90);
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy + h / 2 + 4),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    // كل الأسلاك (المرسومة + الحل الناقص) تُحسب مساراتها معاً
    // بالراوتر (بتتفادى مستطيلات العقد التالتة، والأطراف عند
    // حافة شكل الجهاز) وبالممرات (القطع المتطابقة تتباعد ±7px)،
    // عشان مفيش سلك يختفي ورا أيقونة ولا يتداخل مع سلك تاني.
    final madeKeys = made.map((p) => _pairKey(p.$1, p.$2)).toSet();
    final solutionPairs = showSolution
        ? exercise.expected
            .where((pair) => !madeKeys.contains(_pairKey(pair.$1, pair.$2)))
            .toList()
        : <WirePair>[];
    final allPairs = <WirePair>[...made, ...solutionPairs];
    final allPaths = routeExerciseWires(exercise, allPairs, size);
    // التوصيلات المتوقعة الناقصة (الحل): أسلاك متقطعة كهرمانية باهتة.
    if (solutionPairs.isNotEmpty) {
      final solutionPaint = Paint()
        ..color = const Color(0xFFFFB300).withOpacity(0.55)
        ..strokeWidth = 3.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      for (var i = made.length; i < allPairs.length; i++) {
        if (allPaths[i].isEmpty) continue;
        _drawDashedPath(canvas, _pathFromPoints(allPaths[i]), solutionPaint);
      }
    }
    // الأسلاك المرسومة (زوايا قائمة).
    for (var i = 0; i < made.length; i++) {
      final pair = made[i];
      final pts = allPaths[i];
      if (pts.isEmpty) continue;
      final correct = isCorrectPair(exercise, pair.$1, pair.$2);
      final path = _pathFromPoints(pts);
      if (correct) {
        // الصح: بلون المصدر (فاز أحمر / نيوترال أزرق / أرضي أخضر).
        canvas.drawPath(
          path,
          Paint()
            ..color = _wireBaseColor(pair.$1, pair.$2)
            ..strokeWidth = 4
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      } else {
        // الغلط: سلك أحمر متقطع.
        _drawDashedPath(
          canvas,
          path,
          Paint()
            ..color = const Color(0xFFC62828)
            ..strokeWidth = 4
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round,
        );
      }
      // شارة الصح/الغلط عند منتصف السلك (وتوضّح أنه قابل للحذف).
      _drawWireBadge(canvas, _pathMidpoint(path), correct);
    }
    // سلك المعاينة أثناء السحب: elbow باهت من العقدة لإصبع المستخدم.
    if (previewFrom != null && previewTo != null && previewColor != null) {
      _drawDashedPath(
        canvas,
        _elbowPath(previewFrom!, previewTo!),
        Paint()
          ..color = previewColor!.withOpacity(0.55)
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }
    // العقد (أشكال الأجهزة) فوق الأسلاك.
    for (final node in exercise.nodes) {
      _drawNode(canvas, node, size);
    }
  }

  @override
  bool shouldRepaint(covariant _WireBoardPainter oldDelegate) => true;
}

/// شاشة أسئلة «اختر التوصيلة الصحيحة».
class TrainingQuizScreen extends StatefulWidget {
  const TrainingQuizScreen({super.key, required this.state});
  final AppState state;

  @override
  State<TrainingQuizScreen> createState() => _TrainingQuizScreenState();
}

class _TrainingQuizScreenState extends State<TrainingQuizScreen> {
  int _index = 0;
  int _correct = 0;
  int? _chosen;
  bool _done = false;

  void _answer(int i) {
    if (_chosen != null) return;
    final q = trainingQuiz[_index];
    setState(() {
      _chosen = i;
      if (i == q.answer) _correct++;
    });
  }

  void _next() {
    if (_index < trainingQuiz.length - 1) {
      setState(() {
        _index++;
        _chosen = null;
      });
    } else {
      final score = _correct / trainingQuiz.length * 100;
      widget.state.saveTrainingScore('quiz', score);
      setState(() => _done = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_done) {
      return Scaffold(
        appBar: const BrandAppBar(showBack: true, title: 'النتيجة'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  _correct == trainingQuiz.length
                      ? Icons.emoji_events
                      : Icons.quiz,
                  size: 72,
                  color: AppColors.amber,
                ),
                const SizedBox(height: 16),
                Text(
                  'نتيجتك: $_correct من ${trainingQuiz.length}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _correct == trainingQuiz.length
                      ? 'ممتاز! كل الإجابات صح.'
                      : 'راجع الشرح وحاول تاني — التدريب هو اللي يعلّم.',
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('رجوع للتدريب'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final q = trainingQuiz[_index];
    return Scaffold(
      appBar: BrandAppBar(showBack: true, title: 'سؤال ${_index + 1} من ${trainingQuiz.length}',),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          Text(
            q.q,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 16),
          ...q.options.asMap().entries.map((entry) {
            final i = entry.key;
            final option = entry.value;
            final chosen = _chosen == i;
            final isAnswer = i == q.answer;
            Color? bg;
            if (_chosen != null && isAnswer) {
              bg = AppColors.successBg(context);
            } else if (chosen && !isAnswer) {
              bg = AppColors.dangerBg(context);
            }
            return Card(
              color: bg,
              child: ListTile(
                title: Text(option),
                trailing: _chosen != null && isAnswer
                    ? const Icon(Icons.check_circle, color: AppColors.success)
                    : chosen
                        ? const Icon(Icons.cancel, color: AppColors.danger)
                        : null,
                onTap: () => _answer(i),
              ),
            );
          }),
          if (_chosen != null) ...<Widget>[
            const SizedBox(height: 12),
            Card(
              color: AppColors.infoBg(context),
              child: ListTile(
                leading: const Icon(Icons.lightbulb),
                title: const Text('الشرح'),
                subtitle: Text(q.explain),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _next,
                child: Text(
                  _index < trainingQuiz.length - 1 ? 'السؤال التالي' : 'عرض النتيجة',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
