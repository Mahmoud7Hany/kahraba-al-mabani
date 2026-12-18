// ══ models_page.dart — المجسمات ══
// بيعمل إيه: عرض المجسمات (علبة التوصيل) بثلاثة أبعاد مع تدوير وسحب واختيار الأجزاء وشرح كل جزء.
// أهم اللي جواه: ModelPart وModel3D وisValidModel3D وModelsPage وModelCard و_JunctionBoxPainter.
// تعدّل إيه فين: بيانات المجسم أو أجزاؤه أو نصوص الشرح: من هنا؛ محرك الإسقاط والرسم الحسابي في core/model3d_engine.dart.
// بيعتمد على: core/model3d_engine.dart وapp/ui.dart.

// models_page.dart — نماذج 3D تفاعلية (لوحة توزيع، علبة توصيل،
// مأخذ، قاطع) — النموذج يتدوّر بالسحب (Matrix4 perspective)،
// والضغط على أي جزء يظهر اسمه ووظيفته. بدون حزم خارجية.
// علبة التوصيل تُرسم بجسم 3D حقيقي عبر محرك الإسقاط في
// core/model3d_engine.dart؛ النماذج الثلاثة الأخرى برسم Stack
// كما كانت. إصلاح 1.4.2: Chips وأزرار بلا قص للنص (minHeight ‏48)،
// وسلايدر زاوية حي، وحارس «تعذّر تحميل النموذج» للبيانات غير الصالحة.
import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../core/model3d_engine.dart';
import '../../app/ui.dart';

/// جزء واحد في النموذج (مستطيل نسبي داخل لوحة النموذج).
class ModelPart {
  const ModelPart({
    required this.id,
    required this.label,
    required this.desc,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.color,
  });
  final String id;
  final String label;
  final String desc;
  final double x;
  final double y;
  final double w;
  final double h;
  final Color color;
}

/// نموذج كامل.
class Model3D {
  const Model3D({
    required this.id,
    required this.title,
    required this.desc,
    required this.parts,
  });
  final String id;
  final String title;
  final String desc;
  final List<ModelPart> parts;
}

/// تحقق نقي من صلاحية بيانات نموذج قبل رسمه: أجزاء غير فاضية،
/// وكل إحداثيات finite وفي [0,1]، وx+w≤1 وy+h≤1، وتسميات
/// ومعرّفات غير فاضية، وأبعاد موجبة (مستطيل منحط بلا مساحة
/// غير صالح للرسم أو الضغط).
bool isValidModel3D(Model3D model) {
  if (model.parts.isEmpty) return false;
  for (final part in model.parts) {
    if (part.id.isEmpty || part.label.isEmpty) return false;
    if (part.w <= 0 || part.h <= 0) return false;
    for (final value in <double>[part.x, part.y, part.w, part.h]) {
      if (!value.isFinite || value < 0 || value > 1) return false;
    }
    if (part.x + part.w > 1 || part.y + part.h > 1) return false;
  }
  return true;
}

