// ══ brand.dart — شعار التطبيق (الصاعقة) ══
// بيعمل إيه: الصاعقة مرسومة بـCustomPainter بخلفية شفافة، فتظهر على أي لون بدون مربع غامق.
// أهم اللي جواه: BoltPainter وBoltIcon وAppLogo.
// تعدّل إيه فين: شكل الصاعقة أو مقاساتها: من هنا؛ لو الشعار اتغيّر لازم الشريط العلوي وشاشة الفتح ياخدوا التغيير تلقائي.
// بيعتمد على: مستقل (Flutter فقط) — بيستخدمه ui.dart وmain.dart.

// brand.dart — شعار التطبيق (الصاعقة) بدون خلفية
// المشكلة في النسخة الأولى: صورة الأيقونة مربعة، فكانت باينة كمربع
// غامق على خلفية شاشة الفتح الزرقاء. الحل هنا: الصاعقة مرسومة
// بـ CustomPainter بخلفية شفافة، فتتحط على أي لون بدون مربع.
import 'package:flutter/material.dart';

/// رسم الصاعقة الكهرمانية بتدرج، بلا أي خلفية.
class BoltPainter extends CustomPainter {
  const BoltPainter();
  @override
  void paint(Canvas canvas, Size size) {
    // مسار الصاعقة داخل مربع 100×140.
    final path = Path()
      ..moveTo(size.width * 0.58, size.height * 0.02)
      ..lineTo(size.width * 0.24, size.height * 0.56)
      ..lineTo(size.width * 0.46, size.height * 0.56)
      ..lineTo(size.width * 0.34, size.height * 0.98)
      ..lineTo(size.width * 0.80, size.height * 0.42)
      ..lineTo(size.width * 0.56, size.height * 0.42)
      ..lineTo(size.width * 0.74, size.height * 0.02)
      ..close();
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[Color(0xFFFFD54F), Color(0xFFFFB300), Color(0xFFFF8F00)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// أيقونة الصاعقة بخلفية شفافة (تُستخدم في شاشة الفتح والترويسة).
class BoltIcon extends StatelessWidget {
  const BoltIcon({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: BoltPainter()),
    );
  }
}

/// شعار التطبيق: دائرة فيها الصاعقة (بلا مربع)، مع الاسم اختيارياً.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 64, this.showName = false});
  final double size;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final logo = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.14),
        border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.5),
      ),
      padding: EdgeInsets.all(size * 0.16),
      child: const BoltIcon(size: 40),
    );
    if (!showName) return logo;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        logo,
        const SizedBox(height: 16),
        const Text(
          'كهرباء المباني',
          style: TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'من الصفر للاحتراف',
          style: TextStyle(color: Color(0xFFFFB300), fontSize: 18),
        ),
      ],
    );
  }
}
