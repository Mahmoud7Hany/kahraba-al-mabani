// ══ diagrams_page.dart — الرسومات التوضيحية ══
// بيعمل إيه: رسومات التوصيل بألوان الأسلاك المصرية (DiagramPainter) مع مفتاح ألوان وشرح لكل رسمة.
// أهم اللي جواه: WireColors وDiagramBox وDiagramWire وWiringDiagram وDiagramPainter وDiagramsPage.
// تعدّل إيه فين: أي رسمة أو لون سلك: من هنا؛ ألوان الأسلاك لازم تفضل زي العُرف المصري (المصدر النهائي لبيانات المحتوى هو ملفات المحتوى).
// بيعتمد على: app/theme.dart وapp/ui.dart.

// diagrams_page.dart — رسوم توضيحية: مخططات توصيل مرسومة داخل التطبيق
// بـ CustomPainter، بألوان الأسلاك المصرية وتسميات عربية.
// كل مخطط معرّف كبيانات (صناديق + أسلاك) ويرسمه رسّام واحد موحد.
import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../app/ui.dart';

/// ألوان الأسلاك المصرية المستخدمة في كل المخططات.
class WireColors {
  static const Color live = Color(0xFFB71C1C); // فاز — أحمر/بني
  static const Color neutral = Color(0xFF1565C0); // نيوترال — أزرق
  static const Color earth = Color(0xFF7CB342); // أرضي — أخضر/أصفر
  static const Color control = Color(0xFFFFB300); // تحكم — كهرماني
}

/// صندوق واحد في المخطط (جهاز أو نقطة) بإحداثيات نسبية.
class DiagramBox {
  const DiagramBox({
    required this.id,
    required this.label,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    this.color,
  });
  final String id;
  final String label;
  final double x;
  final double y;
  final double w;
  final double h;
  final Color? color;
}

/// سلك بين نقطتين (إحداثيات نسبية) بلون وتسمية اختيارية.
class DiagramWire {
  const DiagramWire({
    required this.fromX,
    required this.fromY,
    required this.toX,
    required this.toY,
    required this.color,
    this.label,
    this.dashed = false,
  });
  final double fromX;
  final double fromY;
  final double toX;
  final double toY;
  final Color color;
  final String? label;
  final bool dashed;
}

/// مخطط كامل: عنوان وشرح وصناديق وأسلاك.
class WiringDiagram {
  const WiringDiagram({
    required this.id,
    required this.title,
    required this.desc,
    required this.boxes,
    required this.wires,
    this.groundBand = false,
  });
  final String id;
  final String title;
  final String desc;
  final List<DiagramBox> boxes;
  final List<DiagramWire> wires;

  /// خط أرض (شريط تراب) أسفل المخطط — لمخطط التأريض.
  final bool groundBand;
}

