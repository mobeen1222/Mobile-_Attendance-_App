import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/data_provider.dart';
import '../../models/semester_model.dart';

class SemesterManagementScreen extends StatefulWidget {
  const SemesterManagementScreen({super.key});

  @override
  State<SemesterManagementScreen> createState() =>
      _SemesterManagementScreenState();
}

class _SemesterManagementScreenState extends State<SemesterManagementScreen> {
  final _nameController = TextEditingController();
  final _yearController = TextEditingController();
  String _selectedTerm = 'spring';
  bool _isActive = false;

  @override
  void dispose() {
    _nameController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  void _showSemesterDialog([SemesterModel? sem]) {
    if (sem != null) {
      _nameController.text = sem.name;
      _yearController.text = sem.year.toString();
      _selectedTerm = sem.term;
      _isActive = sem.isActive;
    } else {
      _nameController.clear();
      _yearController.text = DateTime.now().year.toString();
      _selectedTerm = 'spring';
      _isActive = false;
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1B2D45),
          title: Text(
            sem == null ? 'Add Semester' : 'Edit Semester',
            style: const TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Semester Name (e.g. Spring 2026)',
                    labelStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                  ),
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _yearController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Year',
                    labelStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                  ),
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedTerm,
                  dropdownColor: const Color(0xFF1B2D45),
                  decoration: InputDecoration(
                    labelText: 'Term',
                    labelStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                  ),
                  style: const TextStyle(color: Colors.white),
                  items: ['spring', 'fall', 'summer'].map((t) {
                    return DropdownMenuItem(
                      value: t,
                      child: Text(t.toUpperCase()),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => _selectedTerm = val);
                  },
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text(
                    'Active Semester',
                    style: TextStyle(color: Colors.white),
                  ),
                  value: _isActive,
                  onChanged: (val) => setDialogState(() => _isActive = val),
                ),
              ],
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
                if (_nameController.text.isNotEmpty &&
                    _yearController.text.isNotEmpty) {
                  final dataProvider = context.read<DataProvider>();
                  final year =
                      int.tryParse(_yearController.text) ?? DateTime.now().year;

                  if (sem == null) {
                    dataProvider.addSemester(
                      name: _nameController.text,
                      year: year,
                      term: _selectedTerm,
                      isActive: _isActive,
                    );
                  } else {
                    dataProvider.updateSemester(sem.id, {
                      'name': _nameController.text,
                      'year': year,
                      'term': _selectedTerm,
                      'isActive': _isActive,
                    });
                  }
                  Navigator.pop(ctx);
                }
              },
              child: Text(sem == null ? 'Add' : 'Update'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Semester Management'),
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
          builder: (context, dataProvider, _) {
            if (dataProvider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (dataProvider.semesters.isEmpty) {
              return const Center(
                child: Text(
                  'No semesters found.\nAdd one to track sessions.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: dataProvider.semesters.length,
              itemBuilder: (context, index) {
                final sem = dataProvider.semesters[index];
                return Card(
                  color: Colors.white.withOpacity(0.05),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    title: Row(
                      children: [
                        Text(
                          sem.name,
                          style: const TextStyle(color: Colors.white),
                        ),
                        if (sem.isActive) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.green.withOpacity(0.5),
                              ),
                            ),
                            child: const Text(
                              'ACTIVE',
                              style: TextStyle(
                                color: Colors.green,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      '${sem.term.toUpperCase()} - ${sem.year}',
                      style: const TextStyle(color: Colors.white54),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.edit,
                            color: Colors.blueAccent,
                          ),
                          onPressed: () => _showSemesterDialog(sem),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete,
                            color: Colors.redAccent,
                          ),
                          onPressed: () {
                            dataProvider.deleteSemester(sem.id);
                          },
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
        onPressed: () => _showSemesterDialog(),
        backgroundColor: const Color(0xFF2196F3),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
