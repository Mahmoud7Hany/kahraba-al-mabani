// ══ model3d_engine.dart — محرك إسقاط 3D ══
// بيعمل إيه: يحوّل مشهد ثلاثي الأبعاد (علبة توصيل وأسلاك) لإسقاط منظور ثنائي الأبعاد قابل للرسم، مع اختيار الأجزاء بالضغط.
// أهم اللي جواه: Vec3 وFace3D وCylinder3D وProjectedFace وProjectedCylinder وJunctionBoxScene وJunctionBoxLayout وpointInPolygon.
// تعدّل إيه فين: أي شكل أو ترتيب أجزاء في مشهد علبة التوصيل: من هنا؛ الرسم نفسه في features/models.
// بيعتمد على: dart:math وdart:ui — وبيستخدمه models_page.

// model3d_engine.dart — محرك إسقاط 3D برمجي صغير (بلا حزم خارجية).
// يحوّل مشهداً ثلاثي الأبعاد (علبة توصيل: متوازي مستطيلات + أسلاك
// أسطوانية) إلى إسقاط منظور ثنائي الأبعاد قابل للرسم بـ CustomPaint،
// مع hit-test على الإسقاط نفسه لاختيار الأجزاء بالضغط.
// كل الدوال هنا نقية (رياضيات فقط) وقابلة للاختبار بلا ويدجت.
import 'dart:math' as math;
import 'dart:ui';

/// أقصى زاوية تدوير بالراديان — نفس مدى السحب في شاشة النماذج.
const double maxRotX = 0.6;
const double maxRotY = 0.9;

/// بعد الكاميرا عن مركز المشهد (كلما كبر قلّ تشوّه المنظور).
const double defaultCameraDistance = 4.0;

/// نقطة في الفضاء (y لأعلى، وz نحو المشاهِد).
class Vec3 {
  const Vec3(this.x, this.y, this.z);
  final double x;
  final double y;
  final double z;

  /// تدوير حول محور x.
  Vec3 rotatedX(double angle) {
    final c = math.cos(angle);
    final s = math.sin(angle);
    return Vec3(x, y * c - z * s, y * s + z * c);
  }

  /// تدوير حول محور y.
  Vec3 rotatedY(double angle) {
    final c = math.cos(angle);
    final s = math.sin(angle);
    return Vec3(x * c + z * s, y, -x * s + z * c);
  }
}

/// إسقاط منظور لنقطة: كلما اقتربت النقطة من الكاميرا (z أكبر)
/// كبرت صورتها وابتعَدت عن المركز.
Offset projectPoint(
  Vec3 v, {
  required Offset center,
  required double scale,
  double cameraDistance = defaultCameraDistance,
}) {
  final factor = cameraDistance / (cameraDistance - v.z);
  return Offset(
    center.dx + v.x * scale * factor,
    center.dy - v.y * scale * factor,
  );
}

/// عامل المنظور عند عمق معيّن (يستخدم لتكبير نصف قطر الأسطوانة
/// كلما اقتربت من الكاميرا).
double perspectiveFactor(
  double z, {
  double cameraDistance = defaultCameraDistance,
}) =>
    cameraDistance / (cameraDistance - z);

/// تفتيح/تغميق لون بعامل (1.0 = كما هو، أقل من 1 يغمّق).
Color shadeColor(Color color, double factor) {
  int channel(int value) => (value * factor).round().clamp(0, 255);
  return Color.fromARGB(
    color.alpha,
    channel(color.red),
    channel(color.green),
    channel(color.blue),
  );
}

/// تحويل زاوية الدوران حول y من راديان إلى درجات.
double rotYToDegrees(double rotY) => rotY * 180 / math.pi;

/// وجه مسطّح في المشهد (أحد وجوه العلبة).
class Face3D {
  const Face3D({
    required this.id,
    required this.partId,
    required this.vertices,
    required this.color,
  });

  /// معرّف الوجه: front/back/top/bottom/left/right.
  final String id;

  /// معرّف الجزء الذي ينتمي إليه الوجه (مثلاً 'box').
  final String partId;

