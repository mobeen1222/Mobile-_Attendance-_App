import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/data_provider.dart';
import '../../models/class_model.dart';
import '../../models/user_model.dart';
import '../../models/department_model.dart';
import '../../models/semester_model.dart';

class ClassManagementScreen extends StatefulWidget {
  const ClassManagementScreen({super.key});

  @override
  State<ClassManagementScreen> createState() => _ClassManagementScreenState();
}

class _ClassManagementScreenState extends State<ClassManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectNameController = TextEditingController();
  final _subjectCodeController = TextEditingController();
  final _sectionController = TextEditingController();

  String? _selectedTeacherId;
  String? _selectedDepartmentId;
  String? _selectedSemesterId;

  @override
  void dispose() {
    _subjectNameController.dispose();
    _subjectCodeController.dispose();
    _sectionController.dispose();
    super.dispose();
  }

  void _showClassDialog([ClassModel? cls]) {
    if (cls != null) {
      _subjectNameController.text = cls.subjectName;
      _subjectCodeController.text = cls.subjectCode;
      _sectionController.text = cls.section ?? '';
      _selectedTeacherId = cls.teacherId;
      _selectedDepartmentId = cls.departmentId;
      _selectedSemesterId = cls.semesterId;
    } else {
      _subjectNameController.clear();
      _subjectCodeController.clear();
      _sectionController.clear();
      _selectedTeacherId = null;
      _selectedDepartmentId = null;
      _selectedSemesterId = null;
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1B2D45),
          title: Text(
            cls == null ? 'Create Class' : 'Edit Class',
            style: const TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTextField(
                    _subjectNameController,
                    'Subject Name',
                    Icons.book,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    _subjectCodeController,
                    'Subject Code (e.g. CS-101)',
                    Icons.code,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    _sectionController,
                    'Section (Optional)',
                    Icons.grid_view,
                  ),
                  const SizedBox(height: 12),

                  // Department Dropdown
                  Consumer<DataProvider>(
                    builder: (context, data, _) =>
                        DropdownButtonFormField<String>(
                          dropdownColor: const Color(0xFF1B2D45),
                          initialValue: _selectedDepartmentId,
                          decoration: _inputDecoration(
                            'Department',
                            Icons.business,
                          ),
                          style: const TextStyle(color: Colors.white),
                          items: data.departments
                              .map(
                                (d) => DropdownMenuItem(
                                  value: d.id,
                                  child: Text(d.name),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setDialogState(() => _selectedDepartmentId = val),
                          validator: (val) => val == null ? 'Required' : null,
                        ),
                  ),
                  const SizedBox(height: 12),

                  // Semester Dropdown
                  Consumer<DataProvider>(
                    builder: (context, data, _) =>
                        DropdownButtonFormField<String>(
                          dropdownColor: const Color(0xFF1B2D45),
                          initialValue: _selectedSemesterId,
                          decoration: _inputDecoration(
                            'Semester',
                            Icons.calendar_today,
                          ),
                          style: const TextStyle(color: Colors.white),
                          items: data.semesters
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s.id,
                                  child: Text(s.name),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setDialogState(() => _selectedSemesterId = val),
                          validator: (val) => val == null ? 'Required' : null,
                        ),
                  ),
                  const SizedBox(height: 12),

                  // Teacher Dropdown
                  Consumer<DataProvider>(
                    builder: (context, data, _) =>
                        DropdownButtonFormField<String>(
                          dropdownColor: const Color(0xFF1B2D45),
                          initialValue: _selectedTeacherId,
                          decoration: _inputDecoration('Teacher', Icons.person),
                          style: const TextStyle(color: Colors.white),
                          items: data.teachers
                              .where((t) => t.isActive)
                              .map(
                                (t) => DropdownMenuItem(
                                  value: t.uid,
                                  child: Text(t.name),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setDialogState(() => _selectedTeacherId = val),
                          validator: (val) => val == null ? 'Required' : null,
                        ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Cancel',
                style: TextStyle(color: Colors.white.withOpacity(0.5)),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                if (_formKey.currentState!.validate()) {
                  final data = context.read<DataProvider>();
                  final teacher = data.teachers.firstWhere(
                    (t) => t.uid == _selectedTeacherId,
                  );
                  final dept = data.departments.firstWhere(
                    (d) => d.id == _selectedDepartmentId,
                  );
                  final sem = data.semesters.firstWhere(
                    (s) => s.id == _selectedSemesterId,
                  );

                  if (cls == null) {
                    data.addClass(
                      subjectName: _subjectNameController.text,
                      subjectCode: _subjectCodeController.text,
                      teacherId: teacher.uid,
                      teacherName: teacher.name,
                      departmentId: dept.id,
                      departmentName: dept.name,
                      semesterId: sem.id,
                      semesterName: sem.name,
                      section: _sectionController.text.isEmpty
                          ? null
                          : _sectionController.text,
                    );
                  } else {
                    data.updateClass(cls.id, {
                      'subjectName': _subjectNameController.text,
                      'subjectCode': _subjectCodeController.text,
                      'teacherId': teacher.uid,
                      'teacherName': teacher.name,
                      'departmentId': dept.id,
                      'departmentName': dept.name,
                      'semesterId': sem.id,
                      'semesterName': sem.name,
                      'section': _sectionController.text.isEmpty
                          ? null
                          : _sectionController.text,
                    });
                  }
                  Navigator.pop(ctx);
                }
              },
              child: Text(cls == null ? 'Create' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
      prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.5)),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon,
  ) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      decoration: _inputDecoration(label, icon),
      validator: (val) => val == null || val.isEmpty ? 'Required' : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Class Management')),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D1B2A), Color(0xFF1B2D45)],
          ),
        ),
        child: Consumer<DataProvider>(
          builder: (context, data, _) {
            if (data.isLoading)
              return const Center(child: CircularProgressIndicator());

            if (data.classes.isEmpty) {
              return const Center(
                child: Text(
                  'No classes registered.',
                  style: TextStyle(color: Colors.white54),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: data.classes.length,
              itemBuilder: (context, index) {
                final cls = data.classes[index];
                return Card(
                  color: Colors.white.withOpacity(0.05),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text(
                      cls.displayName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Teacher: ${cls.teacherName}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'Dept: ${cls.departmentName} | Semester: ${cls.semesterName}',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.edit,
                            color: Colors.blueAccent,
                          ),
                          onPressed: () => _showClassDialog(cls),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete,
                            color: Colors.redAccent,
                          ),
                          onPressed: () => data.deleteClass(cls.id),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showClassDialog(),
        backgroundColor: const Color(0xFF2196F3),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
