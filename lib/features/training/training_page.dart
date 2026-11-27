// training_page.dart — التدريب التفاعلي
// المستخدم يوصّل الأسلاك بنفسه: يضغط على طرف ثم على الطرف الثاني،
// والتطبيق يتحقق من كل توصيلة فوراً (صح أخضر / غلط أحمر)،
// مع تلميح وزر تحقق وإعادة. وأسئلة «اختر التوصيلة الصحيحة».
// النتائج تتحفظ (SharedPreferences).
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../core/training.dart';

/// صفحة قائمة التدريب.
class TrainingPage extends StatelessWidget {
  const TrainingPage({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التدريب التفاعلي')),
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
                trailing: const Icon(Icons.arrow_back_ios, size: 16),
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
                '${trainingQuiz.length} أسئلة — ${state.trainingScore('quiz') == null ? 'لم تُحل بعد' : 'أفضل نتيجة: ${state.trainingScore('quiz')!.toStringAsFixed(0)}%'}',
              ),
              trailing: const Icon(Icons.arrow_back_ios, size: 16),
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
  String _message = 'اضغط على طرف، ثم اضغط على الطرف الثاني لتوصيلهما.';

  WireCheck get _check => checkWires(widget.exercise, _made);

  void _onTapBoard(Offset local, Size size) {
    final rx = local.dx / size.width;
    final ry = local.dy / size.height;
    // أقرب عقدة لنقطة الضغط.
    WireNode? nearest;
    var best = 0.12;
    for (final node in widget.exercise.nodes) {
      final d = math.sqrt(math.pow(node.x - rx, 2) + math.pow(node.y - ry, 2));
      if (d < best) {
        best = d;
        nearest = node;
      }
    }
    // لو الضغط على سلك موجود (قرب منتصفه) — احذفه.
    if (nearest == null) {
      for (var i = 0; i < _made.length; i++) {
        final a = _nodeById(_made[i].$1);
        final b = _nodeById(_made[i].$2);
        if (a == null || b == null) continue;
        final mx = (a.x + b.x) / 2;
        final my = (a.y + b.y) / 2;
        final d = math.sqrt(math.pow(mx - rx, 2) + math.pow(my - ry, 2));
        if (d < 0.06) {
          setState(() {
            _made.removeAt(i);
            _message = 'تم حذف السلك — جرّب توصيلة تانية.';
          });
          return;
        }
      }
      return;
    }
    setState(() {
      if (_selectedId == null) {
        _selectedId = nearest!.id;
        _message = 'اخترت «${nearest.label}» — اضغط الآن على الطرف الثاني.';
      } else if (_selectedId == nearest!.id) {
        _selectedId = null;
        _message = 'ألغيت الاختيار.';
      } else {
        final pair = (_selectedId!, nearest.id);
        final exists = _made.any((p) =>
            (p.$1 == pair.$1 && p.$2 == pair.$2) ||
            (p.$1 == pair.$2 && p.$2 == pair.$1));
        if (!exists) {
          _made.add(pair);
          if (isCorrectPair(widget.exercise, pair.$1, pair.$2)) {
            _message = 'صح! التوصيلة دي مظبوطة.';
          } else {
            _message = 'التوصيلة دي غلط (بالأحمر) — اضغط على السلك لحذفه وراجع التلميح.';
          }
        }
        _selectedId = null;
        if (_check.isComplete) {
          widget.state.saveTrainingScore(widget.exercise.id, 100);
          _message = 'ممتاز! أكملت التمرين كله صح.';
        }
      }
    });
  }

  WireNode? _nodeById(String id) {
    for (final n in widget.exercise.nodes) {
      if (n.id == id) return n;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final check = _check;
    return Scaffold(
      appBar: AppBar(title: Text(widget.exercise.title)),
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
                  return GestureDetector(
                    onTapDown: (details) => _onTapBoard(
                      details.localPosition,
                      Size(width, height),
                    ),
                    child: SizedBox(
                      width: width,
                      height: height,
                      child: CustomPaint(
                        painter: _WireBoardPainter(
                          exercise: widget.exercise,
                          made: _made,
                          selectedId: _selectedId,
                          dark: Theme.of(context).brightness ==
                              Brightness.dark,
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
              leading: Icon(
                check.isComplete ? Icons.check_circle : Icons.info,
                color: check.isComplete
                    ? AppColors.success
                    : AppColors.primary,
              ),
              title: Text(_message),
              subtitle: Text(
                // «2 من 4» — صيغة عربية لا تتعكس.
                'توصيلات صحيحة: ${check.correct} من ${widget.exercise.expected.length} • غلط: ${check.wrong} • ناقص: ${check.missing}',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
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
                  icon: const Icon(Icons.lightbulb),
                  label: const Text('تلميح'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() {
                    _made.clear();
                    _selectedId = null;
                    _message = 'بدأت من جديد — اضغط على طرف ثم الطرف الثاني.';
                  }),
                  icon: const Icon(Icons.refresh),
                  label: const Text('إعادة'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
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
                  icon: const Icon(Icons.check),
                  label: const Text('تحقق'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'الألوان: الفاز أحمر • النيوترال أزرق • الأرضي أخضر • التوصيلة الصحيحة خضراء والغلط حمراء',
            style: TextStyle(fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }
}

/// رسّام لوحة التوصيل: العقد والأسلاك المرسومة.
class _WireBoardPainter extends CustomPainter {
  _WireBoardPainter({
    required this.exercise,
    required this.made,
    required this.selectedId,
    required this.dark,
  });
  final WireExercise exercise;
  final List<WirePair> made;
  final String? selectedId;
  final bool dark;

  Color _nodeColor(String id) {
    if (id == 'L') return const Color(0xFFB71C1C);
    if (id == 'N') return const Color(0xFF1565C0);
    if (id == 'E') return const Color(0xFF7CB342);
    if (id.startsWith('so-E') || id.endsWith('-e')) {
      return const Color(0xFF7CB342);
    }
    return const Color(0xFFFFB300);
  }

  WireNode? _nodeById(String id) {
    for (final n in exercise.nodes) {
      if (n.id == id) return n;
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // الأسلاك المرسومة.
    for (final pair in made) {
      final a = _nodeById(pair.$1);
      final b = _nodeById(pair.$2);
      if (a == null || b == null) continue;
      final correct = isCorrectPair(exercise, pair.$1, pair.$2);
      final paint = Paint()
        ..color = correct
            ? const Color(0xFF2E7D32)
            : const Color(0xFFC62828)
        ..strokeWidth = 4
        ..style = PaintingStyle.stroke;
      canvas.drawLine(
        Offset(a.x * size.width, a.y * size.height),
        Offset(b.x * size.width, b.y * size.height),
        paint,
      );
    }
    // العقد.
    for (final node in exercise.nodes) {
      final center = Offset(node.x * size.width, node.y * size.height);
      final selected = node.id == selectedId;
      final color = _nodeColor(node.id);
      canvas.drawCircle(
        center,
        selected ? 22 : 18,
        Paint()..color = color,
      );
      if (selected) {
        canvas.drawCircle(
          center,
          26,
          Paint()
            ..color = const Color(0xFFFFB300)
            ..strokeWidth = 3
            ..style = PaintingStyle.stroke,
        );
      }
      final span = TextSpan(
        text: node.label,
        style: TextStyle(
          color: dark ? const Color(0xFFEDEDED) : const Color(0xFF1A1A1A),
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      );
      final tp = TextPainter(
        text: span,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.center,
      )..layout(maxWidth: 110);
      tp.paint(
        canvas,
        Offset(center.dx - tp.width / 2, center.dy + 24),
      );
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
        appBar: AppBar(title: const Text('النتيجة')),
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
      appBar: AppBar(
        title: Text('سؤال ${_index + 1} من ${trainingQuiz.length}'),
      ),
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
