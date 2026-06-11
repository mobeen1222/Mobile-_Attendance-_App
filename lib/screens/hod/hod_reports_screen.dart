import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/data_provider.dart';
import '../../models/class_model.dart';
import '../../models/attendance_model.dart';
import '../../models/marks_model.dart';
import '../../utils/report_utils.dart';
import '../../widgets/performance_charts.dart';
import '../../services/export_service.dart';

class HODReportsScreen extends StatefulWidget {
  const HODReportsScreen({super.key});

  @override
  State<HODReportsScreen> createState() => _HODReportsScreenState();
}

class _HODReportsScreenState extends State<HODReportsScreen> {
  String? _selectedClassId;
  List<AttendanceModel> _attendanceDocs = [];
  List<MarksModel> _marksDocs = [];
  bool _isLoadingReport = false;

  Future<void> _fetchReportData(String classId) async {
    setState(() => _isLoadingReport = true);
    final service = context.read<DataProvider>().firestoreService;

    try {
      final aDocs = await service.getAttendanceForClass(classId);
      final mDocs = await service.getMarksForClass(classId);

      if (mounted) {
        setState(() {
          _attendanceDocs = aDocs;
          _marksDocs = mDocs;
          _isLoadingReport = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingReport = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading report: $e'),
            backgroundColor: Colors.redAccent,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dataProvider = context.watch<DataProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Academic Reports'),
        actions: _selectedClassId == null || _isLoadingReport
            ? null
            : [
                IconButton(
                  icon: const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: Colors.redAccent,
                  ),
                  tooltip: 'Export PDF',
                  onPressed: () async {
                    final students = dataProvider.getStudentsForClass(
                      _selectedClassId!,
                    );
                    final studentNames = {
                      for (var s in students) s.id: (s.name ?? 'Unknown'),
                    };
                    final rollNumbers = {
                      for (var s in students) s.id: (s.rollNumber ?? 'N/A'),
                    };

                    final aggregatedData = ReportUtils.aggregateClassData(
                      attendanceDocs: _attendanceDocs,
                      marksDocs: _marksDocs,
                      studentIds: students.map((s) => s.id).toList(),
                      studentNames: studentNames,
                      rollNumbers: rollNumbers,
                    );

                    if (aggregatedData.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('No data available to export'),
                        ),
                      );
                      return;
                    }

                    final cls = dataProvider.classes.firstWhere(
                      (c) => c.id == _selectedClassId,
                    );
                    try {
                      await ExportService.exportToPDF(
                        classModel: cls,
                        reports: aggregatedData,
                      );
                    } catch (e) {
                      if (mounted) {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text(
                              'PDF Export Failed',
                              style: TextStyle(color: Colors.redAccent),
                            ),
                            content: Text(
                              'The system encountered an error: \n\n$e\n\nIf this says "Missing Plugin", please run "flutter clean" and rebuild the app.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('OK'),
                              ),
                            ],
                          ),
                        );
                      }
                    }
                  },
                ),
                IconButton(
                  icon: const Icon(
                    Icons.table_view_rounded,
                    color: Colors.greenAccent,
                  ),
                  tooltip: 'Export Excel',
                  onPressed: () async {
                    final students = dataProvider.getStudentsForClass(
                      _selectedClassId!,
                    );
                    final studentNames = {
                      for (var s in students) s.id: (s.name ?? 'Unknown'),
                    };
                    final rollNumbers = {
                      for (var s in students) s.id: (s.rollNumber ?? 'N/A'),
                    };

                    final aggregatedData = ReportUtils.aggregateClassData(
                      attendanceDocs: _attendanceDocs,
                      marksDocs: _marksDocs,
                      studentIds: students.map((s) => s.id).toList(),
                      studentNames: studentNames,
                      rollNumbers: rollNumbers,
                    );

                    if (aggregatedData.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('No data available to export'),
                        ),
                      );
                      return;
                    }

