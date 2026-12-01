// model3d_engine_test.dart — اختبارات محرك الإسقاط 3D
// (رياضيات نقية: تدوير، إسقاط منظور، ترتيب الوجوه بالعمق،
// إسقاط الأسطوانة، hit-test).
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/core/model3d_engine.dart';

const _center = Offset(120, 120);
const _size = Size(240, 240);

JunctionBoxLayout _layout({double rotX = 0, double rotY = 0}) =>
    layoutJunctionBox(
      size: _size,
      rotX: rotX,
      rotY: rotY,
      boxColor: const Color(0xFFFFF3E0),
      wirePhaseColor: const Color(0xFFB71C1C),
      wireNeutralColor: const Color(0xFF1565C0),
      wireEarthColor: const Color(0xFF7CB342),
    );

void main() {
  group('تدوير Vec3', () {
    test('rotateY ‏90° يحوّل +X إلى -Z', () {
      final v = const Vec3(1, 0, 0).rotatedY(math.pi / 2);
      expect(v.x, closeTo(0, 1e-9));
      expect(v.y, closeTo(0, 1e-9));
      expect(v.z, closeTo(-1, 1e-9));
    });

    test('rotateX ‏90° يحوّل +Y إلى +Z', () {
      final v = const Vec3(0, 1, 0).rotatedX(math.pi / 2);
      expect(v.x, closeTo(0, 1e-9));
      expect(v.y, closeTo(0, 1e-9));
      expect(v.z, closeTo(1, 1e-9));
    });

    test('التدوير يحافظ على الطول', () {
      const v = Vec3(0.5, -0.8, 0.3);
      final rotated = v.rotatedY(0.7).rotatedX(-0.4);
      final before = math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z);
      final after = math.sqrt(
        rotated.x * rotated.x + rotated.y * rotated.y + rotated.z * rotated.z,
      );
      expect(after, closeTo(before, 1e-9));
    });
  });

  group('إسقاط المنظور', () {
    test('الأصل يُسقط على المركز', () {
      final p = projectPoint(
        const Vec3(0, 0, 0),
        center: _center,
        scale: 80,
      );
      expect(p.dx, closeTo(120, 1e-9));
      expect(p.dy, closeTo(120, 1e-9));
    });

    test('النقطة الأقرب للكاميرا تُكبَّر أكثر من البعيدة', () {
      final near = projectPoint(
        const Vec3(1, 0, 1),
        center: _center,
        scale: 80,
      );
      final far = projectPoint(
        const Vec3(1, 0, -1),
        center: _center,
        scale: 80,
      );
      expect((near - _center).dx, closeTo(80 * 4 / 3, 1e-6));
      expect((far - _center).dx, closeTo(80 * 4 / 5, 1e-6));
      expect((near - _center).dx, greaterThan((far - _center).dx));
    });

    test('y الموجب (لأعلى) يُسقط فوق المركز', () {
      final p = projectPoint(
        const Vec3(0, 1, 0),
        center: _center,
        scale: 80,
      );
      expect(p.dy, closeTo(40, 1e-9));
    });
  });

  group('ترتيب الوجوه بالعمق', () {
    test('الوجه الأمامي أقرب من الخلفي عند زاوية صفر', () {
      final layout = _layout();
      final faces = layout.faces;
      final front = faces.firstWhere((f) => f.id == 'front');
      final back = faces.firstWhere((f) => f.id == 'back');
      expect(front.avgZ, greaterThan(back.avgZ));
    });

    test('العلبة 6 وجوه و3 أسلاك مرتّبة من الأبعد للأقرب', () {
      final layout = _layout();
      expect(layout.faces.length, 6);
      expect(layout.cylinders.length, 3);
      expect(layout.drawables.length, 9);
      for (var i = 1; i < layout.drawables.length; i++) {
        expect(
          layout.drawables[i].avgZ,
          greaterThanOrEqualTo(layout.drawables[i - 1].avgZ),
        );
      }
    });

    test('عند التدوير حول y يصبح الوجه الأيسر أقرب من الأيمن', () {
      final layout = _layout(rotY: 0.9);
      final faces = layout.faces;
      final left = faces.firstWhere((f) => f.id == 'left');
      final right = faces.firstWhere((f) => f.id == 'right');
      expect(left.avgZ, greaterThan(right.avgZ));
    });

    test('كل الوجوه المسقَطة داخل مساحة الرسم عند زاوية صفر', () {
      final layout = _layout();
      for (final face in layout.faces) {
        for (final point in face.polygon) {
          expect(point.dx, inInclusiveRange(0, 240));
          expect(point.dy, inInclusiveRange(0, 240));
        }
      }
    });
  });

  group('إسقاط الأسطوانة', () {
    test('الأسطوانة الأفقية تُسقط قطعة أفقية بنصف قطر متناسب', () {
      final projected = projectCylinder(
        const Cylinder3D(
          start: Vec3(-1, 0, 0),
          end: Vec3(1, 0, 0),
          radius: 0.09,
          color: Color(0xFFB71C1C),
          partId: 'wire-l',
        ),
        center: _center,
        scale: 80,
      );
      expect(projected.start.dy, closeTo(120, 1e-9));
      expect(projected.end.dy, closeTo(120, 1e-9));
      expect(projected.start.dx, closeTo(40, 1e-9));
      expect(projected.end.dx, closeTo(200, 1e-9));
      expect(projected.radiusPx, closeTo(0.09 * 80, 1e-6));
      expect(projected.mid.dx, closeTo(120, 1e-9));
    });

    test('الأسطوانة الأقرب للكاميرا نصف قطرها أكبر', () {
      const base = Cylinder3D(
        start: Vec3(-1, 0, 0),
        end: Vec3(1, 0, 0),
        radius: 0.09,
        color: Color(0xFFB71C1C),
        partId: 'wire-l',
      );
      final atZero = projectCylinder(base, center: _center, scale: 80);
      final near = projectCylinder(
        const Cylinder3D(
          start: Vec3(-1, 0, 1),
          end: Vec3(1, 0, 1),
          radius: 0.09,
          color: Color(0xFFB71C1C),
          partId: 'wire-l',
        ),
        center: _center,
        scale: 80,
      );
      expect(near.radiusPx, greaterThan(atZero.radiusPx));
    });
  });

  group('أدوات هندسية', () {
    test('pointInPolygon: داخل وخارج وعلى الحافة', () {
      const square = <Offset>[
        Offset(0, 0),
        Offset(10, 0),
        Offset(10, 10),
        Offset(0, 10),
      ];
      expect(pointInPolygon(const Offset(5, 5), square), isTrue);
      expect(pointInPolygon(const Offset(20, 5), square), isFalse);
      expect(pointInPolygon(const Offset(5, -1), square), isFalse);
    });

    test('distancePointToSegment: عمودي 3-4-5 ونهاية القطعة', () {
      expect(
        distancePointToSegment(
          const Offset(0, 3),
          const Offset(0, 0),
          const Offset(4, 0),
        ),
        closeTo(3, 1e-9),
      );
      expect(
        distancePointToSegment(
          const Offset(6, 0),
          const Offset(0, 0),
          const Offset(4, 0),
        ),
        closeTo(2, 1e-9),
      );
    });

    test('shadeColor يغمّق ويفتّح', () {
      expect(shadeColor(const Color(0xFFFFFFFF), 0.5), const Color(0xFF808080));
      expect(shadeColor(const Color(0xFF808080), 2.0), const Color(0xFFFFFFFF));
    });

    test('rotYToDegrees: ‏0.9 راديان ≈ 51.6°', () {
      expect(rotYToDegrees(0.9), closeTo(51.57, 0.01));
      expect(rotYToDegrees(0), 0);
    });
  });

  group('hit-test علبة التوصيل', () {
    test('منتصف الوجه الأمامي → جسم العلبة', () {
      expect(hitTestJunctionBox(const Offset(120, 120), _layout()), 'box');
    });

    test('الطرف الأيمن البارز من سلك الفاز → سلك فاز', () {
      final layout = _layout();
      final wire = layout.cylinders.firstWhere((c) => c.partId == 'wire-l');
      final point = Offset.lerp(wire.start, wire.end, 0.95)!;
      expect(hitTestJunctionBox(point, layout), 'wire-l');
    });

    test('الطرف الأيسر البارز من سلك النيوترال → سلك نيوترال', () {
      final layout = _layout();
      final wire = layout.cylinders.firstWhere((c) => c.partId == 'wire-n');
      final point = Offset.lerp(wire.start, wire.end, 0.05)!;
      expect(hitTestJunctionBox(point, layout), 'wire-n');
    });

    test('الطرف الأيمن البارز من سلك الأرضي → سلك أرضي', () {
      final layout = _layout();
      final wire = layout.cylinders.firstWhere((c) => c.partId == 'wire-e');
      final point = Offset.lerp(wire.start, wire.end, 0.95)!;
      expect(hitTestJunctionBox(point, layout), 'wire-e');
    });

    test('خارج النموذج → null', () {
      expect(hitTestJunctionBox(const Offset(5, 5), _layout()), isNull);
      expect(hitTestJunctionBox(const Offset(235, 235), _layout()), isNull);
    });

    test('منتصف السلك (خلف الوجه الأمامي) → جسم العلبة', () {
      final layout = _layout();
      final wire = layout.cylinders.firstWhere((c) => c.partId == 'wire-l');
      expect(hitTestJunctionBox(wire.mid, layout), 'box');
    });
  });
}
