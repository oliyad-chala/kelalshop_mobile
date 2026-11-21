import 'package:flutter/material.dart';
import '../constants/theme.dart';

class BrandLogo extends StatelessWidget {
  final double fontSize;

  const BrandLogo({super.key, this.fontSize = 28});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: 'Kelal',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              color: AppColors.navy900,
              letterSpacing: -0.5,
            ),
          ),
          TextSpan(
            text: 'Shop',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              color: AppColors.amber500,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}