                    final cls = dataProvider.classes.firstWhere(
                      (c) => c.id == _selectedClassId,
                    );
                    try {
                      final path = await ExportService.exportToExcel(
                        classModel: cls,
                        reports: aggregatedData,
                      );
                      if (mounted && path != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Excel Saved: .../${path.split(Platform.pathSeparator).last}',
                            ),
                            duration: const Duration(seconds: 5),
                            action: SnackBarAction(
                              label: 'OPEN',
                              textColor: Colors.greenAccent,
                              onPressed: () async {
                                final uri = Uri.file(path);
                                if (await canLaunchUrl(uri)) {
                                  await launchUrl(uri);
                                }
                              },
                            ),
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text(
                              'Excel Export Failed',
                              style: TextStyle(color: Colors.redAccent),
                            ),
                            content: Text(
                              'The system encountered an error: \n\n$e\n\nIf this says "Missing Plugin", please run "flutter clean" and rebuild the app.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('OK'),
                              ),
                            ],
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D1B2A), Color(0xFF1B2D45)],
          ),
        ),
        child: Column(
          children: [
            // ─── Filter Section ──────────────────
            _buildFilters(dataProvider),

            // ─── Report Content ──────────────────
            Expanded(
              child: _selectedClassId == null
                  ? const Center(
                      child: Text(
                        'Please select a class to view reports',
                        style: TextStyle(color: Colors.white54),
                      ),
                    )
                  : _isLoadingReport
                  ? const Center(child: CircularProgressIndicator())
                  : _buildReportView(dataProvider),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(DataProvider data) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white.withOpacity(0.05),
      child: DropdownButtonFormField<String>(
        initialValue: _selectedClassId,
        dropdownColor: const Color(0xFF1B2D45),
        decoration: const InputDecoration(
          labelText: 'Select Class for Detailed Report',
          prefixIcon: Icon(Icons.class_rounded, color: Colors.blueAccent),
        ),
        style: const TextStyle(color: Colors.white),
        items: data.classes
            .map(
              (c) => DropdownMenuItem(value: c.id, child: Text(c.displayName)),
            )
            .toList(),
        onChanged: (val) {
          if (val != null) {
            setState(() => _selectedClassId = val);
            _fetchReportData(val);
          }
        },
      ),
    );
  }

  Widget _buildReportView(DataProvider data) {
    final studentsInClass = data.getStudentsForClass(_selectedClassId!);
    final studentNames = {for (var s in studentsInClass) s.id: s.name};
    final rollNumbers = {for (var s in studentsInClass) s.id: s.rollNumber};
    final studentIds = studentsInClass.map((s) => s.id).toList();

    final aggregatedData = ReportUtils.aggregateClassData(
      attendanceDocs: _attendanceDocs,
      marksDocs: _marksDocs,
      studentIds: studentIds,
      studentNames: studentNames,
      rollNumbers: rollNumbers,
    );

    final attendanceTrend = ReportUtils.getAttendanceTrend(_attendanceDocs);
    final distribution = ReportUtils.getGradeDistribution(_marksDocs);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Summary Stats ──────────────────
          _buildSummaryCards(aggregatedData),
          const SizedBox(height: 24),

          // ─── Attendance Trend ───────────────
          _buildSectionTitle('Attendance Trend (%)'),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: AttendanceTrendLineChart(data: attendanceTrend),
          ),
          const SizedBox(height: 32),

          // ─── Grade Distribution ─────────────
          _buildSectionTitle('Grade Distribution (Student Count)'),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: GradeDistributionBarChart(data: distribution),
          ),
          const SizedBox(height: 32),

          // ─── Correlation Chart ──────────────
          _buildSectionTitle('Attendance vs. Performance Correlation'),
          const SizedBox(height: 8),
          const Text(
            'Relationship between class attendance and marks percentage',
            style: TextStyle(color: Colors.white38, fontSize: 11),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 250,
            child: CorrelationScatterChart(reports: aggregatedData),
          ),
          const SizedBox(height: 32),

          // ─── Student Performance Table ──────
          _buildSectionTitle('Individual Student Performance'),
          const SizedBox(height: 12),
          _buildStudentTable(aggregatedData),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildSummaryCards(List<StudentReportData> reports) {
    if (reports.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Text(
            'No student data available for this class',
            style: TextStyle(color: Colors.white54),
          ),
        ),
      );
    }

    final avgAttendance =
        reports.map((r) => r.attendancePercentage).fold(0.0, (a, b) => a + b) /
        reports.length;
    final avgMarks =
        reports.map((r) => r.averageMarks).fold(0.0, (a, b) => a + b) /
        reports.length;

    return Row(
      children: [
        Expanded(
          child: _summaryCard(
            'Avg Attendance',
            '${avgAttendance.toStringAsFixed(1)}%',
            Colors.greenAccent,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _summaryCard(
            'Avg Class Performance',
            '${avgMarks.toStringAsFixed(1)}%',
            Colors.orangeAccent,
          ),
        ),
      ],
    );
  }

  Widget _summaryCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: color.withOpacity(0.8), fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentTable(List<StudentReportData> reports) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DataTable(
        columnSpacing: 16,
        columns: const [
          DataColumn(
            label: Text(
              'Roll No',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
          DataColumn(
            label: Text(
              'Name',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
          DataColumn(
            label: Text(
              'Attn %',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
          DataColumn(
            label: Text(
              'Marks %',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        ],
        rows: reports.map((r) {
          return DataRow(
            cells: [
              DataCell(
                Text(
                  r.rollNumber,
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ),
              DataCell(
                Text(
                  r.studentName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ),
              DataCell(
                Text(
                  '${r.attendancePercentage.toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: r.attendancePercentage < 75
                        ? Colors.redAccent
                        : Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              DataCell(
                Text(
                  '${r.averageMarks.toStringAsFixed(0)}%',
                  style: const TextStyle(
                    color: Colors.orangeAccent,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
