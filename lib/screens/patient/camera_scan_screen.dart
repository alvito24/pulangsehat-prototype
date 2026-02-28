import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme.dart';

class CameraScanScreen extends StatefulWidget {
  final String? patientProfileId;
  
  const CameraScanScreen({super.key, this.patientProfileId});

  @override
  State<CameraScanScreen> createState() => _CameraScanScreenState();
}

class _CameraScanScreenState extends State<CameraScanScreen> {
  final ImagePicker _picker = ImagePicker();
  String? _effectivePatientProfileId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Try to get ID from widget param or route args
    if (widget.patientProfileId != null) {
      _effectivePatientProfileId = widget.patientProfileId;
    } else {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is String) {
        _effectivePatientProfileId = args;
      }
    }
    // print("CameraScanScreen: Effective PatientProfileID: $_effectivePatientProfileId");
  }
  bool _isLoading = false;

  Future<void> _takePicture() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 70,
      );

      if (photo != null) {
        // print("CameraScanScreen: Image picked from camera: ${photo.path}");
        _startProcessing(File(photo.path));
      } else {
        // print("CameraScanScreen: User cancelled camera");
      }
    } catch (e) {
      // print("CameraScanScreen: Error taking picture: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error capture image: $e')),
      );
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      // print("CameraScanScreen: Picking from gallery...");
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 70,
      );

      if (photo != null) {
        // print("CameraScanScreen: Image picked from gallery: ${photo.path}");
        _startProcessing(File(photo.path));
      } else {
        // print("CameraScanScreen: User cancelled gallery");
      }
    } catch (e) {
      // print("CameraScanScreen: Error picking from gallery: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error selecting image: $e')),
      );
    }
  }

  void _startProcessing(File image) {
    // print("CameraScanScreen: Starting processing with image: ${image.path}, patientId: $_effectivePatientProfileId");
    Navigator.pushNamed(
      context,
      '/processing',
      arguments: {
        'image': image,
        'patientProfileId': _effectivePatientProfileId,
      },
    ).then((result) {
       // print("CameraScanScreen: Returned from processing screen with result: $result");
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          // Camera viewfinder placeholder or instruction
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.center_focus_weak,
                  color: Colors.white.withOpacity(0.5),
                  size: 300,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Foto etiket atau bungkus obat',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pastikan tulisan terlihat jelas',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          // Bottom controls
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Gallery button
                IconButton(
                  onPressed: _pickFromGallery,
                  icon: const Icon(Icons.photo_library, color: Colors.white, size: 32),
                ),
                
                // Capture button
                GestureDetector(
                  onTap: _takePicture,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      color: Colors.white.withOpacity(0.2),
                    ),
                    child: Container(
                      margin: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                // Flash button (mock)
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.flash_off, color: Colors.white, size: 32),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