/// النماذج المتاحة.
const List<Model3D> allModels = <Model3D>[
  Model3D(
    id: 'board',
    title: 'لوحة توزيع',
    desc: 'اسحب للتدوير، واضغط على أي جزء لتعرف اسمه ووظيفته.',
    parts: <ModelPart>[
      ModelPart(
        id: 'cover',
        label: 'غطاء اللوحة',
        desc: 'يحمي القواطع من اللمس والغبار، ويتفتح للصيانة.',
        x: 0.05, y: 0.05, w: 0.90, h: 0.90,
        color: Color(0xFFE3F2FD),
      ),
      ModelPart(
        id: 'main',
        label: 'قاطع رئيسي',
        desc: 'يفصل التغذية كلها عن اللوحة — أول حاجة تفصلها قبل أي شغل.',
        x: 0.30, y: 0.10, w: 0.40, h: 0.14,
        color: Color(0xFF0D47A1),
      ),
      ModelPart(
        id: 'rcd',
        label: 'قاطع تفاضلي RCD',
        desc: 'يفصل عند تسرب تيار 30 مللي أمبير — حماية للأفراد، وليس بديلاً عن الأرضي.',
        x: 0.30, y: 0.28, w: 0.40,
        // h ‏0.18 (43px) بدل 0.14 (34px): التسمية سطران
        // («قاطع تفاضلي» + «RCD») = 31px + padding ‏8 فالسطر
        // التاني كان بيتقصّ بحافة الصندوق؛ 0.28+0.18=0.46
        // لسه فوق صف القواطع (y ‏0.48) فلا تداخل.
        h: 0.18,
        color: Color(0xFF2E7D32),
      ),
      ModelPart(
        id: 'mcb1',
        label: 'قاطع إنارة 10A',
        desc: 'يحمي دائرة الإنارة من زيادة الحمل والقصر.',
        x: 0.10, y: 0.48, w: 0.24, h: 0.16,
        color: Color(0xFFFFB300),
      ),
      ModelPart(
        id: 'mcb2',
        label: 'قاطع برايز 16A',
        desc: 'يحمي دائرة البرايز من زيادة الحمل والقصر.',
        x: 0.38, y: 0.48, w: 0.24, h: 0.16,
        color: Color(0xFFFFB300),
      ),
      ModelPart(
        id: 'mcb3',
        label: 'قاطع تكييف 25A',
        desc: 'يحمي دائرة التكييف — منحنى C لتيار البدء.',
        x: 0.66, y: 0.48, w: 0.24, h: 0.16,
        color: Color(0xFFFFB300),
      ),
      ModelPart(
        id: 'nbar',
        label: 'بارة نيوترال',
        desc: 'تجمع كل أسلاك النيوترال (الأزرق) في اللوحة.',
        x: 0.10, y: 0.72, w: 0.38, h: 0.12,
        color: Color(0xFF1565C0),
      ),
      ModelPart(
        id: 'ebar',
        label: 'بارة أرضي',
        desc: 'تجمع كل أسلاك الأرضي (الأخضر/الأصفر) في اللوحة.',
        x: 0.52, y: 0.72, w: 0.38, h: 0.12,
        color: Color(0xFF7CB342),
      ),
    ],
  ),
  Model3D(
    id: 'junction-box',
    title: 'علبة توصيل',
    desc: 'نقطة تجميع الأسلاك داخل الماسورة — كل وصلة تتعمل صح وتتغطى.',
    parts: <ModelPart>[
      ModelPart(
        id: 'box',
        label: 'جسم العلبة',
        desc: 'علبة بلاستيك أو معدن تجمع الأسلاك وتحمي الوصلات.',
        x: 0.10, y: 0.15, w: 0.80, h: 0.70,
        color: Color(0xFFFFF3E0),
      ),
      ModelPart(
        id: 'wire-l',
        label: 'سلك فاز',
        desc: 'الفاز (أحمر/بني) يدخل العلبة ويتوزع على الدوائر.',
        x: 0.18, y: 0.25, w: 0.64, h: 0.12,
        color: Color(0xFFB71C1C),
      ),
      ModelPart(
        id: 'wire-n',
        label: 'سلك نيوترال',
        desc: 'النيوترال (أزرق) يرجع التيار للمصدر.',
        x: 0.18, y: 0.45, w: 0.64, h: 0.12,
        color: Color(0xFF1565C0),
      ),
      ModelPart(
        id: 'wire-e',
        label: 'سلك أرضي',
        desc: 'الأرضي (أخضر/أصفر) يوصّل أجسام الأجهزة للبارة.',
        x: 0.18, y: 0.65, w: 0.64, h: 0.12,
        color: Color(0xFF7CB342),
      ),
    ],
  ),
  Model3D(
    id: 'socket',
    title: 'مأخذ (بريزة)',
    desc: 'الوش الخارجي والفتحات التلاتة: فاز ونيوترال وأرضي.',
    parts: <ModelPart>[
      ModelPart(
        id: 'face',
        label: 'وش البريزة',
        desc: 'الغطاء الخارجي — يتركب بعد التشطيب ويتثبت بمسامير.',
        x: 0.15, y: 0.10, w: 0.70, h: 0.80,
        color: Color(0xFFEDEDED),
      ),
      ModelPart(
        id: 'hole-l',
        label: 'فتحة الفاز',
        desc: 'يدخل فيها طرف الفاز (أحمر/بني).',
        x: 0.25, y: 0.25, w: 0.18, h: 0.18,
        color: Color(0xFFB71C1C),
      ),
      ModelPart(
        id: 'hole-n',
        label: 'فتحة النيوترال',
        desc: 'يدخل فيها طرف النيوترال (أزرق).',
        x: 0.57, y: 0.25, w: 0.18, h: 0.18,
        color: Color(0xFF1565C0),
      ),
      ModelPart(
        id: 'hole-e',
        label: 'فتحة الأرضي',
        desc: 'يدخل فيها طرف الأرضي (أخضر/أصفر) — إلزامي.',
        x: 0.41, y: 0.55, w: 0.18, h: 0.18,
        color: Color(0xFF7CB342),
      ),
    ],
  ),
  Model3D(
    id: 'mcb',
    title: 'قاطع MCB',
    desc: 'جسم القاطع وذراع التشغيل والمدخل والمخرج.',
    parts: <ModelPart>[
      ModelPart(
        id: 'body',
        label: 'جسم القاطع',
        desc: 'يحتوي آلية الفصل الحرارية والمغناطيسية.',
        x: 0.25, y: 0.08, w: 0.50, h: 0.84,
        color: Color(0xFFE3F2FD),
      ),
      ModelPart(
        id: 'lever',
        label: 'ذراع التشغيل',
        desc: 'يرفع للتشغيل وينزل للفصل — لو فصل لوحده لا ترفعه قبل ما تعرف السبب.',
        x: 0.42, y: 0.30, w: 0.16, h: 0.25,
        color: Color(0xFFFFB300),
      ),
      ModelPart(
        id: 'in',
        label: 'مدخل (فوق)',
        desc: 'الفاز يدخل من فوق دائماً.',
        x: 0.35, y: 0.10, w: 0.30, h: 0.10,
        color: Color(0xFFB71C1C),
      ),
      ModelPart(
        id: 'out',
        label: 'مخرج (تحت)',
        desc: 'الفاز يخرج من تحت للدائرة.',
        x: 0.35, y: 0.80, w: 0.30, h: 0.10,
        color: Color(0xFFB71C1C),
      ),
    ],
  ),
];

