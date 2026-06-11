import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/data_provider.dart';
import '../../models/user_model.dart';

class HODManagementScreen extends StatefulWidget {
  const HODManagementScreen({super.key});

  @override
  State<HODManagementScreen> createState() => _HODManagementScreenState();
}

class _HODManagementScreenState extends State<HODManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();

  String? _selectedDepartmentId;
  bool _isSaving = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _showHODDialog([UserModel? hod]) {
    _nameController.text = hod?.name ?? '';
    _emailController.text = hod?.email ?? '';
    _passwordController.clear();
    _phoneController.text = hod?.phone ?? '';
    _selectedDepartmentId = hod?.departmentId.isNotEmpty == true
        ? hod!.departmentId
        : null;
    _isSaving = false;
    _obscurePassword = true;

    showDialog(
      context: context,
      barrierDismissible: !_isSaving,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1B2D45),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            hod == null ? 'Add HOD' : 'Edit HOD',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTextField(
                    _nameController,
                    'Full Name',
                    Icons.person_rounded,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    _emailController,
                    'Email Address',
                    Icons.email_rounded,
                    keyboardType: TextInputType.emailAddress,
                    enabled:
                        hod ==
                        null, // Firebase Auth email shouldn't be edited easily
                  ),
                  const SizedBox(height: 12),
                  if (hod == null) ...[
                    _buildTextField(
                      _passwordController,
                      'Password',
                      Icons.lock_outline_rounded,
                      obscureText: _obscurePassword,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: Colors.white60,
                          size: 20,
                        ),
                        onPressed: () => setDialogState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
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
                          labelText: 'Assigned Department',
                          labelStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                          prefixIcon: Icon(
                            Icons.business_rounded,
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.04),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.1),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.1),
                            ),
                          ),
                        ),
                        style: const TextStyle(color: Colors.white),
                        items: data.departments.map((d) {
                          return DropdownMenuItem(
                            value: d.id,
                            child: Text('${d.code} - ${d.name}'),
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
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF9C27B0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _isSaving
                  ? null
                  : () async {
                      if (_formKey.currentState!.validate()) {
                        setDialogState(() => _isSaving = true);
                        try {
                          final data = context.read<DataProvider>();
                          if (hod == null) {
                            await data.addHOD(
                              name: _nameController.text.trim(),
                              email: _emailController.text.trim(),
                              password: _passwordController.text.trim(),
                              departmentId: _selectedDepartmentId!,
                              phone: _phoneController.text.trim().isEmpty
                                  ? null
                                  : _phoneController.text.trim(),
                            );
                          } else {
                            await data.updateHOD(hod.uid, {
                              'name': _nameController.text.trim(),
                              'phone': _phoneController.text.trim().isEmpty
                                  ? null
                                  : _phoneController.text.trim(),
                              'departmentId': _selectedDepartmentId!,
                            });
                          }
                          if (mounted) {
                            final message = hod == null
                                ? 'HOD added successfully!'
                                : 'HOD updated successfully!';
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(message),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        } catch (e) {
                          final error = e.toString();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error: $error'),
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
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(hod == null ? 'Register' : 'Save'),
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
    Widget? suffixIcon,
    bool enabled = true,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      enabled: enabled,
      style: TextStyle(color: enabled ? Colors.white : Colors.white60),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
        prefixIcon: Icon(icon, color: Colors.white.withValues(alpha: 0.5)),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.04),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      validator: (val) {
        if (label.contains('Optional') && (val == null || val.isEmpty))
          return null;
        if (val == null || val.isEmpty) return 'Required';
        if (label == 'Email Address' &&
            !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(val)) {
          return 'Enter a valid email';
        }
        if (label == 'Password' && val.length < 6) {
          return 'Password must be at least 6 characters';
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HOD Management'),
        backgroundColor: const Color(0xFF0D1B2A),
      ),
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
            if (data.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            final activeHODs = data.hods.where((h) => h.isActive).toList();

            if (activeHODs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.02),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white10),
                      ),
                      child: const Icon(
                        Icons.supervisor_account_rounded,
                        size: 72,
                        color: Colors.white24,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No HODs registered yet.',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Tap the + button to add a new Head of Department.',
                      style: TextStyle(color: Colors.white30, fontSize: 13),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: activeHODs.length,
              itemBuilder: (context, index) {
                final hod = activeHODs[index];
                final dept = data.getDepartmentById(hod.departmentId);

                return Card(
                  color: Colors.white.withOpacity(0.04),
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.white.withOpacity(0.05)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 4,
                    ),
                    child: ListTile(
                      leading: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: const Color(0xFF9C27B0).withOpacity(0.15),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFCE93D8).withOpacity(0.2),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          hod.name.isNotEmpty ? hod.name[0].toUpperCase() : 'H',
                          style: const TextStyle(
                            color: Color(0xFFCE93D8),
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        hod.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hod.email,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.5),
                                fontSize: 12,
                              ),
                            ),
                            if (hod.phone != null && hod.phone!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                hod.phone!,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.4),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: dept != null
                                    ? Colors.indigoAccent.withOpacity(0.15)
                                    : Colors.redAccent.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: dept != null
                                      ? Colors.indigoAccent.withOpacity(0.2)
                                      : Colors.redAccent.withOpacity(0.2),
                                ),
                              ),
                              child: Text(
                                dept != null
                                    ? '${dept.code} - ${dept.name}'
                                    : 'No Department Assigned',
                                style: TextStyle(
                                  color: dept != null
                                      ? Colors.indigoAccent[100]
                                      : Colors.red[300],
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.edit_rounded,
                              color: Colors.blueAccent,
                            ),
                            tooltip: 'Edit HOD',
                            onPressed: () => _showHODDialog(hod),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.redAccent,
                            ),
                            tooltip: 'Disable HOD',
                            onPressed: () => _confirmDelete(context, hod),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showHODDialog(),
        backgroundColor: const Color(0xFF9C27B0),
        child: const Icon(Icons.person_add_rounded, color: Colors.white),
      ),
    );
  }

  void _confirmDelete(BuildContext context, UserModel hod) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1B2D45),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Disable HOD Account',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to disable HOD ${hod.name}? They will lose administrative access to their department.',
          style: TextStyle(color: Colors.white.withOpacity(0.7)),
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
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              try {
                await context.read<DataProvider>().deleteHOD(hod.uid);
                if (mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('HOD account disabled: ${hod.name}'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to disable: ${e.toString()}'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              }
            },
            child: const Text('Disable', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
