import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/data_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/class_model.dart';
import '../../models/attendance_model.dart';

class FastAttendanceEntryScreen extends StatefulWidget {
  final ClassModel classModel;

  const FastAttendanceEntryScreen({super.key, required this.classModel});

  @override
  State<FastAttendanceEntryScreen> createState() =>
      _FastAttendanceEntryScreenState();
}

class _FastAttendanceEntryScreenState extends State<FastAttendanceEntryScreen> {
  DateTime _selectedDate = DateTime.now();
  List<AttendanceRecord> _records = [];
  bool _isInitialLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    final dataProvider = context.read<DataProvider>();
    final students = dataProvider.getStudentsForClass(widget.classModel.id);

    // Check if attendance already exists for today
    final existing = await dataProvider.firestoreService.getAttendance(
      widget.classModel.id,
      DateFormat('yyyy-MM-dd').format(_selectedDate),
    );

    setState(() {
      if (existing != null) {
        _records = List.from(existing.records);
      } else {
        // Default: all present
        _records = students
            .map(
              (s) => AttendanceRecord(
                studentId: s.id,
                studentName: s.name,
                rollNumber: s.rollNumber,
                status: 'present',
              ),
            )
            .toList();
      }
      _isInitialLoading = false;
    });
  }

  void _toggleStatus(int index) {
    setState(() {
      final currentStatus = _records[index].status;
      String nextStatus;

      // Cycle: present -> absent -> late -> leave -> present
      switch (currentStatus) {
        case 'present':
          nextStatus = 'absent';
          break;
        case 'absent':
          nextStatus = 'late';
          break;
        case 'late':
          nextStatus = 'leave';
          break;
        default:
          nextStatus = 'present';
      }

      _records[index] = _records[index].copyWith(status: nextStatus);
    });
  }

  Future<void> _saveAttendance() async {
    setState(() => _isSaving = true);
    try {
      final auth = context.read<AuthProvider>();
      final now = DateTime.now();

      final attendance = AttendanceModel(
        id: '', // Firestore generates ID
        classId: widget.classModel.id,
        subjectCode: widget.classModel.subjectCode,
        teacherId: auth.userModel!.uid,
        date: DateFormat('yyyy-MM-dd').format(_selectedDate),
        records: _records,
        summary: AttendanceSummary.compute(_records),
        createdAt: now,
        updatedAt: now,
      );

      await context.read<DataProvider>().firestoreService.saveAttendance(
        attendance,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Attendance saved successfully!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.classModel.subjectName,
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              DateFormat('EEEE, MMM d').format(_selectedDate),
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month),
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2024),
                lastDate: DateTime.now(),
              );
              if (picked != null) {
                setState(() {
                  _selectedDate = picked;
                  _isInitialLoading = true;
                });
                _loadStudents();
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
        child: _isInitialLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // ─── Header Summary ──────────────────
                  _buildSummaryBar(),

                  // ─── Student List ────────────────────
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      itemCount: _records.length,
                      itemBuilder: (context, index) {
                        final record = _records[index];
                        return _buildStudentTile(index, record);
                      },
                    ),
                  ),

                  // ─── Save Button ─────────────────────
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveAttendance,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2196F3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _isSaving
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                'SUBMIT ATTENDANCE',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSummaryBar() {
    final summary = AttendanceSummary.compute(_records);
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white.withOpacity(0.05),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _summaryItem('PRESENT', summary.present, Colors.green),
          _summaryItem('ABSENT', summary.absent, Colors.redAccent),
          _summaryItem('LATE', summary.late, Colors.orange),
          _summaryItem('LEAVE', summary.leave, Colors.blueAccent),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, int count, Color color) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildStudentTile(int index, AttendanceRecord record) {
    Color statusColor;
    IconData statusIcon;

    switch (record.status) {
      case 'present':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'absent':
        statusColor = Colors.redAccent;
        statusIcon = Icons.cancel_rounded;
        break;
      case 'late':
        statusColor = Colors.orange;
        statusIcon = Icons.access_time_filled_rounded;
        break;
      default:
        statusColor = Colors.blueAccent;
        statusIcon = Icons.info_rounded;
    }

    return Card(
      color: Colors.white.withOpacity(0.05),
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _toggleStatus(index),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: statusColor.withOpacity(0.1),
                child: Text(
                  record.studentName[0],
                  style: TextStyle(color: statusColor),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.studentName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      record.rollNumber,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, color: statusColor, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      record.status.toUpperCase(),
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