/// صفحة النماذج.
class ModelsPage extends StatelessWidget {
  const ModelsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'نماذج 3D'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          Card(
            color: AppColors.infoBg(context),
            child: const ListTile(
              leading: Icon(Icons.view_in_ar, color: AppColors.primary),
              title: Text('اسحب النموذج للتدوير واضغط على أي جزء'),
              subtitle: Text('كل جزء يظهر اسمه ووظيفته — جرّب بنفسك'),
            ),
          ),
          const SizedBox(height: 8),
          ...allModels.map((m) => ModelCard(model: m)),
        ],
      ),
    );
  }
}

/// كارت نموذج واحد قابل للتدوير بالسحب.
class ModelCard extends StatefulWidget {
  const ModelCard({super.key, required this.model});
  final Model3D model;

  @override
  State<ModelCard> createState() => _ModelCardState();
}

class _ModelCardState extends State<ModelCard> {
  double _rotX = 0;
  double _rotY = 0;
  String? _selectedPartId;

  /// عدّاد محاولات التحميل — إعادة المحاولة تعيد بناء منطقة
  /// النموذج (الحارس يعيد التحقق من البيانات).
  int _loadAttempt = 0;

  ModelPart? get _selected {
    if (_selectedPartId == null) return null;
    for (final p in widget.model.parts) {
      if (p.id == _selectedPartId) return p;
    }
    return null;
  }

