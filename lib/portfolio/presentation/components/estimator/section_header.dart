import 'package:flutter/material.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.number,
    required this.title,
    required this.subtitle,
    required this.primary,
    required this.textPrimary,
    required this.textSecondary,
  });

  final String number;
  final String title;
  final String subtitle;
  final Color primary;
  final Color textPrimary;
  final Color textSecondary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: .center,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.16),
            borderRadius: .circular(6),
          ),
          child: Text(
            number,
            style: TextStyle(color: primary, fontSize: 12, fontWeight: .w800),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: .w700),
        ),
        const SizedBox(width: 8),
        Text(
          '($subtitle)',
          style: TextStyle(color: textSecondary, fontSize: 11.5),
        ),
      ],
    );
  }
}
