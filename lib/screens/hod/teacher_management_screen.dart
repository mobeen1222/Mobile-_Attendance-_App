import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/data_provider.dart';
import '../../models/user_model.dart';
import '../../models/department_model.dart';

class TeacherManagementScreen extends StatefulWidget {
  const TeacherManagementScreen({super.key});

  @override
  State<TeacherManagementScreen> createState() =>
      _TeacherManagementScreenState();
}

class _TeacherManagementScreenState extends State<TeacherManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  String? _selectedDepartmentId;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _showAddTeacherDialog() {
    _nameController.clear();
    _emailController.clear();
    _passwordController.clear();
    _phoneController.clear();
    _selectedDepartmentId = null;

    showDialog(
      context: context,
      barrierDismissible: !_isSaving,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1B2D45),
          title: const Text(
            'Add Teacher',
            style: TextStyle(color: Colors.white),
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
                    _emailController,
                    'Email Address',
                    Icons.email,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    _passwordController,
                    'Initial Password',
                    Icons.lock,
                    obscureText: true,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    _phoneController,
                    'Phone Number (Optional)',
                    Icons.phone,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  Consumer<DataProvider>(
                    builder: (context, data, _) {
                      return DropdownButtonFormField<String>(
                        dropdownColor: const Color(0xFF1B2D45),
                        initialValue: _selectedDepartmentId,
                        decoration: InputDecoration(
                          labelText: 'Department',
                          labelStyle: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                          ),
                          prefixIcon: Icon(
                            Icons.business,
                            color: Colors.white.withOpacity(0.5),
                          ),
                        ),
                        style: const TextStyle(color: Colors.white),
                        items: data.departments.map((d) {
                          return DropdownMenuItem(
                            value: d.id,
                            child: Text(d.name),
                          );
                        }).toList(),
                        onChanged: _isSaving
                            ? null
                            : (val) => setDialogState(
                                () => _selectedDepartmentId = val,
                              ),
                        validator: (val) =>
                            val == null ? 'Please select a department' : null,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _isSaving ? null : () => Navigator.pop(ctx),
              child: Text(
                'Cancel',
                style: TextStyle(color: Colors.white.withOpacity(0.5)),
              ),
            ),
            ElevatedButton(
              onPressed: _isSaving
                  ? null
                  : () async {
                      if (_formKey.currentState!.validate()) {
                        setDialogState(() => _isSaving = true);
                        try {
                          await context.read<DataProvider>().addTeacher(
                            name: _nameController.text,
                            email: _emailController.text,
                            password: _passwordController.text,
                            departmentId: _selectedDepartmentId!,
                            phone: _phoneController.text.isEmpty
                                ? null
                                : _phoneController.text,
                          );
                          if (mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Teacher added successfully!'),
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error: ${e.toString()}'),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          }
                        } finally {
                          setDialogState(() => _isSaving = false);
                        }
                      }
                    },
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Register'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool obscureText = false,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
        prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.5)),
      ),
      validator: (val) => val == null || val.isEmpty ? 'Required' : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Teacher Management')),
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

            final activeTeachers = data.teachers
                .where((t) => t.isActive)
                .toList();

            if (activeTeachers.isEmpty) {
              return const Center(
                child: Text(
                  'No teachers found.',
                  style: TextStyle(color: Colors.white54),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: activeTeachers.length,
              itemBuilder: (context, index) {
                final teacher = activeTeachers[index];
                final dept = data.getDepartmentById(teacher.departmentId);

                return Card(
                  color: Colors.white.withOpacity(0.05),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blueAccent.withOpacity(0.2),
                      child: Text(
                        teacher.name[0],
                        style: const TextStyle(color: Colors.blueAccent),
                      ),
                    ),
                    title: Text(
                      teacher.name,
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          teacher.email,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                        if (dept != null)
                          Text(
                            dept.name,
                            style: const TextStyle(
                              color: Colors.blueAccent,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.redAccent,
                      ),
                      onPressed: () {
                        _confirmDelete(context, teacher);
                      },
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTeacherDialog,
        backgroundColor: const Color(0xFF2196F3),
        child: const Icon(Icons.person_add, color: Colors.white),
      ),
    );
  }

  void _confirmDelete(BuildContext context, UserModel teacher) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1B2D45),
        title: const Text(
          'Disable Teacher',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to disable ${teacher.name}? They will no longer be able to log in.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context.read<DataProvider>().deleteTeacher(teacher.uid);
              Navigator.pop(ctx);
            },
            child: const Text(
              'Disable',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }
}
