import 'package:flutter/material.dart';

class CategoryBadge extends StatelessWidget {
  final String category;

  const CategoryBadge({Key? key, required this.category}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;
    String label;

    switch (category.toUpperCase()) {
      case 'NUTRITION_DIET':
        icon = Icons.restaurant;
        color = Colors.green;
        label = 'Nutrisi';
        break;
      case 'EXERCISE_PHYSICAL_ACTIVITY':
        icon = Icons.fitness_center;
        color = Colors.blue;
        label = 'Olahraga';
        break;
      case 'MENTAL_HEALTH_WELLNESS':
        icon = Icons.psychology;
        color = Colors.purple;
        label = 'Kesehatan Mental';
        break;
      case 'DISEASE_MANAGEMENT':
        icon = Icons.medical_services;
        color = Colors.red;
        label = 'Penyakit Kronis';
        break;
      case 'MEDICATION_EDUCATION':
        icon = Icons.medication;
        color = Colors.orange;
        label = 'Obat-obatan';
        break;
      case 'PREVENTIVE_CARE':
        icon = Icons.shield;
        color = Colors.teal;
        label = 'Pencegahan';
        break;
      case 'LIFESTYLE_HABITS':
        icon = Icons.spa;
        color = Colors.pink;
        label = 'Gaya Hidup';
        break;
      case 'CAREGIVER_SUPPORT':
        icon = Icons.elderly;
        color = Colors.brown;
        label = 'Dukungan Caregiver';
        break;
      case 'EMERGENCY_CARE':
        icon = Icons.emergency;
        color = Colors.redAccent;
        label = 'Perawatan Darurat';
        break;
      default:
        icon = Icons.article;
        color = Colors.grey;
        label = category;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
