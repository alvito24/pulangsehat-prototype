import 'package:flutter/material.dart';

class TrustIndicatorBadge extends StatelessWidget {
  final int sourceCount;

  const TrustIndicatorBadge({Key? key, required this.sourceCount})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;
    IconData icon;

    if (sourceCount >= 5) {
      color = Colors.green;
      label = 'Sangat Terpercaya';
      icon = Icons.verified;
    } else if (sourceCount >= 3) {
      color = Colors.blue;
      label = 'Terpercaya';
      icon = Icons.check_circle;
    } else if (sourceCount >= 1) {
      color = Colors.orange;
      label = 'Bersumber';
      icon = Icons.info;
    } else {
      color = Colors.grey;
      label = 'Tanpa Sumber';
      icon = Icons.warning;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '($sourceCount)',
            style: TextStyle(
              color: color,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