  bool get _isJunctionBox => widget.model.id == 'junction-box';

  void _resetRotation() => setState(() {
        _rotX = 0;
        _rotY = 0;
      });

  Color _partColor(String id, Color fallback) {
    for (final part in widget.model.parts) {
      if (part.id == id) return part.color;
    }
    return fallback;
  }

  String _partLabel(String id) {
    for (final part in widget.model.parts) {
      if (part.id == id) return part.label;
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // حارس دفاعي: بيانات غير صالحة → رسالة ودية بدل شاشة حمرا.
    if (!isValidModel3D(widget.model)) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                widget.model.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              _buildLoadError(),
            ],
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              widget.model.title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(widget.model.desc),
            const SizedBox(height: 12),
            // منطقة النموذج: تدوير بالسحب، ودبل-تاب للتصفير.
            _buildModelArea(dark),
            const SizedBox(height: 8),
            // سلايدر الزاوية (يدوّر مباشرة أثناء السحب) مع قراءة
            // الدرجات حياً بجانبه، وزرار إعادة التدوير في صف مستقل
            // حتى لا يفيض الصف عند تكبير النص (textScaler ‏1.5).
            Row(
              children: <Widget>[
                Expanded(
                  child: Slider(
                    value: _rotY,
                    min: -maxRotY,
                    max: maxRotY,
                    onChanged: (value) => setState(() => _rotY = value),
                  ),
                ),
                Text(
                  'زاوية: ${rotYToDegrees(_rotY).toStringAsFixed(0)}°',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: <Widget>[
                // Expanded يدي الزرار عرضاً محدوداً (عرض الصف) فيقدر
                // الـ Flexible جواه يلفّ النص سطرين بدل ما يكبّر الزرار.
                Expanded(
                  child: TextButton(
                    onPressed: _resetRotation,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    // IgnorePointer: النقر على نص عربي داخل زرار يوقّع
                    // hit-test النص في محرك Flutter للويب ويبلع الضغطة
                    // (عطل 1.4.1) — النص للعرض فقط والزرار يستقبل الضغطة.
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(Icons.refresh, size: 18),
                        SizedBox(width: 8),
                        Flexible(
                          child: IgnorePointer(
                            child: Text(
                              'إعادة التدوير',
                              style: TextStyle(height: 1.4),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (_selected != null)
              Card(
                color: AppColors.warningBg(context),
                child: ListTile(
                  leading: const Icon(Icons.info, color: AppColors.warning),
                  title: Text(
                    _selected!.label,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(_selected!.desc),
                ),
              )
            else
              const Text(
                'اضغط على أي جزء في النموذج لتعرف وظيفته',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            // قائمة الأجزاء كأزرار سريعة.
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.model.parts.map((p) {
                final selected = _selectedPartId == p.id;
                return ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: ChoiceChip(
                    // padding صفري + Padding أفقي داخل الـ label:
                    // قياس Chip الجاف للتسمية يستخدم العرض الكامل
                    // والحقيقي يخصم الـ padding الأفقي، فتسمية
                    // عرضها بين الحدين تتلف سطراً في الجاف وسطرين
                    // في الحقيقي فيوقّع assertion في الفريمورك
                    // (chip.dart centerLayout) — بالتصفير يتطابق
                    // القياسان. وshowCheckmark: false لنفس السبب
                    // (عرض علامة الصح يُخصم في القياس الحقيقي فقط)؛
                    // التحديد يبان بلون الـ chip المختار.
                    padding: EdgeInsets.zero,
                    showCheckmark: false,
                    labelPadding: const EdgeInsets.symmetric(vertical: 10),
                    label: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: IgnorePointer(
                        child: Text(
                          p.label,
                          style: const TextStyle(height: 1.4),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    selected: selected,
                    onSelected: (_) =>
                        setState(() => _selectedPartId = p.id),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  /// رسالة ودية عند تعذّر تحميل النموذج مع زرار إعادة المحاولة.
  Widget _buildLoadError() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warningBg(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'تعذّر تحميل النموذج',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text('حصلت مشكلة أثناء تجهيز النموذج — جرّب إعادة المحاولة.'),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(() => _loadAttempt++),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Flexible(
                  child: IgnorePointer(
                    child: Text(
                      'إعادة المحاولة',
                      style: TextStyle(height: 1.4),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// منطقة النموذج: سحب للتدوير ودبل-تاب للتصفير (مشتركة لكل
  /// النماذج)؛ العلبة بجسم 3D حقيقي، والباقي برسم Stack كما كان.
  Widget _buildModelArea(bool dark) {
    return GestureDetector(
      onPanUpdate: (details) {
        setState(() {
          _rotY += details.delta.dx * 0.01;
          _rotX += details.delta.dy * 0.01;
          _rotX = _rotX.clamp(-maxRotX, maxRotX);
          _rotY = _rotY.clamp(-maxRotY, maxRotY);
        });
      },
      onDoubleTap: _resetRotation,
      child: Container(
        key: ValueKey<int>(_loadAttempt),
        height: 260,
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF1E1E1E) : const Color(0xFFF7F9FC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Center(
          child: _isJunctionBox ? _buildJunctionBoxView() : _buildStackView(),
        ),
      ),
    );
  }

  /// رسم النماذج العادية (لوحة/بريزة/قاطع) — Stack بمستطيلات
  /// نسبية داخل Transform بمنظور، كما كان.
  Widget _buildStackView() {
    return Transform(
      transform: Matrix4.identity()
        ..setEntry(3, 2, 0.003)
        ..rotateX(_rotX)
        ..rotateY(_rotY),
      alignment: Alignment.center,
      child: SizedBox(
        key: const ValueKey<String>('model-stack'),
        width: 240,
        height: 240,
        child: Stack(
          children: widget.model.parts.map((part) {
            final selected = _selectedPartId == part.id;
            final isTextDark = part.color.computeLuminance() < 0.4;
            return Positioned(
              left: part.x * 240,
              top: part.y * 240,
              width: part.w * 240,
              height: part.h * 240,
              child: GestureDetector(
                onTap: () => setState(() => _selectedPartId = part.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  // قصّ أي زيادة للنص داخل الصندوق.
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: part.color,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: selected ? AppColors.amber : Colors.black26,
                      width: selected ? 3 : 1,
                    ),
                    boxShadow: selected
                        ? <BoxShadow>[
                            const BoxShadow(
                              color: Color(0x55000000),
                              blurRadius: 8,
                              offset: Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: IgnorePointer(
                      child: Text(
                        part.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.4,
                          fontWeight: FontWeight.bold,
                          color:
                              isTextDark ? Colors.white : Colors.black87,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  /// علبة التوصيل بجسم 3D حقيقي: CustomPaint بإسقاط منظور
  /// (متوازي مستطيلات + أسلاك أسطوانية)، مع hit-test على
  /// الإسقاط لاختيار الجزء بالضغط (onTapUp بإحداثيات محلية).
  Widget _buildJunctionBoxView() {
    late final JunctionBoxLayout layout;
    try {
      layout = layoutJunctionBox(
        size: const Size(240, 240),
        rotX: _rotX,
        rotY: _rotY,
        boxColor: _partColor('box', const Color(0xFFFFF3E0)),
        wirePhaseColor: _partColor('wire-l', const Color(0xFFB71C1C)),
        wireNeutralColor: _partColor('wire-n', const Color(0xFF1565C0)),
        wireEarthColor: _partColor('wire-e', const Color(0xFF7CB342)),
      );
    } catch (_) {
      // لو البناء رمى خطأ لأي سبب — رسالة ودية بدل الانهيار.
      return _buildLoadError();
    }
    return GestureDetector(
      onTapUp: (details) {
        final partId = hitTestJunctionBox(details.localPosition, layout);
        if (partId != null) {
          setState(() => _selectedPartId = partId);
        }
      },
      child: SizedBox(
        key: const ValueKey<String>('junction-box-canvas'),
        width: 240,
        height: 240,
        child: CustomPaint(
          // مفتاح للاختبارات (التحقق من رسم شارات التسميات).
          key: const ValueKey<String>('junction-box-paint'),
          painter: _JunctionBoxPainter(
            layout: layout,
            selectedPartId: _selectedPartId,
            boxLabel: _partLabel('box'),
            wireLabels: <String, String>{
              'wire-l': _partLabel('wire-l'),
              'wire-n': _partLabel('wire-n'),
              'wire-e': _partLabel('wire-e'),
            },
          ),
        ),
      ),
    );
  }
}

/// رسّام علبة التوصيل: وجوه مرتبة بالعمق (الأبعد أولاً)،
/// وأسلاك أسطوانية (جسم + شريط فاتح/غامق يوحي بالاستدارة
/// وغطاء دائري للطرفين)،
/// وتسميات الأجزاء، وإطار كهرماني للجزء المختار.
class _JunctionBoxPainter extends CustomPainter {
  _JunctionBoxPainter({
    required this.layout,
    required this.selectedPartId,
    required this.boxLabel,
    required this.wireLabels,
  });
  final JunctionBoxLayout layout;
  final String? selectedPartId;
  final String boxLabel;
  final Map<String, String> wireLabels;

  @override
  void paint(Canvas canvas, Size size) {
    for (final drawable in layout.drawables) {
      if (drawable is ProjectedFace) {
        _paintFace(canvas, drawable);
      } else if (drawable is ProjectedCylinder) {
        _paintCylinder(canvas, drawable);
      }
    }
    _paintLabels(canvas);
  }

  void _paintFace(Canvas canvas, ProjectedFace face) {
    final path = Path()..addPolygon(face.polygon, true);
    canvas.drawPath(path, Paint()..color = face.color);
    if (face.partId == selectedPartId) {
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  void _paintCylinder(Canvas canvas, ProjectedCylinder cylinder) {
    final direction = cylinder.end - cylinder.start;
    final length = direction.distance;
    if (length == 0) return;
    final unit = direction / length;
    // عمودي على محور السلك في الشاشة — عرض الأنبوب.
    final perp = Offset(-unit.dy, unit.dx) * cylinder.radiusPx;
    final path = Path()
      ..moveTo(cylinder.start.dx + perp.dx, cylinder.start.dy + perp.dy)
      ..lineTo(cylinder.end.dx + perp.dx, cylinder.end.dy + perp.dy)
      ..lineTo(cylinder.end.dx - perp.dx, cylinder.end.dy - perp.dy)
      ..lineTo(cylinder.start.dx - perp.dx, cylinder.start.dy - perp.dy)
      ..close();
    // جسم الأنبوب بلونه الأساسي، مع شريط فاتح أعلى الأنبوب
    // وشريط غامق أسفله فيوحيان بالاستدارة (بديل تدرج لوني).
    canvas.drawPath(path, Paint()..color = cylinder.color);
    final lightBand = Path()
      ..moveTo(cylinder.start.dx + perp.dx, cylinder.start.dy + perp.dy)
      ..lineTo(cylinder.end.dx + perp.dx, cylinder.end.dy + perp.dy)
      ..lineTo(
        cylinder.end.dx + perp.dx * 0.4,
        cylinder.end.dy + perp.dy * 0.4,
      )
      ..lineTo(
        cylinder.start.dx + perp.dx * 0.4,
        cylinder.start.dy + perp.dy * 0.4,
      )
      ..close();
    canvas.drawPath(
      lightBand,
      Paint()..color = shadeColor(cylinder.color, 1.3),
    );
    final darkBand = Path()
      ..moveTo(
        cylinder.start.dx - perp.dx * 0.4,
        cylinder.start.dy - perp.dy * 0.4,
      )
      ..lineTo(
        cylinder.end.dx - perp.dx * 0.4,
        cylinder.end.dy - perp.dy * 0.4,
      )
      ..lineTo(cylinder.end.dx - perp.dx, cylinder.end.dy - perp.dy)
      ..lineTo(cylinder.start.dx - perp.dx, cylinder.start.dy - perp.dy)
      ..close();
    canvas.drawPath(
      darkBand,
      Paint()..color = shadeColor(cylinder.color, 0.55),
    );
    // غطاء دائري للطرفين.
    final capPaint = Paint()..color = shadeColor(cylinder.color, 0.7);
    canvas.drawCircle(cylinder.start, cylinder.radiusPx, capPaint);
    canvas.drawCircle(cylinder.end, cylinder.radiusPx, capPaint);
    if (cylinder.partId == selectedPartId) {
      final outline = Paint()
        ..color = AppColors.amber
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawPath(path, outline);
      canvas.drawCircle(cylinder.start, cylinder.radiusPx, outline);
      canvas.drawCircle(cylinder.end, cylinder.radiusPx, outline);
    }
  }

  void _paintLabels(Canvas canvas) {
    // تسمية جسم العلبة في منتصف الوجه الأمامي.
    final front = layout.frontFace;
    if (front != null && boxLabel.isNotEmpty) {
      final center = front.polygon.fold<Offset>(
        Offset.zero,
        (sum, point) => sum + point,
      ) /
          front.polygon.length.toDouble();
      _drawLabel(canvas, boxLabel, center, front.color, 110);
    }
    // تسمية كل سلك فوق طرفه الأيمن الظاهر.
    for (final cylinder in layout.cylinders) {
      final label = wireLabels[cylinder.partId];
      if (label == null || label.isEmpty) continue;
      final anchor = Offset.lerp(cylinder.start, cylinder.end, 0.85)! +
          Offset(0, -(cylinder.radiusPx + 12));
      // شارة غامقة خلف التسمية (badge: true): لون النص كان
      // يُختار حسب لون السلك الغامق فيطلع أبيض، والتسمية
      // فعلياً على الوجه الكريمي فتختفي — الشارة توفّر
      // سطحاً ثابتاً للتباين في الوضعين (فاتح وغامق).
      _drawLabel(canvas, label, anchor, cylinder.color, 70, badge: true);
    }
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset anchor,
    Color background,
    double maxWidth, {
    bool badge = false,
  }) {
    final darkText = background.computeLuminance() < 0.4;
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: 11,
          height: 1.4,
          fontWeight: FontWeight.bold,
          // مع الشارة: النص أبيض دائماً على خلفية الشارة الغامقة.
          // من غير شارة: اللون حسب لون الخلفية الممررة (كما كان).
          color: badge
              ? Colors.white
              : (darkText ? Colors.white : Colors.black87),
        ),
      ),
      textDirection: TextDirection.rtl,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    final topLeft =
        anchor - Offset(textPainter.width / 2, textPainter.height / 2);
    if (badge) {
      // شارة غامقة معتمة خلف النص: تباين مضمون على الوجه
      // الكريمي (0xFFFFF3E0) وعلى خلفية الحاوية الغامقة،
      // في الوضعين الفاتح والغامق — لأن التسمية تتداخل
      // مع حافة العلبة اليمنى فلا سطح واحد يكفي لاختيار
      // لون النص. النص داخل الشارة، فالخلفية خلفها لا تؤثر.
      const badgePadding = 6.0;
      final badgeRect = Rect.fromLTWH(
        topLeft.dx - badgePadding,
        topLeft.dy - 2,
        textPainter.width + badgePadding * 2,
        textPainter.height + 4,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(badgeRect, const Radius.circular(6)),
        Paint()..color = Colors.black87,
      );
    }
    textPainter.paint(canvas, topLeft);
  }

  @override
  bool shouldRepaint(covariant _JunctionBoxPainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.selectedPartId != selectedPartId ||
      oldDelegate.boxLabel != boxLabel;
}
