// training_router_test.dart — اختبارات راوتر الأسلاك (1.4.1)
// - مسارات حل كل التمارين: مفيش سلك بيعدّي من مستطيل عقدة تالتة،
//   والأطراف تنتهي عند حافة شكل الجهاز مش مركزه.
// - تمرين المفتاحين: مفيش قطع متطابقة (متداخلة) بين سلكين.
// - الممرات: القطع المتطابقة تتباعد ±7px.
// - تفادي عقدة واقفة على الخط مباشرة.
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahraba_al_mabani/core/training.dart';

/// هل النقطة على حدود المستطيل (بتسامح نصف بكسل)؟
bool _onRectEdge(Offset p, Rect rect) {
  const eps = 0.6;
  final onVertical =
      (p.dx - rect.left).abs() < eps || (p.dx - rect.right).abs() < eps;
  final withinY = p.dy >= rect.top - eps && p.dy <= rect.bottom + eps;
  final onHorizontal =
      (p.dy - rect.top).abs() < eps || (p.dy - rect.bottom).abs() < eps;
  final withinX = p.dx >= rect.left - eps && p.dx <= rect.right + eps;
  return (onVertical && withinY) || (onHorizontal && withinX);
}

/// هل قطعتان متطابقتان (نفس الاتجاه والإحداثي وتداخل في المدى)؟
bool _segmentsIdentical(Offset a1, Offset b1, Offset a2, Offset b2) {
  if ((a1.dy - b1.dy).abs() < 0.5 && (a2.dy - b2.dy).abs() < 0.5) {
    if ((a1.dy - a2.dy).abs() >= 1.0) return false;
    final overlap = math.min(math.max(a1.dx, b1.dx), math.max(a2.dx, b2.dx)) -
        math.max(math.min(a1.dx, b1.dx), math.min(a2.dx, b2.dx));
    return overlap > 1.0;
  }
  if ((a1.dx - b1.dx).abs() < 0.5 && (a2.dx - b2.dx).abs() < 0.5) {
    if ((a1.dx - a2.dx).abs() >= 1.0) return false;
    final overlap = math.min(math.max(a1.dy, b1.dy), math.max(a2.dy, b2.dy)) -
        math.max(math.min(a1.dy, b1.dy), math.min(a2.dy, b2.dy));
    return overlap > 1.0;
  }
  return false;
}