/// كل المخططات التوضيحية.
const List<WiringDiagram> allDiagrams = <WiringDiagram>[
  WiringDiagram(
    id: 'single-phase',
    title: 'توزيع أحادي الطور (220 فولت)',
    desc:
        'من العداد للقاطع الرئيسي، ثم الـ RCD، ثم قواطع الدوائر، ثم الأحمال. الفاز أحمر، والنيوترال أزرق، والأرضي أخضر.',
    boxes: <DiagramBox>[
      DiagramBox(id: 'src', label: 'عداد 220V', x: 0.02, y: 0.35, w: 0.16, h: 0.22),
      DiagramBox(id: 'main', label: 'قاطع رئيسي', x: 0.24, y: 0.35, w: 0.16, h: 0.22),
      DiagramBox(id: 'rcd', label: 'RCD 30mA', x: 0.46, y: 0.35, w: 0.16, h: 0.22),
      DiagramBox(id: 'mcb', label: 'قاطع MCB', x: 0.68, y: 0.35, w: 0.16, h: 0.22),
      DiagramBox(id: 'load', label: 'حمل (لمبة)', x: 0.68, y: 0.72, w: 0.16, h: 0.22),
    ],
    wires: <DiagramWire>[
      DiagramWire(fromX: 0.18, fromY: 0.46, toX: 0.24, toY: 0.46, color: WireColors.live, label: 'L'),
      DiagramWire(fromX: 0.40, fromY: 0.46, toX: 0.46, toY: 0.46, color: WireColors.live),
      DiagramWire(fromX: 0.62, fromY: 0.46, toX: 0.68, toY: 0.46, color: WireColors.live),
      DiagramWire(fromX: 0.76, fromY: 0.57, toX: 0.76, toY: 0.72, color: WireColors.live),
      DiagramWire(fromX: 0.76, fromY: 0.94, toX: 0.10, toY: 0.94, color: WireColors.neutral, label: 'N'),
      DiagramWire(fromX: 0.10, fromY: 0.94, toX: 0.10, toY: 0.57, color: WireColors.neutral),
    ],
  ),
  WiringDiagram(
    id: 'earthing',
    title: 'التأريض',
    desc:
        'قضيب نحاس في الأرض يوصل بسلك أخضر/أصفر لبارة الأرضي في اللوحة، ومنها لأجسام كل الأجهزة. الأرضي إلزامي ولا يغني عنه الـ RCD.',
    boxes: <DiagramBox>[
      DiagramBox(id: 'rod', label: 'قضيب نحاس 3م', x: 0.05, y: 0.70, w: 0.20, h: 0.20),
      DiagramBox(id: 'bus', label: 'بارة أرضي', x: 0.40, y: 0.30, w: 0.20, h: 0.20),
      DiagramBox(id: 'dev', label: 'جسم جهاز', x: 0.75, y: 0.30, w: 0.20, h: 0.20),
      DiagramBox(id: 'board', label: 'لوحة توزيع', x: 0.40, y: 0.05, w: 0.20, h: 0.14),
    ],
    wires: <DiagramWire>[
      DiagramWire(fromX: 0.25, fromY: 0.80, toX: 0.50, toY: 0.50, color: WireColors.earth),
      DiagramWire(fromX: 0.60, fromY: 0.40, toX: 0.75, toY: 0.40, color: WireColors.earth),
    ],
    groundBand: true,
  ),
  WiringDiagram(
    id: 'mcb',
    title: 'توصيل قاطع MCB',
    desc:
        'الفاز يدخل القاطع من فوق ويخرج من تحت للدائرة. النيوترال يروح على البارة مباشرة من غير ما يعدي على القاطع.',
    boxes: <DiagramBox>[
      DiagramBox(id: 'in', label: 'دخول فاز', x: 0.35, y: 0.05, w: 0.30, h: 0.16),
      DiagramBox(id: 'mcb', label: 'قاطع MCB', x: 0.35, y: 0.30, w: 0.30, h: 0.28),
      DiagramBox(id: 'out', label: 'دائرة الإنارة', x: 0.35, y: 0.68, w: 0.30, h: 0.16),
      DiagramBox(id: 'n', label: 'بارة نيوترال', x: 0.75, y: 0.30, w: 0.20, h: 0.28),
    ],
    wires: <DiagramWire>[
      DiagramWire(fromX: 0.50, fromY: 0.21, toX: 0.50, toY: 0.30, color: WireColors.live, label: 'L'),
      DiagramWire(fromX: 0.50, fromY: 0.58, toX: 0.50, toY: 0.68, color: WireColors.live),
      DiagramWire(fromX: 0.65, fromY: 0.76, toX: 0.85, toY: 0.58, color: WireColors.neutral, label: 'N'),
    ],
  ),
  WiringDiagram(
    id: 'two-way',
    title: 'لمبة بمفتاحين (ديفاتير)',
    desc:
        'الفاز يدخل المفتاح الأول، والسلكان الوسيطان بين المفتاحين، والخروج من المفتاح الثاني للمبة — تشغّل وتطفي من مكانين.',
    boxes: <DiagramBox>[
      DiagramBox(id: 'src', label: 'فاز', x: 0.02, y: 0.40, w: 0.14, h: 0.20),
      DiagramBox(id: 's1', label: 'مفتاح 1', x: 0.28, y: 0.40, w: 0.16, h: 0.20),
      DiagramBox(id: 's2', label: 'مفتاح 2', x: 0.58, y: 0.40, w: 0.16, h: 0.20),
      DiagramBox(id: 'lamp', label: 'لمبة', x: 0.84, y: 0.40, w: 0.14, h: 0.20),
    ],
    wires: <DiagramWire>[
      DiagramWire(fromX: 0.16, fromY: 0.50, toX: 0.28, toY: 0.50, color: WireColors.live),
      DiagramWire(fromX: 0.36, fromY: 0.44, toX: 0.58, toY: 0.30, color: WireColors.control, label: 'وسيط'),
      DiagramWire(fromX: 0.36, fromY: 0.56, toX: 0.58, toY: 0.72, color: WireColors.control),
      DiagramWire(fromX: 0.74, fromY: 0.50, toX: 0.84, toY: 0.50, color: WireColors.live),
      DiagramWire(fromX: 0.91, fromY: 0.60, toX: 0.91, toY: 0.85, color: WireColors.neutral),
      DiagramWire(fromX: 0.91, fromY: 0.85, toX: 0.09, toY: 0.85, color: WireColors.neutral, label: 'N'),
      DiagramWire(fromX: 0.09, fromY: 0.85, toX: 0.09, toY: 0.60, color: WireColors.neutral),
    ],
  ),
  WiringDiagram(
    id: 'socket',
    title: 'توصيل مأخذ (بريزة)',
    desc:
        'كل سلك في مكانه: الفاز والنيوترال والأرضي. البريزة من غير أرضي مش آمنة حتى مع وجود RCD.',
    boxes: <DiagramBox>[
      DiagramBox(id: 'src', label: 'مصدر', x: 0.02, y: 0.40, w: 0.16, h: 0.22),
      DiagramBox(id: 'so', label: 'بريزة', x: 0.70, y: 0.30, w: 0.26, h: 0.42),
    ],
    wires: <DiagramWire>[
      DiagramWire(fromX: 0.18, fromY: 0.44, toX: 0.70, toY: 0.38, color: WireColors.live, label: 'L'),
      DiagramWire(fromX: 0.18, fromY: 0.51, toX: 0.70, toY: 0.51, color: WireColors.neutral, label: 'N'),
      DiagramWire(fromX: 0.18, fromY: 0.58, toX: 0.70, toY: 0.64, color: WireColors.earth, label: 'E'),
    ],
  ),
  WiringDiagram(
    id: 'board',
    title: 'لوحة التوزيع',
    desc:
        'من فوق: الدخول الرئيسي والقاطع الرئيسي والـ RCD، وتحت: قواطع الدوائر، وعلى الجنب: بارات النيوترال والأرضي.',
    boxes: <DiagramBox>[
      DiagramBox(id: 'main', label: 'قاطع رئيسي', x: 0.30, y: 0.06, w: 0.40, h: 0.16),
      DiagramBox(id: 'rcd', label: 'RCD', x: 0.30, y: 0.28, w: 0.40, h: 0.16),
      DiagramBox(id: 'c1', label: 'إنارة 10A', x: 0.08, y: 0.52, w: 0.26, h: 0.16),
      DiagramBox(id: 'c2', label: 'برايز 16A', x: 0.37, y: 0.52, w: 0.26, h: 0.16),
      DiagramBox(id: 'c3', label: 'تكييف 25A', x: 0.66, y: 0.52, w: 0.26, h: 0.16),
      DiagramBox(id: 'n', label: 'بارة N', x: 0.08, y: 0.76, w: 0.40, h: 0.14),
      DiagramBox(id: 'e', label: 'بارة E', x: 0.52, y: 0.76, w: 0.40, h: 0.14),
    ],
    wires: <DiagramWire>[
      DiagramWire(fromX: 0.50, fromY: 0.22, toX: 0.50, toY: 0.28, color: WireColors.live),
      DiagramWire(fromX: 0.50, fromY: 0.44, toX: 0.21, toY: 0.52, color: WireColors.live),
      DiagramWire(fromX: 0.50, fromY: 0.44, toX: 0.50, toY: 0.52, color: WireColors.live),
      DiagramWire(fromX: 0.50, fromY: 0.44, toX: 0.79, toY: 0.52, color: WireColors.live),
    ],
  ),
];

