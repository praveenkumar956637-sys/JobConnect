import 'package:flutter/material.dart';

import '../../app/theme.dart';

enum BadgeTone { neutral, success, error, info }

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = BadgeTone.neutral,
  });

  final String label;
  final BadgeTone tone;

  Color get _color {
    switch (tone) {
      case BadgeTone.success:
        return AppColors.success;
      case BadgeTone.error:
        return AppColors.error;
      case BadgeTone.info:
        return AppColors.royalBlue;
      case BadgeTone.neutral:
        return AppColors.secondaryText;
    }
  }

  Color get _tint {
    switch (tone) {
      case BadgeTone.success:
        return const Color(0x1A16A34A);
      case BadgeTone.error:
        return const Color(0x1ADC2626);
      case BadgeTone.info:
        return AppColors.royalBlueTint;
      case BadgeTone.neutral:
        return const Color(0x1A64748B);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _tint,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: _color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}