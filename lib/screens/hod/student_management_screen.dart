import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/data_provider.dart';
import '../../models/student_model.dart';
import '../../models/class_model.dart';

class StudentManagementScreen extends StatefulWidget {
  const StudentManagementScreen({super.key});

  @override
  State<StudentManagementScreen> createState() =>
      _StudentManagementScreenState();
}

class _StudentManagementScreenState extends State<StudentManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _rollController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  String? _selectedClassId;

  @override
  void dispose() {
    _nameController.dispose();
    _rollController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _showStudentDialog([StudentModel? student]) {
    if (student != null) {
      _nameController.text = student.name;
      _rollController.text = student.rollNumber;
      _emailController.text = student.email ?? '';
      _phoneController.text = student.phone ?? '';
      _selectedClassId = student.classId;
    } else {
      _nameController.clear();
      _rollController.clear();
      _emailController.clear();
      _phoneController.clear();
      _selectedClassId = null;
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1B2D45),
          title: Text(
            student == null ? 'Add Student' : 'Edit Student',
            style: const TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTextField(_nameController, 'Full Name', Icons.person),
                  const SizedBox(height: 12),
                  _buildTextField(
                    _rollController,
                    'Roll Number / ID',
                    Icons.badge,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    _emailController,
                    'Email (Optional)',
                    Icons.email,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    _phoneController,
                    'Phone (Optional)',
                    Icons.phone,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),

                  // Class Dropdown
                  Consumer<DataProvider>(
                    builder: (context, data, _) =>
                        DropdownButtonFormField<String>(
                          dropdownColor: const Color(0xFF1B2D45),
                          initialValue: _selectedClassId,
                          decoration: _inputDecoration(
                            'Assign to Class',
                            Icons.class_rounded,
                          ),
                          style: const TextStyle(color: Colors.white),
                          items: data.classes
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c.id,
                                  child: Text(c.displayName),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setDialogState(() => _selectedClassId = val),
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
                  final cls = data.classes.firstWhere(
                    (c) => c.id == _selectedClassId,
                  );

                  if (student == null) {
                    data.addStudent(
                      name: _nameController.text,
                      rollNumber: _rollController.text,
                      email: _emailController.text.isEmpty
                          ? null
                          : _emailController.text,
                      phone: _phoneController.text.isEmpty
                          ? null
                          : _phoneController.text,
                      classId: cls.id,
                      className: cls.displayName,
                      departmentId: cls.departmentId,
                      semesterId: cls.semesterId,
                    );
                  } else {
                    data.updateStudent(student.id, {
                      'name': _nameController.text,
                      'rollNumber': _rollController.text,
                      'email': _emailController.text.isEmpty
                          ? null
                          : _emailController.text,
                      'phone': _phoneController.text.isEmpty
                          ? null
                          : _phoneController.text,
                      'classId': cls.id,
                      'className': cls.displayName,
                      'departmentId': cls.departmentId,
                      'semesterId': cls.semesterId,
                    });
                  }
                  Navigator.pop(ctx);
                }
              },
              child: Text(student == null ? 'Add' : 'Save'),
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
    IconData icon, {
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white),
      decoration: _inputDecoration(label, icon),
      validator: (val) =>
          (label != 'Email (Optional)' && label != 'Phone (Optional)') &&
              (val == null || val.isEmpty)
          ? 'Required'
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Student Management')),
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

            if (data.students.isEmpty) {
              return const Center(
                child: Text(
                  'No students registered.',
                  style: TextStyle(color: Colors.white54),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: data.students.length,
              itemBuilder: (context, index) {
                final student = data.students[index];
                return Card(
                  color: Colors.white.withOpacity(0.05),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blueAccent.withOpacity(0.2),
                      child: Text(
                        student.name[0],
                        style: const TextStyle(color: Colors.blueAccent),
                      ),
                    ),
                    title: Text(
                      student.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Roll: ${student.rollNumber}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'Class: ${student.className}',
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
                          onPressed: () => _showStudentDialog(student),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete,
                            color: Colors.redAccent,
                          ),
                          onPressed: () =>
                              data.deleteStudent(student.id, student.classId),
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
        onPressed: () => _showStudentDialog(),
        backgroundColor: const Color(0xFF2196F3),
        child: const Icon(Icons.person_add_alt_1, color: Colors.white),
      ),
    );
  }
}
