import 'package:flutter/material.dart';

class RecommendationReasonChip extends StatelessWidget {
  final String reason;

  const RecommendationReasonChip({
    super.key,
    required this.reason,
  });

  @override
  Widget build(BuildContext context) {
    final reasonData = _parseReason(reason);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: reasonData.color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: reasonData.color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            reasonData.icon,
            size: 14,
            color: reasonData.color,
          ),
          const SizedBox(width: 4),
          Text(
            reasonData.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: reasonData.color,
            ),
          ),
        ],
      ),
    );
  }

  _ReasonData _parseReason(String reason) {
    final lowerReason = reason.toLowerCase();
    
    if (lowerReason.contains('profile') || lowerReason.contains('profil')) {
      return _ReasonData(
        label: 'Sesuai Profil',
        icon: Icons.person,
        color: Colors.blue,
      );
    } else if (lowerReason.contains('trending') || lowerReason.contains('populer')) {
      return _ReasonData(
        label: 'Sedang Populer',
        icon: Icons.trending_up,
        color: Colors.orange,
      );
    } else if (lowerReason.contains('shared') || lowerReason.contains('dibagikan')) {
      return _ReasonData(
        label: 'Dibagikan Caregiver',
        icon: Icons.share,
        color: Colors.purple,
      );
    } else if (lowerReason.contains('read') || lowerReason.contains('dibaca')) {
      return _ReasonData(
        label: 'Banyak Dibaca',
        icon: Icons.visibility,
        color: Colors.green,
      );
    } else if (lowerReason.contains('new') || lowerReason.contains('baru')) {
      return _ReasonData(
        label: 'Artikel Baru',
        icon: Icons.new_releases,
        color: Colors.teal,
      );
    } else {
      return _ReasonData(
        label: 'Rekomendasi',
        icon: Icons.recommend,
        color: Colors.grey,
      );
    }
  }
}

class _ReasonData {
  final String label;
  final IconData icon;
  final Color color;

  _ReasonData({
    required this.label,
    required this.icon,
    required this.color,
  });
}
