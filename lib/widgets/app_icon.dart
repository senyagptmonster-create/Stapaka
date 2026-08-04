import 'package:flutter/material.dart';

import '../app/theme.dart';

/// The launcher artwork, reused inside the app (splash, home header).
/// Falls back to the lettermark if the asset cannot be decoded, so a missing
/// file never turns into a broken box.
class AppIcon extends StatelessWidget {
  const AppIcon({super.key, this.size = 46, this.radius = 14});

  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        'assets/images/icon.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        errorBuilder: (context, error, stackTrace) => Container(
          width: size,
          height: size,
          color: AppColors.raised,
          alignment: Alignment.center,
          child: Text(
            'S',
            style: TextStyle(
              fontSize: size * 0.52,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
