import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../models/department_model.dart';
import '../models/semester_model.dart';
import '../models/class_model.dart';
import '../models/student_model.dart';
import '../models/user_model.dart';

/// Central data provider managing all Firestore collections.
/// Listens to real-time streams and provides data to the UI.
///
/// Offline Behaviour:
///   Firestore's built-in offline persistence cache means that once data has
///   been fetched while online, subsequent reads (including streams) will be
///   served from the local LevelDB cache without crashing.
///
///   Write operations (add / update / delete) are queued locally and will
///   automatically sync to the server once connectivity is restored.
///
///   If a stream emits an error (e.g. permission denied), [_isOffline] is
///   set to true and the last known data is preserved.
class DataProvider extends ChangeNotifier {
  final FirestoreService _service = FirestoreService();

  // ─── State ───────────────────────────────────────────────
  List<DepartmentModel> _departments = [];
  List<SemesterModel> _semesters = [];
  List<UserModel> _teachers = [];
  List<UserModel> _hods = [];
  List<ClassModel> _classes = [];
  List<StudentModel> _students = [];

  bool _isLoading = true;
  bool _isOffline = false;
  String? _error;

  // Dashboard counts
  int _teacherCount = 0;
  int _studentCount = 0;
  int _classCount = 0;
  int _hodCount = 0;

  // ─── Getters ─────────────────────────────────────────────
  List<DepartmentModel> get departments => _departments;
  List<SemesterModel> get semesters => _semesters;
  List<UserModel> get teachers => _teachers;
  List<UserModel> get hods => _hods;
  List<ClassModel> get classes => _classes;
  List<StudentModel> get students => _students;
  bool get isLoading => _isLoading;
  bool get isOffline => _isOffline;
  String? get error => _error;
  int get teacherCount => _teacherCount;
  int get studentCount => _studentCount;
  int get classCount => _classCount;
  int get hodCount => _hodCount;

  // ─── Initialisation ─────────────────────────────────────

  DataProvider() {
    _initStreams();
    _loadCounts();
  }

  void _initStreams() {
    // ── Departments ────────────────────────────────────────
    _service.streamDepartments().listen(
      (data) {
        _departments = data;
        _isLoading = false;
        _isOffline = false;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('⚠️ DataProvider: departments stream error — $e');
        _isLoading = false;
        _isOffline = true;
        // Keep existing _departments in memory — Firestore cache serves them
        notifyListeners();
      },
    );

    // ── Semesters ──────────────────────────────────────────
    _service.streamSemesters().listen(
      (data) {
        _semesters = data;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('⚠️ DataProvider: semesters stream error — $e');
        _isOffline = true;
        notifyListeners();
      },
    );

    // ── HODs ───────────────────────────────────────────────
    _service.streamHODs().listen(
      (data) {
        _hods = data;
        _hodCount = data.length;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('⚠️ DataProvider: HODs stream error — $e');
        _isOffline = true;
        notifyListeners();
      },
    );

    // ── Teachers ───────────────────────────────────────────
    _service.streamTeachers().listen(
      (data) {
        _teachers = data;
        _teacherCount = data.length;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('⚠️ DataProvider: teachers stream error — $e');
        _isOffline = true;
        notifyListeners();
      },
    );

    // ── Classes ────────────────────────────────────────────
    _service.streamClasses().listen(
      (data) {
        _classes = data;
        _classCount = data.length;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('⚠️ DataProvider: classes stream error — $e');
        _isOffline = true;
        notifyListeners();
      },
    );

    // ── Students ───────────────────────────────────────────
    _service.streamStudents().listen(
      (data) {
        _students = data;
        _studentCount = data.length;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('⚠️ DataProvider: students stream error — $e');
        _isOffline = true;
        notifyListeners();
      },
    );
  }

  Future<void> _loadCounts() async {
    try {
      _teacherCount = await _service.getTeacherCount();
      _studentCount = await _service.getCount('students');
      _classCount = await _service.getCount('classes');
      final stats = await _service.getGlobalStats();
      _hodCount = stats['hods'] ?? 0;
      notifyListeners();
    } catch (e) {
      // Counts from streams are already set — silently ignore network errors
      debugPrint('⚠️ DataProvider: _loadCounts failed (likely offline) — $e');
    }
  }

  // ─── Department Operations ──────────────────────────────

  Future<void> addDepartment({
    required String name,
    required String code,
  }) async {
    await _service.addDepartment(DepartmentModel(
      id: '',
      name: name,
      code: code,
      createdAt: DateTime.now(),
    ));
  }

