import 'package:flutter/material.dart';
import 'article_list_screen.dart';

class CategoryBrowserScreen extends StatelessWidget {
  const CategoryBrowserScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final categories = [
      {'name': 'Nutrisi', 'icon': Icons.restaurant, 'color': Colors.green, 'key': 'NUTRITION_DIET'},
      {'name': 'Olahraga', 'icon': Icons.fitness_center, 'color': Colors.blue, 'key': 'EXERCISE_PHYSICAL_ACTIVITY'},
      {'name': 'Kesehatan Mental', 'icon': Icons.psychology, 'color': Colors.purple, 'key': 'MENTAL_HEALTH_WELLNESS'},
      {'name': 'Penyakit Kronis', 'icon': Icons.medical_services, 'color': Colors.red, 'key': 'DISEASE_MANAGEMENT'},
      {'name': 'Obat-obatan', 'icon': Icons.medication, 'color': Colors.orange, 'key': 'MEDICATION_EDUCATION'},
      {'name': 'Pencegahan', 'icon': Icons.shield, 'color': Colors.teal, 'key': 'PREVENTIVE_CARE'},
      {'name': 'Gaya Hidup', 'icon': Icons.spa, 'color': Colors.pink, 'key': 'LIFESTYLE_HABITS'},
      {'name': 'Dukungan Caregiver', 'icon': Icons.elderly, 'color': Colors.brown, 'key': 'CAREGIVER_SUPPORT'},
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.2,
      ),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final category = categories[index];
        return _CategoryCard(
          name: category['name'] as String,
          icon: category['icon'] as IconData,
          color: category['color'] as Color,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ArticleListScreen(
                  category: category['key'] as String,
                  title: category['name'] as String,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String name;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.name,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withOpacity(0.1),
                color.withOpacity(0.05),
              ],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 48, color: color),
              const SizedBox(height: 12),
              Text(
                name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
