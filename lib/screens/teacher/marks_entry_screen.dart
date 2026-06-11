import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/data_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/class_model.dart';
import '../../models/marks_model.dart';

class MarksEntryScreen extends StatefulWidget {
  final ClassModel classModel;

  const MarksEntryScreen({super.key, required this.classModel});

  @override
  State<MarksEntryScreen> createState() => _MarksEntryScreenState();
}

class _MarksEntryScreenState extends State<MarksEntryScreen> {
  final _titleController = TextEditingController();
  final _totalMarksController = TextEditingController(text: '10');
  String _selectedType = 'quiz';
  List<MarkRecord> _records = [];
  bool _isInitialLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _initRecords();
  }

  void _initRecords() {
    final dataProvider = context.read<DataProvider>();
    final students = dataProvider.getStudentsForClass(widget.classModel.id);

    setState(() {
      _records = students
          .map(
            (s) => MarkRecord(
              studentId: s.id,
              studentName: s.name,
              rollNumber: s.rollNumber,
              obtainedMarks: 0,
            ),
          )
          .toList();
      _isInitialLoading = false;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _totalMarksController.dispose();
    super.dispose();
  }

  Future<void> _submitMarks() async {
    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an assessment title')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final auth = context.read<AuthProvider>();
      final now = DateTime.now();
      final totalMarks = double.tryParse(_totalMarksController.text) ?? 10;

      final marks = MarksModel(
        id: '',
        classId: widget.classModel.id,
        subjectCode: widget.classModel.subjectCode,
        teacherId: auth.userModel!.uid,
        semesterId: widget.classModel.semesterId,
        type: _selectedType,
        title: _titleController.text.trim(),
        totalMarks: totalMarks,
        date: DateFormat('yyyy-MM-dd').format(now),
        records: _records,
        statistics: MarkStatistics.compute(_records, _records.length),
        createdAt: now,
        updatedAt: now,
      );

      await context.read<DataProvider>().firestoreService.saveMarks(marks);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Marks submitted successfully!')),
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
      appBar: AppBar(title: const Text('Enter Marks')),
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
                  // ─── Setup Section ──────────────────
                  _buildHeader(),

                  // ─── List of Students ───────────────
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _records.length,
                      itemBuilder: (context, index) {
                        final record = _records[index];
                        return _buildMarkInput(index, record);
                      },
                    ),
                  ),

                  // ─── Submit Button ──────────────────
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _submitMarks,
                        child: _isSaving
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                'SUBMIT MARKS',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedType,
                  dropdownColor: const Color(0xFF1B2D45),
                  decoration: const InputDecoration(labelText: 'Type'),
                  style: const TextStyle(color: Colors.white),
                  items: ['quiz', 'lab', 'mid', 'final', 'assignment'].map((t) {
                    return DropdownMenuItem(
                      value: t,
                      child: Text(t.toUpperCase()),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedType = val!),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _totalMarksController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Total'),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Assessment Title (e.g. Quiz 01 - Calculus)',
              prefixIcon: Icon(Icons.title, color: Colors.white54),
            ),
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildMarkInput(int index, MarkRecord record) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.studentName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  record.rollNumber,
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 80,
            child: TextField(
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                hintText: '0',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.2)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              onChanged: (val) {
                final mark = double.tryParse(val) ?? 0;
                _records[index] = _records[index].copyWith(obtainedMarks: mark);
              },
            ),
          ),
        ],
      ),
    );
  }
}