void main() {
  const boards = <Size>[Size(600, 400), Size(360, 270)];

  group('راوتر الأسلاك — كل التمارين', () {
    for (final board in boards) {
      test('لوحة ${board.width.toInt()}×${board.height.toInt()}: '
          'لا سلك يمر بعقدة ثالثة، والأطراف عند الحواف', () {
        for (final ex in wireExercises) {
          final paths = routeExerciseWires(ex, ex.expected, board);
          expect(paths.length, ex.expected.length);
          for (var i = 0; i < ex.expected.length; i++) {
            final pair = ex.expected[i];
            final pts = paths[i];
            expect(pts, isNotEmpty,
                reason: 'مسار ${pair.$1}→${pair.$2} في ${ex.id}');
            final centers = <String, Offset>{
              for (final n in ex.nodes)
                n.id: Offset(n.x * board.width, n.y * board.height),
            };
            // الأطراف عند حافة شكل الجهاز (مش مركزه).
            expect(_onRectEdge(pts.first, wireNodeRect(centers[pair.$1]!)),
                true,
                reason: 'بداية ${pair.$1}→${pair.$2} في ${ex.id}');
            expect(_onRectEdge(pts.last, wireNodeRect(centers[pair.$2]!)),
                true,
                reason: 'نهاية ${pair.$1}→${pair.$2} في ${ex.id}');
            // لا قطعة تمر بمستطيل عقدة ثالثة (مع الهامش).
            for (final node in ex.nodes) {
              if (node.id == pair.$1 || node.id == pair.$2) continue;
              final rect = nodeObstacleRect(centers[node.id]!);
              for (var s = 0; s < pts.length - 1; s++) {
                expect(wireSegmentHitsRect(pts[s], pts[s + 1], rect), false,
                    reason: 'سلك ${pair.$1}→${pair.$2} يمر بعقدة '
                        '${node.id} في ${ex.id}');
              }
            }
          }
        }
      });
    }

    test('تمرين المفتاحين: مسارات الحل مفيهاش قطع متطابقة', () {
      final ex = wireExercises.firstWhere((e) => e.id == 'two-way');
      for (final board in boards) {
        final paths = routeExerciseWires(ex, ex.expected, board);
        for (var i = 0; i < paths.length; i++) {
          for (var j = i + 1; j < paths.length; j++) {
            for (var s1 = 0; s1 < paths[i].length - 1; s1++) {
              for (var s2 = 0; s2 < paths[j].length - 1; s2++) {
                expect(
                  _segmentsIdentical(paths[i][s1], paths[i][s1 + 1],
                      paths[j][s2], paths[j][s2 + 1]),
                  false,
                  reason: 'قطع متطابقة بين سلك $i وسلك $j '
                      'في لوحة ${board.width.toInt()}×${board.height.toInt()}',
                );
              }
            }
          }
        }
      }
    });
  });

  group('تفادي عقدة على الخط', () {
    test('عقدة ثالثة في منتصف الخط تماماً → المسار يلتف حولها', () {
      const board = Size(400, 300);
      const a = Offset(60, 100);
      const b = Offset(300, 100);
      final pts = routeWirePoints(a, b, board, <Offset>[const Offset(180, 100)]);
      expect(pts, isNotEmpty);
      final rect = nodeObstacleRect(const Offset(180, 100));
      for (var s = 0; s < pts.length - 1; s++) {
        expect(wireSegmentHitsRect(pts[s], pts[s + 1], rect), false);
      }
      expect(_onRectEdge(pts.first, wireNodeRect(a)), true);
      expect(_onRectEdge(pts.last, wireNodeRect(b)), true);
      // المسار أطول من الخط المستقيم (لأنه التف حول العقدة).
      var len = 0.0;
      for (var s = 0; s < pts.length - 1; s++) {
        len += (pts[s + 1] - pts[s]).distance;
      }
      expect(len, greaterThan((b - a).distance));
    });
  });

  group('الممرات (lanes)', () {
    test('قطعتان أفقيتان متطابقتان تتباعدان ±7px', () {
      final lanes = applyWireLanes(<List<Offset>>[
        <Offset>[const Offset(0, 100), const Offset(200, 100)],
        <Offset>[const Offset(50, 100), const Offset(250, 100)],
      ]);
      final y0 = lanes[0][0].dy;
      final y1 = lanes[1][0].dy;
      expect((y0 - y1).abs(), 14.0);
      expect(y0, 93.0);
      expect(y1, 107.0);
    });

    test('قطع منفصلة (إحداثي مختلف) لا تتحرك', () {
      final lanes = applyWireLanes(<List<Offset>>[
        <Offset>[const Offset(0, 100), const Offset(200, 100)],
        <Offset>[const Offset(0, 150), const Offset(200, 150)],
      ]);
      expect(lanes[0][0].dy, 100.0);
      expect(lanes[1][0].dy, 150.0);
    });

    test('نفس الإحداثي بلا تداخل في المدى لا يتحرك', () {
      final lanes = applyWireLanes(<List<Offset>>[
        <Offset>[const Offset(0, 100), const Offset(100, 100)],
        <Offset>[const Offset(200, 100), const Offset(300, 100)],
      ]);
      expect(lanes[0][0].dy, 100.0);
      expect(lanes[1][0].dy, 100.0);
    });
  });

  group('حالات حدية', () {
    test('زوج بطرف مفقود يرجع مساراً فارغاً مع الحفاظ على الترتيب', () {
      final ex = wireExercises.first;
      final paths = routeExerciseWires(
        ex,
        <WirePair>[('L', 'nope'), ex.expected.first],
        const Size(600, 400),
      );
      expect(paths.length, 2);
      expect(paths[0], isEmpty);
      expect(paths[1], isNotEmpty);
    });
  });
}