  /// رؤوس الوجه (4 رؤوس بترتيب حول الوجه).
  final List<Vec3> vertices;

  /// اللون بعد التظليل (كل وجه بتظليل مختلف ليبان العمق).
  final Color color;
}

/// أسطوانة في المشهد (سلك يمر في العلبة).
class Cylinder3D {
  const Cylinder3D({
    required this.start,
    required this.end,
    required this.radius,
    required this.color,
    required this.partId,
  });
  final Vec3 start;
  final Vec3 end;

  /// نصف القطر بوحدات المشهد.
  final double radius;
  final Color color;

  /// معرّف الجزء (مثلاً 'wire-l').
  final String partId;
}

/// عنصر مسقَط جاهز للرسم أو للـ hit-test.
abstract class ProjectedDrawable {
  /// متوسط العمق (z) بعد التدوير — الأكبر أقرب للكاميرا.
  double get avgZ;

  /// معرّف الجزء.
  String get partId;
}

/// وجه مسقَط على الشاشة.
class ProjectedFace extends ProjectedDrawable {
  ProjectedFace({
    required this.id,
    required this.partId,
    required this.polygon,
    required this.color,
    required this.avgZ,
  });
  final String id;
  @override
  final String partId;

  /// رؤوس المضلّع على الشاشة.
  final List<Offset> polygon;
  final Color color;
  @override
  final double avgZ;
}

/// أسطوانة مسقَطة على الشاشة (قطعة مستقيمة + نصف قطر بالبكسل).
class ProjectedCylinder extends ProjectedDrawable {
  ProjectedCylinder({
    required this.partId,
    required this.start,
    required this.end,
    required this.radiusPx,
    required this.color,
    required this.avgZ,
  });
  @override
  final String partId;
  final Offset start;
  final Offset end;

  /// نصف القطر بالبكسل بعد المنظور.
  final double radiusPx;
  final Color color;
  @override
  final double avgZ;

  /// نقطة منتصف الأسطوانة على الشاشة.
  Offset get mid => Offset(
        (start.dx + end.dx) / 2,
        (start.dy + end.dy) / 2,
      );
}

/// مشهد علبة التوصيل كاملاً (وجوه + أسلاك) بإحداثيات المشهد.
class JunctionBoxScene {
  JunctionBoxScene({
    required this.faces,
    required this.cylinders,
  });
  final List<Face3D> faces;
  final List<Cylinder3D> cylinders;
}

/// أبعاد العلبة بوحدات المشهد (نصف العرض/الارتفاع/العمق).
const double _boxHalfWidth = 0.8;
const double _boxHalfHeight = 0.6;
const double _boxHalfDepth = 0.25;

/// طول السلك من المركز (يمتد خارج العلبة من الجهتين).
const double _wireHalfLength = 1.15;

/// نصف قطر السلك بوحدات المشهد.
const double _wireRadius = 0.09;

/// ارتفاعات الأسلاك الثلاثة (فاز/نيوترال/أرضي).
const List<double> _wireHeights = <double>[0.32, 0.0, -0.32];

