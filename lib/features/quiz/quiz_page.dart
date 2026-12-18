// ══ quiz_page.dart — الاختبار ══
// بيعمل إيه: اختبار الفصل: أسئلة اختيار من متعدد، تصحيح فوري، نتيجة، وحفظ أفضل نتيجة.
// أهم اللي جواه: QuizPage و_QuizPageState.
// تعدّل إيه فين: شكل السؤال أو شاشة النتيجة: من هنا؛ الأسئلة نفسها في ملفات المحتوى (content.dart).
// بيعتمد على: content.dart وapp_state.

// quiz_page.dart — الاختبارات
// سؤال واحد في الشاشة مع شريط تقدم، ونتيجة فورية، ومراجعة كل سؤال مع الشرح.
import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../data/content.dart';
import '../../app/ui.dart';

/// صفحة اختبار: سؤال واحد في كل شاشة.
class QuizPage extends StatefulWidget {
  const QuizPage({
    super.key,
    required this.title,
    required this.questions,
    required this.quizId,
    required this.state,
  });
  final String title;
  final List<QuizQuestion> questions;
  final String quizId;
  final AppState state;

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  int _index = 0;
  int? _selected;
  bool _answered = false;
  int _correct = 0;
  bool _finished = false;

  void _answer(int option) {
    if (_answered) return;
    final q = widget.questions[_index];
    setState(() {
      _selected = option;
      _answered = true;
      if (option == q.answer) _correct++;
    });
  }

  void _next() {
    if (_index < widget.questions.length - 1) {
      setState(() {
        _index++;
        _selected = null;
        _answered = false;
      });
    } else {
      final score = widget.questions.isEmpty
          ? 0.0
          : _correct / widget.questions.length * 100;
      widget.state.saveQuizScore(widget.quizId, score);
      setState(() => _finished = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.questions.isEmpty) {
      return Scaffold(
        appBar: BrandAppBar(showBack: true, title: widget.title),
        body: const Center(child: Text('لا توجد أسئلة في هذا الاختبار بعد')),
      );
    }
    if (_finished) {
      final score = _correct / widget.questions.length * 100;
      return Scaffold(
        appBar: BrandAppBar(showBack: true, title: widget.title),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  score >= 60 ? Icons.emoji_events : Icons.refresh,
                  size: 72,
                  color: score >= 60 ? Colors.amber : Colors.grey,
                ),
                const SizedBox(height: 16),
                Text(
                  'نتيجتك: $_correct من ${widget.questions.length} (${score.toStringAsFixed(0)}%)',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  score >= 60
                      ? 'أحسنت! فهمك للفصل جيد.'
                      : 'راجع الفصل وحاول مرة أخرى.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('العودة للفصل'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final q = widget.questions[_index];
    return Scaffold(
      appBar: BrandAppBar(showBack: true, title: widget.title),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            LinearProgressIndicator(
              value: (_index + 1) / widget.questions.length,
              color: Colors.amber,
              backgroundColor: AppColors.adaptive(
                  context, Colors.grey.shade300, const Color(0xFF3A3A3A)),
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 8),
            Text(
              'السؤال ${_index + 1} من ${widget.questions.length}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Text(
              q.q,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...q.options.asMap().entries.map((entry) {
              final i = entry.key;
              final option = entry.value;
              Color? color;
              if (_answered) {
                if (i == q.answer) {
                  // إجابة صحيحة: خلفية خضراء فاتحة في الفاتح،
                  // وخضراء داكنة في الغامق (الفاتحة مع نص فاتح لا تُقرأ).
                  color = AppColors.adaptive(
                    context,
                    Colors.green.shade100,
                    const Color(0xFF1B3A1F),
                  );
                } else if (i == _selected) {
                  color = AppColors.adaptive(
                    context,
                    Colors.red.shade100,
                    const Color(0xFF4A1A1A),
                  );
                }
              }
              return Card(
                color: color,
                child: ListTile(
                  title: Text(option),
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  onTap: () => _answer(i),
                ),
              );
            }),
            if (_answered) ...<Widget>[
              const SizedBox(height: 16),
              Card(
                color: AppColors.infoBg(context),
                child: ListTile(
                  leading: Icon(Icons.info,
                      color: AppColors.primaryText(context)),
                  title: const Text('الشرح'),
                  subtitle: Text(q.explain),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _next,
                child: Text(
                  _index < widget.questions.length - 1
                      ? 'السؤال التالي'
                      : 'عرض النتيجة',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