/// رسّام المخططات الموحد: صناديق وأسلاك وتسميات.
class DiagramPainter extends CustomPainter {
  DiagramPainter(this.diagram, {required this.dark});
  final WiringDiagram diagram;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final boxBg = dark ? const Color(0xFF2A2A2A) : Colors.white;
    final textColor = dark ? const Color(0xFFEDEDED) : const Color(0xFF1A1A1A);
    // شريط الأرض (تراب) إن وجد.
    if (diagram.groundBand) {
      final groundPaint = Paint()..color = dark
          ? const Color(0xFF3A2E1A)
          : const Color(0xFFD7CCC8);
      canvas.drawRect(
        Rect.fromLTWH(0, size.height * 0.88, size.width, size.height * 0.12),
        groundPaint,
      );
      _drawText(canvas, 'الأرض (تربة)', Offset(size.width * 0.45, size.height * 0.91), textColor, 11);
    }
    // الأسلاك أولاً (تحت الصناديق).
    for (final wire in diagram.wires) {
      final paint = Paint()
        ..color = wire.color
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke;
      final from = Offset(wire.fromX * size.width, wire.fromY * size.height);
      final to = Offset(wire.toX * size.width, wire.toY * size.height);
      if (wire.dashed) {
        _drawDashedLine(canvas, from, to, paint);
      } else {
        canvas.drawLine(from, to, paint);
      }
      canvas.drawCircle(from, 4, Paint()..color = wire.color);
      canvas.drawCircle(to, 4, Paint()..color = wire.color);
      if (wire.label != null) {
        final mid = Offset((from.dx + to.dx) / 2, (from.dy + to.dy) / 2 - 12);
        _drawText(canvas, wire.label!, mid, wire.color, 12);
      }
    }
    // الصناديق.
    for (final box in diagram.boxes) {
      final rect = Rect.fromLTWH(
        box.x * size.width,
        box.y * size.height,
        box.w * size.width,
        box.h * size.height,
      );
      final paint = Paint()
        ..color = box.color ?? boxBg
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        paint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        Paint()
          ..color = const Color(0xFF0D47A1)
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );
      _drawText(
        canvas,
        box.label,
        Offset(rect.center.dx, rect.center.dy),
        textColor,
        12,
        centered: true,
      );
    }
  }

  void _drawDashedLine(Canvas canvas, Offset from, Offset to, Paint paint) {
    const dash = 8.0;
    const gap = 6.0;
    final total = (to - from).distance;
    var drawn = 0.0;
    while (drawn < total) {
      final start = from + (to - from) * (drawn / total);
      final end = from + (to - from) * ((drawn + dash) / total);
      canvas.drawLine(start, end, paint);
      drawn += dash + gap;
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset at,
    Color color,
    double fontSize, {
    bool centered = false,
  }) {
    final span = TextSpan(
      text: text,
      style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold),
    );
    final tp = TextPainter(
      text: span,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout(maxWidth: 200);
    final offset = centered
        ? Offset(at.dx - tp.width / 2, at.dy - tp.height / 2)
        : at;
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant DiagramPainter oldDelegate) =>
      oldDelegate.diagram != diagram || oldDelegate.dark != dark;
}

/// صفحة قائمة الرسوم التوضيحية.
class DiagramsPage extends StatelessWidget {
  const DiagramsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: const BrandAppBar(showBack: true, title: 'رسوم توضيحية'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          Card(
            color: AppColors.infoBg(context),
            child: const ListTile(
              leading: Icon(Icons.palette, color: AppColors.primary),
              title: Text('ألوان الأسلاك المصرية'),
              subtitle: Text(
                'فاز: أحمر/بني · نيوترال: أزرق · أرضي: أخضر/أصفر · تحكم: كهرماني',
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...allDiagrams.map((d) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        d.title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: dark
                              ? const Color(0xFF1E1E1E)
                              : const Color(0xFFF7F9FC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Theme.of(context).dividerColor,
                          ),
                        ),
                        child: AspectRatio(
                          aspectRatio: 16 / 10,
                          child: CustomPaint(
                            painter: DiagramPainter(d, dark: dark),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(d.desc, style: const TextStyle(height: 1.6)),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
