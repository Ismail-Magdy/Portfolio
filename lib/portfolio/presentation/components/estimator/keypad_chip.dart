import 'package:flutter/material.dart';

class KeypadChip extends StatelessWidget {
  const KeypadChip({
    super.key,
    required this.label,
    required this.selected,
    required this.primary,
    required this.surfaceBg,
    required this.textPrimary,
    required this.borderColor,
    required this.onTap,
    this.priceHint,
    this.isMulti = false,
  });

  final String label;
  final String? priceHint;
  final bool selected;
  final bool isMulti;
  final Color primary;
  final Color surfaceBg;
  final Color textPrimary;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: .circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const .symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? primary.withValues(alpha: 0.16) : surfaceBg,
            borderRadius: .circular(12),
            border: .all(
              color: selected ? primary : borderColor,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: .min,
            children: [
              if (isMulti) ...[
                Icon(
                  selected
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  size: 16,
                  color: selected
                      ? primary
                      : textPrimary.withValues(alpha: 0.5),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? primary : textPrimary,
                  fontSize: 12.5,
                  fontWeight: selected ? .w700 : .w500,
                ),
              ),
              if (priceHint != null) ...[
                const SizedBox(width: 6),
                Text(
                  '($priceHint)',
                  style: TextStyle(
                    color: selected
                        ? primary.withValues(alpha: 0.85)
                        : textPrimary.withValues(alpha: 0.55),
                    fontSize: 11,
                    fontWeight: .w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
