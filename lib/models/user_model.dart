import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a user in the SAAPMS system.
/// Maps directly to the 'users' Firestore collection.
enum UserRole { superAdmin, hod, teacher }

class UserModel {
  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final String departmentId; // Empty string '' for superAdmin (institution-wide)
  final String? phone;
  final String? profileImageUrl;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.departmentId,
    this.phone,
    this.profileImageUrl,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create a UserModel from a Firestore document snapshot.
  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      role: _parseRole(data['role']),
      departmentId: data['departmentId'] ?? '',
      phone: data['phone'],
      profileImageUrl: data['profileImageUrl'],
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Convert UserModel to a Firestore-compatible map.
  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role.name,
      'departmentId': departmentId,
      'phone': phone,
      'profileImageUrl': profileImageUrl,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Parse role string from Firestore into enum.
  static UserRole _parseRole(String? role) {
    switch (role?.toLowerCase()) {
      case 'superadmin':
        return UserRole.superAdmin;
      case 'hod':
        return UserRole.hod;
      case 'teacher':
        return UserRole.teacher;
      default:
        return UserRole.teacher; // Default fallback
    }
  }

  /// Helper getters for role checking.
  bool get isSuperAdmin => role == UserRole.superAdmin;
  bool get isHOD => role == UserRole.hod;
  bool get isTeacher => role == UserRole.teacher;

  @override
  String toString() => 'UserModel(uid: $uid, name: $name, role: ${role.name})';
}
