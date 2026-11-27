// models_page.dart — نماذج 3D تفاعلية (لوحة توزيع، علبة توصيل،
// مأخذ، قاطع) — النموذج يتدوّر بالسحب (Matrix4 perspective)،
// والضغط على أي جزء يظهر اسمه ووظيفته. بدون حزم خارجية.
import 'package:flutter/material.dart';
import '../../app/theme.dart';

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
        x: 0.30, y: 0.28, w: 0.40, h: 0.14,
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
      appBar: AppBar(title: const Text('نماذج 3D')),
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
          ...allModels.map((m) => _ModelCard(model: m)),
        ],
      ),
    );
  }
}

/// كارت نموذج واحد قابل للتدوير بالسحب.
class _ModelCard extends StatefulWidget {
  const _ModelCard({required this.model});
  final Model3D model;

  @override
  State<_ModelCard> createState() => _ModelCardState();
}

class _ModelCardState extends State<_ModelCard> {
  double _rotX = 0;
  double _rotY = 0;
  String? _selectedPartId;

  ModelPart? get _selected {
    if (_selectedPartId == null) return null;
    for (final p in widget.model.parts) {
      if (p.id == _selectedPartId) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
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
            // منطقة النموذج: تدوير بالسحب (Matrix4 perspective).
            GestureDetector(
              onPanUpdate: (details) {
                setState(() {
                  _rotY += details.delta.dx * 0.01;
                  _rotX += details.delta.dy * 0.01;
                  _rotX = _rotX.clamp(-0.6, 0.6);
                  _rotY = _rotY.clamp(-0.9, 0.9);
                });
              },
              onDoubleTap: () => setState(() {
                _rotX = 0;
                _rotY = 0;
              }),
              child: Container(
                height: 260,
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E1E1E) : const Color(0xFFF7F9FC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Center(
                  child: Transform(
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.003)
                      ..rotateX(_rotX)
                      ..rotateY(_rotY),
                    alignment: Alignment.center,
                    child: SizedBox(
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
                              onTap: () => setState(() =>
                                  _selectedPartId = part.id),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                decoration: BoxDecoration(
                                  color: part.color,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.amber
                                        : Colors.black26,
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
                                  child: Text(
                                    part.label,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: isTextDark
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                TextButton.icon(
                  onPressed: () => setState(() {
                    _rotX = 0;
                    _rotY = 0;
                  }),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('إعادة التدوير'),
                ),
                const Spacer(),
                Text(
                  'زاوية: ${( _rotY * 57.3).toStringAsFixed(0)}°',
                  style: Theme.of(context).textTheme.bodySmall,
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
                return ChoiceChip(
                  label: Text(p.label),
                  selected: selected,
                  onSelected: (_) =>
                      setState(() => _selectedPartId = p.id),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
