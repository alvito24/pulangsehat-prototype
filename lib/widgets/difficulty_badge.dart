import 'package:flutter/material.dart';

class DifficultyBadge extends StatelessWidget {
  final String difficulty;

  const DifficultyBadge({Key? key, required this.difficulty}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;

    switch (difficulty.toUpperCase()) {
      case 'BEGINNER':
        color = Colors.green;
        label = 'Pemula';
        break;
      case 'INTERMEDIATE':
        color = Colors.orange;
        label = 'Menengah';
        break;
      case 'ADVANCED':
        color = Colors.red;
        label = 'Lanjutan';
        break;
      default:
        color = Colors.grey;
        label = difficulty;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
