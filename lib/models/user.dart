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
  });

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
    );
  }

  /// Create User from API JSON response
  factory User.fromApiJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      email: json['email'] as String,
      phoneNumber: json['phoneNumber'] as String?,
      dateOfBirth: json['dateOfBirth'] != null
          ? DateTime.parse(json['dateOfBirth'] as String)
          : null,
      profileImage: json['profileImage'] as String?,
      role: _parseRole(json['role'] as String),
      patientProfileId: json['patientProfileId'] as String?,
      accessToken: json['accessToken'] as String?,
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
    };
  }

  static UserRole _parseRole(String role) {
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

