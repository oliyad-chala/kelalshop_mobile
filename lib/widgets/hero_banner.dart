import 'package:flutter/material.dart';
import '../constants/theme.dart';

class HeroBanner extends StatefulWidget {
  final VoidCallback? onDiscoverTap;
  final VoidCallback? onFindImporterTap;

  const HeroBanner({
    super.key,
    this.onDiscoverTap,
    this.onFindImporterTap,
  });

  @override
  State<HeroBanner> createState() => _HeroBannerState();
}

class _HeroBannerState extends State<HeroBanner> {
  final int _currentSlide = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          padding: const EdgeInsets.all(24.0),
          decoration: BoxDecoration(
            gradient: KelalColors.bannerGradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: KelalColors.accentAmber.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Badge Pill: GLOBAL IMPORT MADE EASY
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: KelalColors.softAmberBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'GLOBAL IMPORT MADE EASY',
                  style: TextStyle(
                    color: KelalColors.softAmberText,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Headline: Shop the world. Pay locally.
              RichText(
                text: const TextSpan(
                  children: [
                    TextSpan(
                      text: 'Shop the world. ',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: KelalColors.textPrimary,
                        height: 1.2,
                        letterSpacing: -0.5,
                      ),
                    ),
                    TextSpan(
                      text: 'Pay locally.',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: KelalColors.accentAmberDark,
                        height: 1.2,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              // Action Buttons (Responsive Wrap so buttons never overflow on any mobile screen)
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  // Discover Products Button (Navy pill)
                  ElevatedButton(
                    onPressed: widget.onDiscoverTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: KelalColors.primaryNavy,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Discover Products',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  // Find an Importer Button (White pill with border)
                  OutlinedButton(
                    onPressed: widget.onFindImporterTap,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: KelalColors.textPrimary,
                      side: const BorderSide(color: KelalColors.divider, width: 1),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Find an Importer',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // 3-dot indicator below banner
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (index) {
            final isActive = index == _currentSlide;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 18 : 6,
              height: 5,
              decoration: BoxDecoration(
                color: isActive
                    ? KelalColors.primaryNavy
                    : KelalColors.divider,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }
}
