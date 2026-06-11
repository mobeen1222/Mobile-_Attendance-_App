import '../models/attendance_model.dart';
import '../models/marks_model.dart';

class StudentReportData {
  final String studentId;
  final String studentName;
  final String rollNumber;
  final double attendancePercentage;
  final double averageMarks;
  final int totalClasses;
  final int classesPresent;

  StudentReportData({
    required this.studentId,
    required this.studentName,
    required this.rollNumber,
    required this.attendancePercentage,
    required this.averageMarks,
    required this.totalClasses,
    required this.classesPresent,
  });
}

class ReportUtils {
  /// Calculates attendance percentage for each student in a class.
  static List<StudentReportData> aggregateClassData({
    required List<AttendanceModel> attendanceDocs,
    required List<MarksModel> marksDocs,
    required List<String> studentIds,
    required Map<String, String> studentNames,
    required Map<String, String> rollNumbers,
  }) {
    List<StudentReportData> reports = [];

    for (String sId in studentIds) {
      // 1. Calculate Attendance
      int total = 0;
      int present = 0;

      for (var doc in attendanceDocs) {
        final record = doc.records.firstWhere((r) => r.studentId == sId, orElse: () => const AttendanceRecord(studentId: '', studentName: '', rollNumber: '', status: 'absent'));
        if (record.studentId.isNotEmpty) {
          total++;
          if (record.status == 'present' || record.status == 'late') {
            present++;
          }
        }
      }

      double attendancePer = total == 0 ? 0 : (present / total) * 100;

      // 2. Calculate average marks percentage
      double totalObtainedPer = 0;
      int assessmentCount = 0;

      for (var doc in marksDocs) {
        final record = doc.records.firstWhere((r) => r.studentId == sId, orElse: () => const MarkRecord(studentId: '', studentName: '', rollNumber: '', obtainedMarks: 0));
        if (record.studentId.isNotEmpty && doc.totalMarks > 0) {
          totalObtainedPer += (record.obtainedMarks / doc.totalMarks) * 100;
          assessmentCount++;
        }
      }

      double avgMarksPer = assessmentCount == 0 ? 0 : totalObtainedPer / assessmentCount;

      reports.add(StudentReportData(
        studentId: sId,
        studentName: studentNames[sId] ?? 'Unknown',
        rollNumber: rollNumbers[sId] ?? 'N/A',
        attendancePercentage: attendancePer,
        averageMarks: avgMarksPer,
        totalClasses: total,
        classesPresent: present,
      ));
    }

    return reports;
  }

  /// Generates data for a line chart (Date -> Attendance Percentage)
  static Map<String, double> getAttendanceTrend(List<AttendanceModel> docs) {
    // Sort docs by date
    final sorted = List<AttendanceModel>.from(docs)..sort((a, b) => a.date.compareTo(b.date));
    
    Map<String, double> trend = {};
    for (var doc in sorted) {
      if (doc.summary.total > 0) {
        trend[doc.date] = (doc.summary.present / doc.summary.total) * 100;
      }
    }
    return trend;
  }

  /// Generates data for Grade Distribution (Range -> Student Count)
  /// Ranges: 0-40, 40-60, 60-75, 75-90, 90-100
  static Map<String, int> getGradeDistribution(List<MarksModel> marksDocs) {
    if (marksDocs.isEmpty) return {};

    Map<String, List<double>> studentAverages = {};
    
    for (var doc in marksDocs) {
      for (var record in doc.records) {
        if (doc.totalMarks > 0) {
          final per = (record.obtainedMarks / doc.totalMarks) * 100;
          studentAverages.putIfAbsent(record.studentId, () => []).add(per);
        }
      }
    }

    Map<String, int> distribution = {
      '0-40': 0,
      '40-60': 0,
      '60-75': 0,
      '75-90': 0,
      '90-100': 0,
    };

    studentAverages.forEach((id, marks) {
      if (marks.isNotEmpty) {
        final avg = marks.reduce((a, b) => a + b) / marks.length;
        if (avg < 40) {
          distribution['0-40'] = (distribution['0-40'] ?? 0) + 1;
        } else if (avg < 60) {
          distribution['40-60'] = (distribution['40-60'] ?? 0) + 1;
        } else if (avg < 75) {
          distribution['60-75'] = (distribution['60-75'] ?? 0) + 1;
        } else if (avg < 90) {
          distribution['75-90'] = (distribution['75-90'] ?? 0) + 1;
        } else {
          distribution['90-100'] = (distribution['90-100'] ?? 0) + 1;
        }
      }
    });

    return distribution;
  }
}
