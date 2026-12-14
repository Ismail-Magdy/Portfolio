import 'package:flutter/material.dart';

class DisplayRow extends StatelessWidget {
  const DisplayRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 12, height: 1.45),
        children: [
          TextSpan(
            text: '$label ',
            style: const TextStyle(color: Color(0xFF94A3B8), fontWeight: .w600),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(color: Color(0xFFE2E8F0), fontWeight: .w700),
          ),
        ],
      ),
    );
  }
}
