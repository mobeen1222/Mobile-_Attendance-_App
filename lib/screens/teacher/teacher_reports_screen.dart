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

class TeacherReportsScreen extends StatefulWidget {
  final ClassModel classModel;

  const TeacherReportsScreen({super.key, required this.classModel});

  @override
  State<TeacherReportsScreen> createState() => _TeacherReportsScreenState();
}

class _TeacherReportsScreenState extends State<TeacherReportsScreen> {
  List<AttendanceModel> _attendanceDocs = [];
  List<MarksModel> _marksDocs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    final service = context.read<DataProvider>().firestoreService;
    try {
      final aDocs = await service.getAttendanceForClass(widget.classModel.id);
      final mDocs = await service.getMarksForClass(widget.classModel.id);
      
      if (mounted) {
        setState(() {
          _attendanceDocs = aDocs;
          _marksDocs = mDocs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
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
    final students = dataProvider.getStudentsForClass(widget.classModel.id);
    
    final studentNames = {for (var s in students) s.id: s.name};
    final rollNumbers = {for (var s in students) s.id: s.rollNumber};
    final studentIds = students.map((s) => s.id).toList();

    final aggregatedData = ReportUtils.aggregateClassData(
      attendanceDocs: _attendanceDocs,
      marksDocs: _marksDocs,
      studentIds: studentIds,
      studentNames: studentNames,
      rollNumbers: rollNumbers,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.classModel.subjectCode} Reports'),
        actions: _isLoading ? null : [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded, color: Colors.redAccent),
            tooltip: 'Export PDF',
            onPressed: () async {
              try {
                final studentNames = {for (var s in students) s.id: (s.name ?? 'Unknown')};
                final rollNumbers = {for (var s in students) s.id: (s.rollNumber ?? 'N/A')};
                
                final aggregatedData = ReportUtils.aggregateClassData(
                  attendanceDocs: _attendanceDocs,
                  marksDocs: _marksDocs,
                  studentIds: studentIds,
                  studentNames: studentNames,
                  rollNumbers: rollNumbers,
                );

                if (aggregatedData.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No data prepared for export')));
                  return;
                }

                await ExportService.exportToPDF(
                  classModel: widget.classModel,
                  reports: aggregatedData,
                );
              } catch (e) {
                if (mounted) {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('PDF Export Failed', style: TextStyle(color: Colors.redAccent)),
                      content: Text('The system encountered an error: \n\n$e\n\nIf this says "Missing Plugin", please run "flutter clean" and rebuild the app.'),
                      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
                    ),
                  );
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.table_view_rounded, color: Colors.greenAccent),
            tooltip: 'Export Excel',
            onPressed: () async {
              try {
                final studentNames = {for (var s in students) s.id: (s.name ?? 'Unknown')};
                final rollNumbers = {for (var s in students) s.id: (s.rollNumber ?? 'N/A')};
                
                final aggregatedData = ReportUtils.aggregateClassData(
                  attendanceDocs: _attendanceDocs,
                  marksDocs: _marksDocs,
                  studentIds: studentIds,
                  studentNames: studentNames,
                  rollNumbers: rollNumbers,
                );

                if (aggregatedData.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No data prepared for export')));
                  return;
                }

                final path = await ExportService.exportToExcel(
                  classModel: widget.classModel,
                  reports: aggregatedData,
                );
                if (mounted && path != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Excel Saved: .../${path.split(Platform.pathSeparator).last}'),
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
                      title: const Text('Excel Export Failed', style: TextStyle(color: Colors.redAccent)),
                      content: Text('The system encountered an error: \n\n$e\n\nIf this says "Missing Plugin", please run "flutter clean" and rebuild the app.'),
                      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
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
        child: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummaryCards(aggregatedData),
                  const SizedBox(height: 24),
                  
                  _section('Attendance Trend', AttendanceTrendLineChart(data: ReportUtils.getAttendanceTrend(_attendanceDocs))),
                  const SizedBox(height: 24),
                  
                  _section('Grade Distribution', GradeDistributionBarChart(data: ReportUtils.getGradeDistribution(_marksDocs))),
                  const SizedBox(height: 24),
                  
                  _section('Attendance vs. Performance', CorrelationScatterChart(reports: aggregatedData)),
                  const SizedBox(height: 24),
                  
                  const Text('Student Progress', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildStudentList(aggregatedData),
                  const SizedBox(height: 100),
                ],
              ),
            ),
      ),
    );
  }

  Widget _section(String title, Widget chart) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        SizedBox(height: 200, child: chart),
      ],
    );
  }

  Widget _buildSummaryCards(List<StudentReportData> reports) {
    if (reports.isEmpty) return const SizedBox();
    final avgAtt = reports.isNotEmpty ? reports.map((r) => r.attendancePercentage).reduce((a, b) => a + b) / reports.length : 0;
    final avgMarks = reports.isNotEmpty ? reports.map((r) => r.averageMarks).reduce((a, b) => a + b) / reports.length : 0;

    return Row(
      children: [
        _card('Attendance', '${avgAtt.toStringAsFixed(1)}%', Colors.blueAccent),
        const SizedBox(width: 12),
        _card('Perf. Index', '${avgMarks.toStringAsFixed(1)}%', Colors.purpleAccent),
      ],
    );
  }

  Widget _card(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Text(label, style: TextStyle(color: color, fontSize: 11)),
            Text(value, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentList(List<StudentReportData> reports) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: reports.length,
      itemBuilder: (context, index) {
        final r = reports[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.studentName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    Text(r.rollNumber, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  ],
                ),
              ),
              _miniStat('ATTN', '${r.attendancePercentage.toStringAsFixed(0)}%', r.attendancePercentage < 75 ? Colors.redAccent : Colors.greenAccent),
              const SizedBox(width: 12),
              _miniStat('MARKS', '${r.averageMarks.toStringAsFixed(0)}%', Colors.orangeAccent),
            ],
          ),
        );
      },
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 8)),
        Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }
}