/// يبني مشهد علبة التوصيل: متوازي مستطيلات بعمق حقيقي (6 وجوه،
/// كل وجه بتظليل مختلف) + 3 أسلاك أسطوانية تمر في العلبة.
JunctionBoxScene buildJunctionBoxScene({
  required Color boxColor,
  required Color wirePhaseColor,
  required Color wireNeutralColor,
  required Color wireEarthColor,
}) {
  const hw = _boxHalfWidth;
  const hh = _boxHalfHeight;
  const hd = _boxHalfDepth;
  final faces = <Face3D>[
    Face3D(
      id: 'front',
      partId: 'box',
      color: shadeColor(boxColor, 1.0),
      vertices: const <Vec3>[
        Vec3(-hw, hh, hd),
        Vec3(hw, hh, hd),
        Vec3(hw, -hh, hd),
        Vec3(-hw, -hh, hd),
      ],
    ),
    Face3D(
      id: 'back',
      partId: 'box',
      color: shadeColor(boxColor, 0.55),
      vertices: const <Vec3>[
        Vec3(hw, hh, -hd),
        Vec3(-hw, hh, -hd),
        Vec3(-hw, -hh, -hd),
        Vec3(hw, -hh, -hd),
      ],
    ),
    Face3D(
      id: 'top',
      partId: 'box',
      color: shadeColor(boxColor, 0.88),
      vertices: const <Vec3>[
        Vec3(-hw, hh, -hd),
        Vec3(hw, hh, -hd),
        Vec3(hw, hh, hd),
        Vec3(-hw, hh, hd),
      ],
    ),
    Face3D(
      id: 'bottom',
      partId: 'box',
      color: shadeColor(boxColor, 0.62),
      vertices: const <Vec3>[
        Vec3(-hw, -hh, hd),
        Vec3(hw, -hh, hd),
        Vec3(hw, -hh, -hd),
        Vec3(-hw, -hh, -hd),
      ],
    ),
    Face3D(
      id: 'right',
      partId: 'box',
      color: shadeColor(boxColor, 0.72),
      vertices: const <Vec3>[
        Vec3(hw, hh, hd),
        Vec3(hw, hh, -hd),
        Vec3(hw, -hh, -hd),
        Vec3(hw, -hh, hd),
      ],
    ),
    Face3D(
      id: 'left',
      partId: 'box',
      color: shadeColor(boxColor, 0.82),
      vertices: const <Vec3>[
        Vec3(-hw, hh, -hd),
        Vec3(-hw, hh, hd),
        Vec3(-hw, -hh, hd),
        Vec3(-hw, -hh, -hd),
      ],
    ),
  ];
  final wireColors = <Color>[wirePhaseColor, wireNeutralColor, wireEarthColor];
  const wireIds = <String>['wire-l', 'wire-n', 'wire-e'];
  final cylinders = <Cylinder3D>[
    for (var i = 0; i < 3; i++)
      Cylinder3D(
        start: Vec3(-_wireHalfLength, _wireHeights[i], 0),
        end: Vec3(_wireHalfLength, _wireHeights[i], 0),
        radius: _wireRadius,
        color: wireColors[i],
        partId: wireIds[i],
      ),
  ];
  return JunctionBoxScene(faces: faces, cylinders: cylinders);
}

/// يسقِط أسطوانة واحدة (تدوير ثم منظور).
ProjectedCylinder projectCylinder(
  Cylinder3D cylinder, {
  required Offset center,
  required double scale,
  double rotX = 0,
  double rotY = 0,
  double cameraDistance = defaultCameraDistance,
}) {
  Vec3 rotate(Vec3 v) => v.rotatedY(rotY).rotatedX(rotX);
  final start = rotate(cylinder.start);
  final end = rotate(cylinder.end);
  final midZ = (start.z + end.z) / 2;
  return ProjectedCylinder(
    partId: cylinder.partId,
    start: projectPoint(
      start,
      center: center,
      scale: scale,
      cameraDistance: cameraDistance,
    ),
    end: projectPoint(
      end,
      center: center,
      scale: scale,
      cameraDistance: cameraDistance,
    ),
    radiusPx: cylinder.radius *
        scale *
        perspectiveFactor(midZ, cameraDistance: cameraDistance),
    color: cylinder.color,
    avgZ: midZ,
  );
}

/// تخطيط العلبة الجاهز للرسم: كل العناصر مسقَطة ومرتّبة من
/// الأبعد للأقرب (painter's algorithm) فيبدو العمق صحيحاً.
class JunctionBoxLayout {
  JunctionBoxLayout({required List<ProjectedDrawable> drawables})
      : drawables = List<ProjectedDrawable>.unmodifiable(drawables);

  /// العناصر مرتّبة من الأبعد (يُرسم أولاً) للأقرب (يُرسم أخيراً).
  final List<ProjectedDrawable> drawables;

  List<ProjectedFace> get faces =>
      drawables.whereType<ProjectedFace>().toList();

  List<ProjectedCylinder> get cylinders =>
      drawables.whereType<ProjectedCylinder>().toList();

