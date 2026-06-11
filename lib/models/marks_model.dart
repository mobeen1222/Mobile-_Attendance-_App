import 'package:cloud_firestore/cloud_firestore.dart';

/// Single student's mark record.
class MarkRecord {
  final String studentId;
  final String studentName;
  final String rollNumber;
  final double obtainedMarks;
  final String? remarks;

  const MarkRecord({
    required this.studentId,
    required this.studentName,
    required this.rollNumber,
    required this.obtainedMarks,
    this.remarks,
  });

  factory MarkRecord.fromMap(Map<String, dynamic> map) {
    return MarkRecord(
      studentId: map['studentId'] ?? '',
      studentName: map['studentName'] ?? '',
      rollNumber: map['rollNumber'] ?? '',
      obtainedMarks: (map['obtainedMarks'] ?? 0).toDouble(),
      remarks: map['remarks'],
    );
  }

  Map<String, dynamic> toMap() => {
        'studentId': studentId,
        'studentName': studentName,
        'rollNumber': rollNumber,
        'obtainedMarks': obtainedMarks,
        'remarks': remarks ?? '',
      };

  MarkRecord copyWith({double? obtainedMarks, String? remarks}) {
    return MarkRecord(
      studentId: studentId,
      studentName: studentName,
      rollNumber: rollNumber,
      obtainedMarks: obtainedMarks ?? this.obtainedMarks,
      remarks: remarks ?? this.remarks,
    );
  }
}

/// Statistics for a marks assessment.
class MarkStatistics {
  final double average;
  final double highest;
  final double lowest;
  final int submittedCount;
  final int totalStudents;

  const MarkStatistics({
    required this.average,
    required this.highest,
    required this.lowest,
    required this.submittedCount,
    required this.totalStudents,
  });

  factory MarkStatistics.fromMap(Map<String, dynamic> map) {
    return MarkStatistics(
      average: (map['average'] ?? 0).toDouble(),
      highest: (map['highest'] ?? 0).toDouble(),
      lowest: (map['lowest'] ?? 0).toDouble(),
      submittedCount: map['submittedCount'] ?? 0,
      totalStudents: map['totalStudents'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'average': average,
        'highest': highest,
        'lowest': lowest,
        'submittedCount': submittedCount,
        'totalStudents': totalStudents,
      };

  factory MarkStatistics.compute(List<MarkRecord> records, int totalStudents) {
    if (records.isEmpty) {
      return MarkStatistics(
        average: 0,
        highest: 0,
        lowest: 0,
        submittedCount: 0,
        totalStudents: totalStudents,
      );
    }
    final marks = records.map((r) => r.obtainedMarks).toList();
    final sum = marks.reduce((a, b) => a + b);
    return MarkStatistics(
      average: sum / marks.length,
      highest: marks.reduce((a, b) => a > b ? a : b),
      lowest: marks.reduce((a, b) => a < b ? a : b),
      submittedCount: records.length,
      totalStudents: totalStudents,
    );
  }
}

/// Full marks document for an assessment.
class MarksModel {
  final String id;
  final String classId;
  final String subjectCode;
  final String teacherId;
  final String semesterId;
  final String type; // "quiz", "lab", "mid", "final", "assignment"
  final String title;
  final double totalMarks;
  final String date;
  final List<MarkRecord> records;
  final MarkStatistics statistics;
  final DateTime createdAt;
  final DateTime updatedAt;

  const MarksModel({
    required this.id,
    required this.classId,
    required this.subjectCode,
    required this.teacherId,
    required this.semesterId,
    required this.type,
    required this.title,
    required this.totalMarks,
    required this.date,
    required this.records,
    required this.statistics,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MarksModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final recordsList = (data['records'] as List<dynamic>? ?? [])
        .map((r) => MarkRecord.fromMap(r as Map<String, dynamic>))
        .toList();
    return MarksModel(
      id: doc.id,
      classId: data['classId'] ?? '',
      subjectCode: data['subjectCode'] ?? '',
      teacherId: data['teacherId'] ?? '',
      semesterId: data['semesterId'] ?? '',
      type: data['type'] ?? 'quiz',
      title: data['title'] ?? '',
      totalMarks: (data['totalMarks'] ?? 0).toDouble(),
      date: data['date'] ?? '',
      records: recordsList,
      statistics: data['statistics'] != null
          ? MarkStatistics.fromMap(data['statistics'] as Map<String, dynamic>)
          : MarkStatistics.compute(recordsList, 0),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'classId': classId,
        'subjectCode': subjectCode,
        'teacherId': teacherId,
        'semesterId': semesterId,
        'type': type,
        'title': title,
        'totalMarks': totalMarks,
        'date': date,
        'records': records.map((r) => r.toMap()).toList(),
        'statistics': statistics.toMap(),
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };
}
