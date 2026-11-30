// training.dart — منطق التدريب التفاعلي (دوال نقية قابلة للاختبار)
// التدريب مش صور ثابتة: المستخدم يوصّل الأسلاك بنفسه — يضغط على
// طرف ثم على الطرف الثاني، والتطبيق يتحقق من كل توصيلة فوراً.
// العقد (nodes) بإحداثيات نسبية 0..1 داخل لوحة الرسم.
import 'dart:math' as math;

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
double nodeDistance(WireNode a, WireNode b) =>
    math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2));
