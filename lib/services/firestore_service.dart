import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/department_model.dart';
import '../models/semester_model.dart';
import '../models/class_model.dart';
import '../models/student_model.dart';
import '../models/attendance_model.dart';
import '../models/marks_model.dart';
import '../models/user_model.dart';

/// Unified Firestore CRUD service for all collections.
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ═══════════════════════════════════════════════════════════
  // DEPARTMENTS
  // ═══════════════════════════════════════════════════════════

  Stream<List<DepartmentModel>> streamDepartments() {
    return _db.collection('departments').orderBy('name').snapshots().map(
          (snap) => snap.docs.map((d) => DepartmentModel.fromFirestore(d)).toList(),
        );
  }

  Future<void> addDepartment(DepartmentModel dept) async {
    await _db.collection('departments').add(dept.toFirestore());
  }

  Future<void> updateDepartment(String id, Map<String, dynamic> data) async {
    await _db.collection('departments').doc(id).update(data);
  }

  Future<void> deleteDepartment(String id) async {
    await _db.collection('departments').doc(id).delete();
  }

  // ═══════════════════════════════════════════════════════════
  // SEMESTERS
  // ═══════════════════════════════════════════════════════════

  Stream<List<SemesterModel>> streamSemesters() {
    return _db.collection('semesters').orderBy('year', descending: true).snapshots().map(
          (snap) => snap.docs.map((d) => SemesterModel.fromFirestore(d)).toList(),
        );
  }

  Future<void> addSemester(SemesterModel sem) async {
    await _db.collection('semesters').add(sem.toFirestore());
  }

  Future<void> updateSemester(String id, Map<String, dynamic> data) async {
    await _db.collection('semesters').doc(id).update(data);
  }

  Future<void> deleteSemester(String id) async {
    await _db.collection('semesters').doc(id).delete();
  }

  // ═══════════════════════════════════════════════════════════
  // TEACHERS (uses Firebase Auth + Firestore)
  // ═══════════════════════════════════════════════════════════

  Stream<List<UserModel>> streamTeachers() {
    return _db
        .collection('users')
        .where('role', isEqualTo: 'teacher')
        .snapshots()
        .map(
          (snap) => snap.docs.map((d) => UserModel.fromFirestore(d)).toList(),
        );
  }

  /// Creates a Firebase Auth account + Firestore user document for a teacher.
  Future<void> addTeacher({
    required String name,
    required String email,
    required String password,
    required String departmentId,
    String? phone,
  }) async {
    FirebaseApp? tempApp;
    try {
      // Create teacher auth account using a temporary app instance
      // to avoid signing out the current admin user session.
      tempApp = await Firebase.initializeApp(
        name: 'TemporaryTeacherCreationApp',
        options: Firebase.app().options,
      );

      final tempAuth = FirebaseAuth.instanceFor(app: tempApp);
      final credential = await tempAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final uid = credential.user!.uid;
      final now = DateTime.now();

      // Create Firestore document
      await _db.collection('users').doc(uid).set({
        'uid': uid,
        'name': name.trim(),
        'email': email.trim(),
        'role': 'teacher',
        'departmentId': departmentId,
        'phone': phone,
        'isActive': true,
        'createdAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
      });

      debugPrint('✅ Teacher created: $email (UID: $uid)');
    } catch (e) {
      debugPrint('❌ Error creating teacher: $e');
      rethrow;
    } finally {
      if (tempApp != null) {
        await tempApp.delete();
      }
    }
  }

  Future<void> updateTeacher(String uid, Map<String, dynamic> data) async {
    data['updatedAt'] = Timestamp.now();
    await _db.collection('users').doc(uid).update(data);
  }

  Future<void> deleteTeacher(String uid) async {
    // Soft delete — set isActive to false
    await _db.collection('users').doc(uid).update({
      'isActive': false,
      'updatedAt': Timestamp.now(),
    });
  }

  // ═══════════════════════════════════════════════════════════
  // CLASSES
  // ═══════════════════════════════════════════════════════════

  Stream<List<ClassModel>> streamClasses() {
    return _db.collection('classes').orderBy('subjectCode').snapshots().map(
          (snap) => snap.docs.map((d) => ClassModel.fromFirestore(d)).toList(),
        );
  }

  Stream<List<ClassModel>> streamClassesForTeacher(String teacherId) {
    return _db
        .collection('classes')
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map(
          (snap) {
            final list = snap.docs.map((d) => ClassModel.fromFirestore(d)).toList();
            list.sort((a, b) => a.subjectCode.compareTo(b.subjectCode));
            return list;
          },
        );
  }

  Future<void> addClass(ClassModel cls) async {
    await _db.collection('classes').add(cls.toFirestore());
  }

  Future<void> updateClass(String id, Map<String, dynamic> data) async {
    data['updatedAt'] = Timestamp.now();
    await _db.collection('classes').doc(id).update(data);
  }

  Future<void> deleteClass(String id) async {
    await _db.collection('classes').doc(id).delete();
  }

  // ═══════════════════════════════════════════════════════════
  // STUDENTS
  // ═══════════════════════════════════════════════════════════

  Stream<List<StudentModel>> streamStudents() {
    return _db.collection('students').orderBy('rollNumber').snapshots().map(
          (snap) => snap.docs.map((d) => StudentModel.fromFirestore(d)).toList(),
        );
  }

  Stream<List<StudentModel>> streamStudentsByClass(String classId) {
    return _db
        .collection('students')
        .where('classId', isEqualTo: classId)
        .snapshots()
        .map(
          (snap) {
            final list = snap.docs.map((d) => StudentModel.fromFirestore(d)).toList();
            list.sort((a, b) => a.rollNumber.compareTo(b.rollNumber));
            return list;
          },
        );
  }

  Future<void> addStudent(StudentModel student) async {
    final docRef = await _db.collection('students').add(student.toFirestore());
    // Update class student count
    await _db.collection('classes').doc(student.classId).update({
      'totalStudents': FieldValue.increment(1),
    });
    debugPrint('✅ Student added: ${student.name} (${docRef.id})');
  }

  Future<void> updateStudent(String id, Map<String, dynamic> data) async {
    data['updatedAt'] = Timestamp.now();
    await _db.collection('students').doc(id).update(data);
  }

  Future<void> deleteStudent(String id, String classId) async {
    await _db.collection('students').doc(id).delete();
    await _db.collection('classes').doc(classId).update({
      'totalStudents': FieldValue.increment(-1),
    });
  }

  // ═══════════════════════════════════════════════════════════
  // ATTENDANCE
  // ═══════════════════════════════════════════════════════════

  /// Get attendance for a class on a specific date.
  Future<AttendanceModel?> getAttendance(String classId, String date) async {
    final snap = await _db
        .collection('attendance')
        .where('classId', isEqualTo: classId)
        .where('date', isEqualTo: date)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return null;
    return AttendanceModel.fromFirestore(snap.docs.first);
  }

  /// Save or update attendance for a class on a date.
  Future<void> saveAttendance(AttendanceModel attendance) async {
    // Check if attendance already exists for this class + date
    final existing = await _db
        .collection('attendance')
        .where('classId', isEqualTo: attendance.classId)
        .where('date', isEqualTo: attendance.date)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      // Update existing
      await existing.docs.first.reference.update(attendance.toFirestore());
      debugPrint('✅ Attendance updated for ${attendance.date}');
    } else {
      // Create new
      await _db.collection('attendance').add(attendance.toFirestore());
      debugPrint('✅ Attendance saved for ${attendance.date}');
    }
  }

  /// Stream attendance records for a class.
  Stream<List<AttendanceModel>> streamAttendanceForClass(String classId) {
    return _db
        .collection('attendance')
        .where('classId', isEqualTo: classId)
        .snapshots()
        .map(
          (snap) {
            final list = snap.docs.map((d) => AttendanceModel.fromFirestore(d)).toList();
            list.sort((a, b) => b.date.compareTo(a.date)); // Descending
            return list;
          },
        );
  }

  /// Get all attendance for a class (one-time fetch).
  Future<List<AttendanceModel>> getAttendanceForClass(String classId) async {
    final snap = await _db
        .collection('attendance')
        .where('classId', isEqualTo: classId)
        .get();
    final list = snap.docs.map((d) => AttendanceModel.fromFirestore(d)).toList();
    list.sort((a, b) => b.date.compareTo(a.date)); // Descending
    return list;
  }

  // ═══════════════════════════════════════════════════════════
  // MARKS
  // ═══════════════════════════════════════════════════════════

  /// Save a marks assessment.
  Future<void> saveMarks(MarksModel marks) async {
    await _db.collection('marks').add(marks.toFirestore());
    debugPrint('✅ Marks saved: ${marks.title}');
  }

  /// Update existing marks.
  Future<void> updateMarks(String id, Map<String, dynamic> data) async {
    data['updatedAt'] = Timestamp.now();
    await _db.collection('marks').doc(id).update(data);
  }

  /// Stream marks for a class.
  Stream<List<MarksModel>> streamMarksForClass(String classId) {
    return _db
        .collection('marks')
        .where('classId', isEqualTo: classId)
        .snapshots()
        .map(
          (snap) {
            final list = snap.docs.map((d) => MarksModel.fromFirestore(d)).toList();
            list.sort((a, b) => b.date.compareTo(a.date)); // Descending
            return list;
          },
        );
  }

  /// Get all marks for a class (one-time fetch).
  Future<List<MarksModel>> getMarksForClass(String classId) async {
    final snap = await _db
        .collection('marks')
        .where('classId', isEqualTo: classId)
        .get();
    final list = snap.docs.map((d) => MarksModel.fromFirestore(d)).toList();
    list.sort((a, b) => b.date.compareTo(a.date)); // Descending
    return list;
  }

  Future<void> deleteMarks(String id) async {
    await _db.collection('marks').doc(id).delete();
  }

  // ═══════════════════════════════════════════════════════════
  // COUNTS (for dashboard)
  // ═══════════════════════════════════════════════════════════

  Future<int> getCount(String collection) async {
    final snap = await _db.collection(collection).count().get();
    return snap.count ?? 0;
  }

  Future<int> getTeacherCount() async {
    final snap = await _db
        .collection('users')
        .where('role', isEqualTo: 'teacher')
        .count()
        .get();
    return snap.count ?? 0;
  }

  // ═══════════════════════════════════════════════════════════
  // SUPER ADMIN — GLOBAL QUERIES
  // ═══════════════════════════════════════════════════════════

  /// Stream all HODs across all departments.
  Stream<List<UserModel>> streamHODs() {
    return _db
        .collection('users')
        .where('role', isEqualTo: 'hod')
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => UserModel.fromFirestore(d)).toList());
  }

  /// Stream ALL users (HODs + Teachers) — Super Admin global view.
  Stream<List<UserModel>> streamAllUsers() {
    return _db
        .collection('users')
        .where('role', whereIn: ['hod', 'teacher'])
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => UserModel.fromFirestore(d)).toList());
  }

  /// Stream all teachers across all departments (no dept filter).
  Stream<List<UserModel>> streamAllTeachers() {
    return _db
        .collection('users')
        .where('role', isEqualTo: 'teacher')
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => UserModel.fromFirestore(d)).toList());
  }

  /// Fetch global stats for Super Admin dashboard.
  Future<Map<String, int>> getGlobalStats() async {
    final results = await Future.wait([
      _db.collection('departments').count().get(),
      _db.collection('users').where('role', isEqualTo: 'hod').count().get(),
      _db.collection('users').where('role', isEqualTo: 'teacher').count().get(),
      _db.collection('students').count().get(),
      _db.collection('classes').count().get(),
    ]);
    return {
      'departments': results[0].count ?? 0,
      'hods': results[1].count ?? 0,
      'teachers': results[2].count ?? 0,
      'students': results[3].count ?? 0,
      'classes': results[4].count ?? 0,
    };
  }

  // ═══════════════════════════════════════════════════════════
  // SUPER ADMIN — HOD MANAGEMENT
  // ═══════════════════════════════════════════════════════════

  /// Create a Firebase Auth account + Firestore doc for a new HOD.
  /// Also updates the department's hodId field.
  Future<void> addHOD({
    required String name,
    required String email,
    required String password,
    required String departmentId,
    String? phone,
  }) async {
    FirebaseApp? tempApp;
    try {
      // Create Firebase Auth account for HOD using a temporary app instance
      // to avoid signing out the current admin user session.
      tempApp = await Firebase.initializeApp(
        name: 'TemporaryHODCreationApp',
        options: Firebase.app().options,
      );

      final tempAuth = FirebaseAuth.instanceFor(app: tempApp);
      final credential = await tempAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      final uid = credential.user!.uid;
      final now = DateTime.now();

      // Create Firestore user document
      await _db.collection('users').doc(uid).set({
        'uid': uid,
        'name': name.trim(),
        'email': email.trim(),
        'role': 'hod',
        'departmentId': departmentId,
        'phone': phone,
        'isActive': true,
        'createdAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
      });

      // Link HOD to the department
      if (departmentId.isNotEmpty) {
        await _db.collection('departments').doc(departmentId).update({
          'hodId': uid,
          'hodName': name.trim(),
        });
      }

      debugPrint('✅ HOD created: $email (UID: $uid)');
    } catch (e) {
      debugPrint('❌ Error creating HOD: $e');
      rethrow;
    } finally {
      if (tempApp != null) {
        await tempApp.delete();
      }
    }
  }

  /// Update HOD profile in Firestore.
  Future<void> updateHOD(String uid, Map<String, dynamic> data) async {
    data['updatedAt'] = Timestamp.now();
    await _db.collection('users').doc(uid).update(data);
    // If departmentId changed, update department's hodId
    if (data.containsKey('departmentId')) {
      await _db.collection('departments').doc(data['departmentId']).update({
        'hodId': uid,
        'hodName': data['name'] ?? '',
      });
    }
  }

  /// Soft-delete a HOD (set isActive = false).
  Future<void> deleteHOD(String uid) async {
    await _db.collection('users').doc(uid).update({
      'isActive': false,
      'updatedAt': Timestamp.now(),
    });
  }

  /// Reassign HOD to a different department.
  Future<void> reassignHOD(String hodUid, String newDepartmentId, String hodName) async {
    await _db.collection('users').doc(hodUid).update({
      'departmentId': newDepartmentId,
      'updatedAt': Timestamp.now(),
    });
    await _db.collection('departments').doc(newDepartmentId).update({
      'hodId': hodUid,
      'hodName': hodName,
    });
  }

  // ═══════════════════════════════════════════════════════════
  // SUPER ADMIN — DEPARTMENT MANAGEMENT
  // ═══════════════════════════════════════════════════════════

  /// Fetch a single department by ID.
  Future<DepartmentModel?> getDepartment(String id) async {
    final doc = await _db.collection('departments').doc(id).get();
    if (!doc.exists) return null;
    return DepartmentModel.fromFirestore(doc);
  }

  /// Get count of teachers in a specific department.
  Future<int> getTeacherCountForDept(String departmentId) async {
    final snap = await _db
        .collection('users')
        .where('role', isEqualTo: 'teacher')
        .where('departmentId', isEqualTo: departmentId)
        .count()
        .get();
    return snap.count ?? 0;
  }

  /// Get count of students in a specific department (via classes).
  Future<int> getStudentCountForDept(String departmentId) async {
    final snap = await _db
        .collection('students')
        .where('departmentId', isEqualTo: departmentId)
        .count()
        .get();
    return snap.count ?? 0;
  }

  /// Stream teachers in a specific department.
  Stream<List<UserModel>> streamTeachersForDept(String departmentId) {
    return _db
        .collection('users')
        .where('role', isEqualTo: 'teacher')
        .where('departmentId', isEqualTo: departmentId)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => UserModel.fromFirestore(d)).toList());
  }

  /// Add teacher for Super Admin (can assign to any dept).
  Future<void> addTeacherGlobal({
    required String name,
    required String email,
    required String password,
    required String departmentId,
    String? phone,
  }) async {
    FirebaseApp? tempApp;
    try {
      tempApp = await Firebase.initializeApp(
        name: 'TemporaryTeacherGlobalCreationApp',
        options: Firebase.app().options,
      );

      final tempAuth = FirebaseAuth.instanceFor(app: tempApp);
      final credential = await tempAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      final uid = credential.user!.uid;
      final now = DateTime.now();
      await _db.collection('users').doc(uid).set({
        'uid': uid,
        'name': name.trim(),
        'email': email.trim(),
        'role': 'teacher',
        'departmentId': departmentId,
        'phone': phone,
        'isActive': true,
        'createdAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
      });
      debugPrint('✅ Teacher (global) created: $email');
    } catch (e) {
      debugPrint('❌ Error creating teacher: $e');
      rethrow;
    } finally {
      if (tempApp != null) {
        await tempApp.delete();
      }
    }
  }
}
