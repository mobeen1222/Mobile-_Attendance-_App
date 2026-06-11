import 'package:cloud_firestore/cloud_firestore.dart';

class DepartmentModel {
  final String id;
  final String name;
  final String code;
  final String? hodId;
  final DateTime createdAt;

  const DepartmentModel({
    required this.id,
    required this.name,
    required this.code,
    this.hodId,
    required this.createdAt,
  });

  factory DepartmentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return DepartmentModel(
      id: doc.id,
      name: data['name'] ?? '',
      code: data['code'] ?? '',
      hodId: data['hodId'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'code': code,
        'hodId': hodId,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  @override
  String toString() => '$code - $name';
}
