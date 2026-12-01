import 'package:flutter/material.dart';

class RetroSpeechBubble extends StatelessWidget {
  const RetroSpeechBubble({
    super.key,
    required this.text,
    required this.accentColor,
  });

  final String text;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final isRtl = RegExp(r'[\u0600-\u06FF]').hasMatch(text);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 230, minWidth: 110),
      child: Container(
        padding: const .symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          border: .all(color: accentColor, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.65),
              offset: const Offset(4, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Directionality(
          textDirection: isRtl ? .rtl : .ltr,
          child: Text(
            text,
            textAlign: isRtl ? .right : .left,
            style: const TextStyle(
              color: Color(0xFFF8FAFC),
              fontSize: 12.5,
              height: 1.35,
              fontWeight: .w700,
              decoration: .none,
            ),
          ),
        ),
      ),
    );
  }
}
