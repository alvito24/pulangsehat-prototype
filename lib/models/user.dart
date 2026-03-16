import '../core/config/env_config.dart';

enum UserRole { patient, caregiver }

class User {
  final String id;
  final String name;
  final String email;
  final String? phoneNumber;
  final DateTime? dateOfBirth;
  final String? profileImage;
  final UserRole role;
  final String? patientProfileId;
  final String? accessToken;
  final String? address;
  final String? gender;
  final bool isRoleSelected;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.phoneNumber,
    this.dateOfBirth,
    this.profileImage,
    required this.role,
    this.accessToken,
    this.patientProfileId,
    this.address,
    this.gender,
    this.isRoleSelected = false,
  });

  /// Get full profile image URL
  String? get profileImageUrl {
    if (profileImage == null || profileImage!.isEmpty) return null;

    // If already a full URL, return as is
    if (profileImage!.startsWith('http://') ||
        profileImage!.startsWith('https://')) {
      return profileImage;
    }

    // Remove leading slash if present
    final cleanPath = profileImage!.startsWith('/')
        ? profileImage!.substring(1)
        : profileImage!;

    // Construct full URL
    return '${EnvConfig.baseUrl}/$cleanPath';
  }

  User copyWith({
    String? id,
    String? name,
    String? email,
    String? phoneNumber,
    DateTime? dateOfBirth,
    String? profileImage,
    UserRole? role,
    String? accessToken,
    String? patientProfileId,
    String? address,
    String? gender,
    bool? isRoleSelected,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      profileImage: profileImage ?? this.profileImage,
      role: role ?? this.role,
      accessToken: accessToken ?? this.accessToken,
      patientProfileId: patientProfileId ?? this.patientProfileId,
      address: address ?? this.address,
      gender: gender ?? this.gender,
      isRoleSelected: isRoleSelected ?? this.isRoleSelected,
    );
  }

  /// Create User from API JSON response
  factory User.fromApiJson(Map<String, dynamic> json) {
    return User(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phoneNumber: json['phoneNumber']?.toString(),
      dateOfBirth: json['dateOfBirth'] != null
          ? DateTime.tryParse(json['dateOfBirth'].toString())
          : null,
      profileImage: json['profileImage']?.toString(),
      role: _parseRole(json['role']?.toString()),
      patientProfileId: json['patientProfileId']?.toString(),
      accessToken: json['accessToken']?.toString(),
      address: json['address']?.toString(),
      gender: json['gender']?.toString(),
      // Backend tidak mengirim isRoleSelected, tapi user sudah punya role dari backend
      isRoleSelected: true, // Always true karena backend sudah assign role
    );
  }

  /// Convert User to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phoneNumber': phoneNumber,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'profileImage': profileImage,
      'role': role.name,
      'patientProfileId': patientProfileId,
      'address': address,
      'gender': gender,
      'isRoleSelected': isRoleSelected,
    };
  }

  static UserRole _parseRole(String? role) {
    if (role == null) return UserRole.patient;

    switch (role.toLowerCase()) {
      case 'patient':
        return UserRole.patient;
      case 'caregiver':
        return UserRole.caregiver;
      default:
        return UserRole.patient;
    }
  }
}
