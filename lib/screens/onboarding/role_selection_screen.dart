import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../models/user.dart';

/// Legacy role selection screen.
///
/// ⚠️ NOTE: This screen is a fallback from the prototype phase.
/// The primary auth flow now uses LoginScreen → AuthProvider.
/// This screen is kept as a route but should not be the main entry point.
class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  void _selectRole(BuildContext context, UserRole role) {
    // Navigate directly — real auth should have already happened via LoginScreen
    if (role == UserRole.patient) {
      Navigator.pushReplacementNamed(context, '/patient-home');
    } else {
      Navigator.pushReplacementNamed(context, '/caregiver-home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 60),
              // Header
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  size: 40,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Pilih Peran Anda',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: AppColors.darkAccent,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pilih sesuai kebutuhan Anda untuk pengalaman yang optimal',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 48),
              
              // Patient Card
              _RoleCard(
                icon: Icons.person_rounded,
                title: 'Saya Pasien',
                description: 'Kelola jadwal obat, catat gejala, dan pantau pemulihan Anda',
                onTap: () => _selectRole(context, UserRole.patient),
              ),
              
              const SizedBox(height: 16),
              
              // Caregiver Card
              _RoleCard(
                icon: Icons.people_rounded,
                title: 'Saya Caregiver',
                description: 'Pantau kesehatan keluarga dan terima notifikasi penting',
                onTap: () => _selectRole(context, UserRole.caregiver),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shadowColor: const Color(0x337E0B48),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.lightSurface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  size: 32,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.darkAccent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
