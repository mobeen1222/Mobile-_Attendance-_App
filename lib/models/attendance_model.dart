import 'package:cloud_firestore/cloud_firestore.dart';

/// Single student attendance record within an attendance document.
class AttendanceRecord {
  final String studentId;
  final String studentName;
  final String rollNumber;
  final String status; // "present", "absent", "late", "leave"

  const AttendanceRecord({
    required this.studentId,
    required this.studentName,
    required this.rollNumber,
    required this.status,
  });

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) {
    return AttendanceRecord(
      studentId: map['studentId'] ?? '',
      studentName: map['studentName'] ?? '',
      rollNumber: map['rollNumber'] ?? '',
      status: map['status'] ?? 'absent',
    );
  }

  Map<String, dynamic> toMap() => {
        'studentId': studentId,
        'studentName': studentName,
        'rollNumber': rollNumber,
        'status': status,
      };

  AttendanceRecord copyWith({String? status}) {
    return AttendanceRecord(
      studentId: studentId,
      studentName: studentName,
      rollNumber: rollNumber,
      status: status ?? this.status,
    );
  }
}

/// Summary of attendance counts.
class AttendanceSummary {
  final int total;
  final int present;
  final int absent;
  final int late;
  final int leave;

  const AttendanceSummary({
    required this.total,
    required this.present,
    required this.absent,
    required this.late,
    required this.leave,
  });

  factory AttendanceSummary.fromMap(Map<String, dynamic> map) {
    return AttendanceSummary(
      total: map['total'] ?? 0,
      present: map['present'] ?? 0,
      absent: map['absent'] ?? 0,
      late: map['late'] ?? 0,
      leave: map['leave'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'total': total,
        'present': present,
        'absent': absent,
        'late': late,
        'leave': leave,
      };

  factory AttendanceSummary.compute(List<AttendanceRecord> records) {
    int p = 0, a = 0, l = 0, lv = 0;
    for (final r in records) {
      switch (r.status) {
        case 'present':
          p++;
          break;
        case 'absent':
          a++;
          break;
        case 'late':
          l++;
          break;
        case 'leave':
          lv++;
          break;
      }
    }
    return AttendanceSummary(
      total: records.length,
      present: p,
      absent: a,
      late: l,
      leave: lv,
    );
  }
}

/// Full attendance document for a class on a specific date.
class AttendanceModel {
  final String id;
  final String classId;
  final String subjectCode;
  final String teacherId;
  final String date; // "2026-04-20"
  final List<AttendanceRecord> records;
  final AttendanceSummary summary;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AttendanceModel({
    required this.id,
    required this.classId,
    required this.subjectCode,
    required this.teacherId,
    required this.date,
    required this.records,
    required this.summary,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AttendanceModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final recordsList = (data['records'] as List<dynamic>? ?? [])
        .map((r) => AttendanceRecord.fromMap(r as Map<String, dynamic>))
        .toList();
    return AttendanceModel(
      id: doc.id,
      classId: data['classId'] ?? '',
      subjectCode: data['subjectCode'] ?? '',
      teacherId: data['teacherId'] ?? '',
      date: data['date'] ?? '',
      records: recordsList,
      summary: data['summary'] != null
          ? AttendanceSummary.fromMap(data['summary'] as Map<String, dynamic>)
          : AttendanceSummary.compute(recordsList),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'classId': classId,
        'subjectCode': subjectCode,
        'teacherId': teacherId,
        'date': date,
        'records': records.map((r) => r.toMap()).toList(),
        'summary': summary.toMap(),
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };
}
