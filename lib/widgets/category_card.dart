import 'package:flutter/material.dart';
import '../core/theme.dart';

class CategoryCard extends StatelessWidget {
  final String category;
  final int articleCount;
  final VoidCallback? onTap;

  const CategoryCard({
    super.key,
    required this.category,
    required this.articleCount,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _getCategoryColor(category).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _getCategoryIcon(category),
                  size: 32,
                  color: _getCategoryColor(category),
                ),
              ),
              const SizedBox(height: 12),
              
              // Category name
              Text(
                _getCategoryLabel(category),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              
              // Article count
              Text(
                '$articleCount artikel',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'nutrition_diet':
        return Icons.restaurant;
      case 'exercise_physical_activity':
        return Icons.fitness_center;
      case 'mental_health_wellness':
        return Icons.psychology;
      case 'disease_management':
        return Icons.medical_services;
      case 'medication_education':
        return Icons.medication;
      case 'preventive_care':
        return Icons.health_and_safety;
      case 'caregiver_support':
        return Icons.elderly;
      case 'lifestyle_habits':
        return Icons.spa;
      case 'emergency_care':
        return Icons.emergency;
      default:
        return Icons.article;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'nutrition_diet':
        return Colors.green;
      case 'exercise_physical_activity':
        return Colors.orange;
      case 'mental_health_wellness':
        return Colors.purple;
      case 'disease_management':
        return Colors.red;
      case 'medication_education':
        return Colors.blue;
      case 'preventive_care':
        return Colors.teal;
      case 'caregiver_support':
        return Colors.brown;
      case 'lifestyle_habits':
        return Colors.pink;
      case 'emergency_care':
        return Colors.redAccent;
      default:
        return AppColors.primary;
    }
  }

  String _getCategoryLabel(String category) {
    switch (category.toLowerCase()) {
      case 'nutrition_diet':
        return 'Nutrisi';
      case 'exercise_physical_activity':
        return 'Olahraga';
      case 'mental_health_wellness':
        return 'Kesehatan Mental';
      case 'disease_management':
        return 'Penyakit Kronis';
      case 'medication_education':
        return 'Obat-obatan';
      case 'preventive_care':
        return 'Pencegahan';
      case 'caregiver_support':
        return 'Dukungan Caregiver';
      case 'lifestyle_habits':
        return 'Gaya Hidup';
      case 'emergency_care':
        return 'Perawatan Darurat';
      default:
        return category;
    }
  }
}
