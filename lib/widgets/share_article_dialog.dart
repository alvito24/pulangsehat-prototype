import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/health_article.dart';
import '../providers/article_provider.dart';
import '../services/user_service.dart';
import '../models/user.dart';
import '../utils/auth_utils.dart';

class ShareArticleDialog extends StatefulWidget {
  final HealthArticle article;

  const ShareArticleDialog({Key? key, required this.article}) : super(key: key);

  @override
  State<ShareArticleDialog> createState() => _ShareArticleDialogState();
}

class _ShareArticleDialogState extends State<ShareArticleDialog> {
  final TextEditingController _noteController = TextEditingController();
  final UserService _userService = UserService();
  String? _selectedPatientId;
  bool _isSharing = false;
  bool _isLoadingPatients = true;
  List<Map<String, dynamic>> _patients = [];
  String? _error;
  bool _hasLoadedPatients = false;
  User? _currentUser;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Load user info and patients only once
    if (!_hasLoadedPatients) {
      _hasLoadedPatients = true;
      _initializeDialog();
    }
  }

  Future<void> _initializeDialog() async {
    // Get current user with refresh to ensure data is up-to-date
    _currentUser = await AuthUtils.getCurrentUserWithRefresh(context);
    
    if (!mounted) return;
    
    if (_currentUser == null) {
      if (mounted) {
        setState(() {
          _error = 'User not authenticated';
          _isLoadingPatients = false;
        });
      }
      return;
    }

    debugPrint('[ShareArticleDialog] Current user: ${_currentUser!.name}, role: ${_currentUser!.role}');

    // Check if user is caregiver
    if (_currentUser!.role != UserRole.caregiver) {
      if (mounted) {
        setState(() {
          _error = 'Only caregivers can share articles';
          _isLoadingPatients = false;
        });
      }
      return;
    }

    // Load patients
    await _loadPatients();
  }

  Future<void> _loadPatients() async {
    setState(() {
      _isLoadingPatients = true;
      _error = null;
    });

    try {
      final patients = await _userService.getCaregiverPatients();
      debugPrint('[ShareArticleDialog] Loaded ${patients.length} patients');
      
      if (mounted) {
        setState(() {
          _patients = patients;
          _isLoadingPatients = false;
        });
      }
    } catch (e) {
      debugPrint('[ShareArticleDialog] Error loading patients: $e');
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoadingPatients = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _shareArticle() async {
    if (_selectedPatientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih pasien terlebih dahulu')),
      );
      return;
    }

    setState(() {
      _isSharing = true;
    });

    try {
      final articleProvider = context.read<ArticleProvider>();
      await articleProvider.shareArticle(
        widget.article.id,
        patientId: _selectedPatientId!,
        caregiverNote: _noteController.text.isNotEmpty ? _noteController.text : null,
      );

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Artikel berhasil dibagikan')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show error dialog if user is not caregiver or not authenticated
    if (_currentUser == null || _currentUser!.role != UserRole.caregiver) {
      return Dialog(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.orange),
              const SizedBox(height: 16),
              const Text(
                'Fitur Tidak Tersedia',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                _error ?? 'Hanya caregiver yang dapat membagikan artikel ke pasien.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        ),
      );
    }

    return Dialog(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Row(
              children: [
                const Icon(Icons.share, color: Colors.blue),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Bagikan Artikel',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Article Preview
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  if (widget.article.featuredImage != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Image.network(
                        widget.article.featuredImage!,
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 50,
                            height: 50,
                            color: Colors.grey[300],
                            child: const Icon(Icons.article, size: 24),
                          );
                        },
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.article.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.article.readTimeMinutes} menit baca',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Patient Selection
            const Text(
              'Pilih Pasien',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            
            if (_isLoadingPatients)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_error != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Gagal memuat daftar pasien',
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ),
                    TextButton(
                      onPressed: _loadPatients,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              )
            else if (_patients.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange.shade700),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text('Anda belum memiliki pasien yang terdaftar'),
                    ),
                  ],
                ),
              )
            else
              DropdownButtonFormField<String>(
                value: _selectedPatientId,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Pilih pasien',
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                items: _patients.map((patient) {
                  // Extract patient data safely - use 'id' which is the User ID
                  final patientId = patient['id']?.toString() ?? '';
                  final patientName = patient['name']?.toString() ?? 'Pasien';
                  
                  return DropdownMenuItem<String>(
                    value: patientId,
                    child: Text(patientName),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedPatientId = value;
                  });
                },
              ),
            const SizedBox(height: 16),

            // Note Field
            const Text(
              'Catatan (Opsional)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Tambahkan catatan untuk pasien...',
                contentPadding: EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 20),

            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _isSharing ? null : () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: (_isSharing || _isLoadingPatients || _patients.isEmpty) 
                      ? null 
                      : _shareArticle,
                  child: _isSharing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Bagikan'),
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }
}
