import 'package:cloud_firestore/cloud_firestore.dart';

class StudentModel {
  final String id;
  final String rollNumber;
  final String name;
  final String? email;
  final String? phone;
  final String classId;
  final String className;
  final String departmentId;
  final String semesterId;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const StudentModel({
    required this.id,
    required this.rollNumber,
    required this.name,
    this.email,
    this.phone,
    required this.classId,
    required this.className,
    required this.departmentId,
    required this.semesterId,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory StudentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StudentModel(
      id: doc.id,
      rollNumber: data['rollNumber'] ?? '',
      name: data['name'] ?? '',
      email: data['email'],
      phone: data['phone'],
      classId: data['classId'] ?? '',
      className: data['className'] ?? '',
      departmentId: data['departmentId'] ?? '',
      semesterId: data['semesterId'] ?? '',
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'rollNumber': rollNumber,
        'name': name,
        'email': email,
        'phone': phone,
        'classId': classId,
        'className': className,
        'departmentId': departmentId,
        'semesterId': semesterId,
        'isActive': isActive,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  @override
  String toString() => '$rollNumber - $name';
}
