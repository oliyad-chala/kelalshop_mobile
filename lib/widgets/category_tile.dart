import 'package:flutter/material.dart';
import '../constants/theme.dart';

class CategoryTile extends StatelessWidget {
  final String title;
  final IconData? icon;
  final Widget? customIcon;
  final bool isSelected;
  final VoidCallback onTap;

  const CategoryTile({
    super.key,
    required this.title,
    this.icon,
    this.customIcon,
    this.isSelected = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = isSelected ? AppColors.amber600 : const Color(0xFF1E293B);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 76,
        margin: const EdgeInsets.only(right: 10),
        child: Column(
          children: [
            // Rounded square container matching screenshot (Image 1)
            Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.amber50 : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? AppColors.amber500 : const Color(0xFFE2E8F0),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: customIcon ??
                    (icon != null
                        ? Icon(
                            icon,
                            size: 28,
                            color: iconColor,
                          )
                        : const SizedBox.shrink()),
              ),
            ),
            const SizedBox(height: 8),
            // Title underneath (e.g. Home & Living, Baby & Kids)
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? AppColors.amber600 : const Color(0xFF1E293B),
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TShirtIcon extends StatelessWidget {
  final Color color;
  final double size;

  const TShirtIcon({
    super.key,
    this.color = const Color(0xFF1E293B),
    this.size = 28,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _TShirtPainter(color: color),
    );
  }
}

class _TShirtPainter extends CustomPainter {
  final Color color;

  _TShirtPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final path = Path();
    // Neck collar
    path.moveTo(w * 0.36, h * 0.20);
    path.quadraticBezierTo(w * 0.50, h * 0.32, w * 0.64, h * 0.20);
    // Right shoulder
    path.lineTo(w * 0.82, h * 0.28);
    // Right sleeve
    path.lineTo(w * 0.94, h * 0.44);
    path.lineTo(w * 0.80, h * 0.54);
    path.lineTo(w * 0.74, h * 0.44);
    // Right body down
    path.lineTo(w * 0.74, h * 0.86);
    // Bottom hem
    path.lineTo(w * 0.26, h * 0.86);
    // Left body up
    path.lineTo(w * 0.26, h * 0.44);
    // Left sleeve
    path.lineTo(w * 0.20, h * 0.54);
    path.lineTo(w * 0.06, h * 0.44);
    path.lineTo(w * 0.18, h * 0.28);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _TShirtPainter oldDelegate) => oldDelegate.color != color;
}