  Future<void> updateDepartment(String id, String name, String code) async {
    await _service.updateDepartment(id, {'name': name, 'code': code});
  }

  Future<void> deleteDepartment(String id) async {
    await _service.deleteDepartment(id);
  }

  // ─── Semester Operations ────────────────────────────────

  Future<void> addSemester({
    required String name,
    required int year,
    required String term,
    bool isActive = false,
  }) async {
    await _service.addSemester(SemesterModel(
      id: '',
      name: name,
      year: year,
      term: term,
      isActive: isActive,
      createdAt: DateTime.now(),
    ));
  }

  Future<void> updateSemester(String id, Map<String, dynamic> data) async {
    await _service.updateSemester(id, data);
  }

  Future<void> deleteSemester(String id) async {
    await _service.deleteSemester(id);
  }

  // ─── HOD Operations ─────────────────────────────────────

  Future<void> addHOD({
    required String name,
    required String email,
    required String password,
    required String departmentId,
    String? phone,
  }) async {
    await _service.addHOD(
      name: name,
      email: email,
      password: password,
      departmentId: departmentId,
      phone: phone,
    );
  }

  Future<void> updateHOD(String uid, Map<String, dynamic> data) async {
    await _service.updateHOD(uid, data);
  }

  Future<void> deleteHOD(String uid) async {
    await _service.deleteHOD(uid);
  }

  Future<void> reassignHOD(String hodUid, String newDepartmentId, String hodName) async {
    await _service.reassignHOD(hodUid, newDepartmentId, hodName);
  }

  // ─── Teacher Operations ─────────────────────────────────

  Future<void> addTeacher({
    required String name,
    required String email,
    required String password,
    required String departmentId,
    String? phone,
  }) async {
    await _service.addTeacher(
      name: name,
      email: email,
      password: password,
      departmentId: departmentId,
      phone: phone,
    );
  }

  Future<void> updateTeacher(String uid, Map<String, dynamic> data) async {
    await _service.updateTeacher(uid, data);
  }

  Future<void> deleteTeacher(String uid) async {
    await _service.deleteTeacher(uid);
  }

  // ─── Class Operations ───────────────────────────────────

  Future<void> addClass({
    required String subjectName,
    required String subjectCode,
    required String teacherId,
    required String teacherName,
    required String departmentId,
    required String departmentName,
    required String semesterId,
    required String semesterName,
    String? section,
  }) async {
    final now = DateTime.now();
    await _service.addClass(ClassModel(
      id: '',
      subjectName: subjectName,
      subjectCode: subjectCode,
      teacherId: teacherId,
      teacherName: teacherName,
      departmentId: departmentId,
      departmentName: departmentName,
      semesterId: semesterId,
      semesterName: semesterName,
      section: section,
      totalStudents: 0,
      createdAt: now,
      updatedAt: now,
    ));
  }

  Future<void> updateClass(String id, Map<String, dynamic> data) async {
    await _service.updateClass(id, data);
  }

  Future<void> deleteClass(String id) async {
    await _service.deleteClass(id);
  }

  // ─── Student Operations ─────────────────────────────────

  Future<void> addStudent({
    required String rollNumber,
    required String name,
    required String classId,
    required String className,
    required String departmentId,
    required String semesterId,
    String? email,
    String? phone,
  }) async {
    final now = DateTime.now();
    await _service.addStudent(StudentModel(
      id: '',
      rollNumber: rollNumber,
      name: name,
      email: email,
      phone: phone,
      classId: classId,
      className: className,
      departmentId: departmentId,
      semesterId: semesterId,
      createdAt: now,
      updatedAt: now,
    ));
  }

  Future<void> updateStudent(String id, Map<String, dynamic> data) async {
    await _service.updateStudent(id, data);
  }

  Future<void> deleteStudent(String id, String classId) async {
    await _service.deleteStudent(id, classId);
  }

  // ─── Helpers ────────────────────────────────────────────

  /// Get students for a specific class.
  List<StudentModel> getStudentsForClass(String classId) {
    return _students.where((s) => s.classId == classId).toList();
  }

  /// Get classes for a specific teacher.
  List<ClassModel> getClassesForTeacher(String teacherId) {
    return _classes.where((c) => c.teacherId == teacherId).toList();
  }

  /// Get department by ID.
  DepartmentModel? getDepartmentById(String id) {
    try {
      return _departments.firstWhere((d) => d.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Get semester by ID.
  SemesterModel? getSemesterById(String id) {
    try {
      return _semesters.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Expose FirestoreService for attendance/marks operations.
  FirestoreService get firestoreService => _service;
}