  /// الوجه الأمامي للعلبة (تُكتب عليه التسمية).
  ProjectedFace? get frontFace {
    for (final face in faces) {
      if (face.id == 'front') return face;
    }
    return null;
  }
}

/// يبني تخطيط العلبة لحجم وزاويتَي تدوير معيّنين.
JunctionBoxLayout layoutJunctionBox({
  required Size size,
  required double rotX,
  required double rotY,
  required Color boxColor,
  required Color wirePhaseColor,
  required Color wireNeutralColor,
  required Color wireEarthColor,
  double cameraDistance = defaultCameraDistance,
}) {
  final center = Offset(size.width / 2, size.height / 2);
  // المقياس يترك هامشاً حول المشهد حتى مع أقصى تدوير.
  final scale = math.min(size.width, size.height) * 0.32;
  Vec3 rotate(Vec3 v) => v.rotatedY(rotY).rotatedX(rotX);
  final scene = buildJunctionBoxScene(
    boxColor: boxColor,
    wirePhaseColor: wirePhaseColor,
    wireNeutralColor: wireNeutralColor,
    wireEarthColor: wireEarthColor,
  );
  final drawables = <ProjectedDrawable>[
    for (final face in scene.faces)
      ProjectedFace(
        id: face.id,
        partId: face.partId,
        polygon: face.vertices
            .map((v) => projectPoint(
                  rotate(v),
                  center: center,
                  scale: scale,
                  cameraDistance: cameraDistance,
                ))
            .toList(),
        color: face.color,
        avgZ: face.vertices
                .map((v) => rotate(v).z)
                .reduce((a, b) => a + b) /
            face.vertices.length,
      ),
    for (final cylinder in scene.cylinders)
      projectCylinder(
        cylinder,
        center: center,
        scale: scale,
        rotX: rotX,
        rotY: rotY,
        cameraDistance: cameraDistance,
      ),
  ];
  // الأبعد أولاً (يُرسم أولاً فيُغطّيه الأقرب) — ترتيب الوجوه بالعمق.
  drawables.sort((a, b) => a.avgZ.compareTo(b.avgZ));
  return JunctionBoxLayout(drawables: drawables);
}

/// هل النقطة داخل مضلّع؟ (خوارزمية شعاع ray casting).
bool pointInPolygon(Offset point, List<Offset> polygon) {
  var inside = false;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final a = polygon[i];
    final b = polygon[j];
    final crosses = (a.dy > point.dy) != (b.dy > point.dy);
    if (crosses) {
      final xAtY = (b.dx - a.dx) * (point.dy - a.dy) / (b.dy - a.dy) + a.dx;
      if (point.dx < xAtY) inside = !inside;
    }
  }
  return inside;
}

/// أقصر مسافة من نقطة إلى قطعة مستقيمة.
double distancePointToSegment(Offset point, Offset a, Offset b) {
  final ab = b - a;
  final lengthSq = ab.dx * ab.dx + ab.dy * ab.dy;
  if (lengthSq == 0) return (point - a).distance;
  var t = ((point - a).dx * ab.dx + (point - a).dy * ab.dy) / lengthSq;
  t = t.clamp(0.0, 1.0);
  final closest = a + ab * t;
  return (point - closest).distance;
}

/// hit-test على إسقاط العلبة: يرجع معرّف أقرب جزء تحت النقطة
/// (وجوه العلبة بـ point-in-polygon، والأسلاك بمسافة نقطة-لقطعة)،
/// أو null لو النقطة خارج النموذج.
String? hitTestJunctionBox(
  Offset point,
  JunctionBoxLayout layout, {
  double tolerance = 2.0,
}) {
  // من الأقرب للأبعد: أول عنصر يطابق هو الظاهر فوق غيره.
  final nearestFirst = layout.drawables.reversed.toList();
  for (final drawable in nearestFirst) {
    if (drawable is ProjectedFace) {
      if (pointInPolygon(point, drawable.polygon)) return drawable.partId;
    } else if (drawable is ProjectedCylinder) {
      final distance = distancePointToSegment(point, drawable.start, drawable.end);
      if (distance <= drawable.radiusPx + tolerance) return drawable.partId;
    }
  }
  return null;
}
