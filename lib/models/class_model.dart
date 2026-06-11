import 'package:cloud_firestore/cloud_firestore.dart';

class ClassModel {
  final String id;
  final String subjectName;
  final String subjectCode;
  final String teacherId;
  final String teacherName;
  final String departmentId;
  final String departmentName;
  final String semesterId;
  final String semesterName;
  final String? section;
  final int totalStudents;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ClassModel({
    required this.id,
    required this.subjectName,
    required this.subjectCode,
    required this.teacherId,
    required this.teacherName,
    required this.departmentId,
    required this.departmentName,
    required this.semesterId,
    required this.semesterName,
    this.section,
    this.totalStudents = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ClassModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ClassModel(
      id: doc.id,
      subjectName: data['subjectName'] ?? '',
      subjectCode: data['subjectCode'] ?? '',
      teacherId: data['teacherId'] ?? '',
      teacherName: data['teacherName'] ?? '',
      departmentId: data['departmentId'] ?? '',
      departmentName: data['departmentName'] ?? '',
      semesterId: data['semesterId'] ?? '',
      semesterName: data['semesterName'] ?? '',
      section: data['section'],
      totalStudents: data['totalStudents'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'subjectName': subjectName,
        'subjectCode': subjectCode,
        'teacherId': teacherId,
        'teacherName': teacherName,
        'departmentId': departmentId,
        'departmentName': departmentName,
        'semesterId': semesterId,
        'semesterName': semesterName,
        'section': section,
        'totalStudents': totalStudents,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  String get displayName => '$subjectCode - $subjectName${section != null ? ' ($section)' : ''}';

  @override
  String toString() => displayName;
}
