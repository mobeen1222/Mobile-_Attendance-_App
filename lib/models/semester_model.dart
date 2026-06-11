import 'package:cloud_firestore/cloud_firestore.dart';

class SemesterModel {
  final String id;
  final String name;
  final int year;
  final String term; // "spring", "fall", "summer"
  final String? startDate;
  final String? endDate;
  final bool isActive;
  final DateTime createdAt;

  const SemesterModel({
    required this.id,
    required this.name,
    required this.year,
    required this.term,
    this.startDate,
    this.endDate,
    this.isActive = false,
    required this.createdAt,
  });

  factory SemesterModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SemesterModel(
      id: doc.id,
      name: data['name'] ?? '',
      year: data['year'] ?? DateTime.now().year,
      term: data['term'] ?? 'spring',
      startDate: data['startDate'],
      endDate: data['endDate'],
      isActive: data['isActive'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'year': year,
        'term': term,
        'startDate': startDate,
        'endDate': endDate,
        'isActive': isActive,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  @override
  String toString() => name;
}
