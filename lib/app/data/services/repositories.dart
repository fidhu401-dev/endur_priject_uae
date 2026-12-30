import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sqflite/sqflite.dart';
import '../models/app_settings.dart';
import '../models/attendance_record.dart';
import '../models/employee.dart';
import '../models/leave_record.dart';
import '../models/salary_adjustment.dart';
import 'database_service.dart';
import 'firebase_auth_service.dart';

class SettingsService {
  final DatabaseService _db = DatabaseService.instance;

  Future<AppSettings> getSettings() async {
    final rows = await _db.query('settings');
    final map = <String, String>{};
    for (final row in rows) {
      map[row['key'] as String] = (row['value'] ?? '').toString();
    }
    if (map.isEmpty) return AppSettings.defaults();
    return AppSettings.fromMap(map);
  }

  Future<void> saveSettings(AppSettings settings) async {
    final db = await _db.database;
    final batch = db.batch();
    settings.toMap().forEach((key, value) {
      batch.insert('settings', {'key': key, 'value': value},
          conflictAlgorithm: ConflictAlgorithm.replace);
    });
    await batch.commit(noResult: true);
  }
}

class EmployeeService {
  final DatabaseService _db = DatabaseService.instance;

  Future<List<Employee>> getAll({bool activeOnly = false}) async {
    final rows = await _db.query(
      'employees',
      where: activeOnly ? 'isActive = 1' : null,
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(Employee.fromMap).toList();
  }

  Future<Employee?> getById(int id) async {
    final rows = await _db.query('employees', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Employee.fromMap(rows.first);
  }

  Future<int> insert(Employee employee) => _db.insert('employees', employee.toMap()..remove('id'));

  Future<int> update(Employee employee) => _db.update('employees', employee.toMap()..remove('id'), employee.id!);

  Future<int> delete(int id) => _db.delete('employees', id);

  Future<String> nextEmployeeCode() async {
    final rows = await _db.rawQuery("SELECT employeeCode FROM employees ORDER BY id DESC LIMIT 1");
    if (rows.isEmpty) return 'EMP-001';
    final last = (rows.first['employeeCode'] ?? '').toString();
    final match = RegExp(r'(\d+)').firstMatch(last);
    if (match == null) return 'EMP-001';
    final n = int.tryParse(match.group(1)!) ?? 0;
    final next = (n + 1).toString().padLeft(3, '0');
    return 'EMP-$next';
  }
}

class AttendanceService {
  final DatabaseService _db = DatabaseService.instance;

  Future<List<AttendanceRecord>> getAll() async {
    final rows = await _db.query('attendance', orderBy: 'date DESC, id DESC');
    return rows.map(AttendanceRecord.fromMap).toList();
  }

  Future<List<AttendanceRecord>> getByDate(String date) async {
    final rows = await _db.query('attendance', where: 'date = ?', whereArgs: [date], orderBy: 'id DESC');
    return rows.map(AttendanceRecord.fromMap).toList();
  }

  Future<List<AttendanceRecord>> getByDateRange(String startDate, String endDate) async {
    final rows = await _db.query(
      'attendance',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startDate, endDate],
      orderBy: 'date ASC, id ASC',
    );
    return rows.map(AttendanceRecord.fromMap).toList();
  }

  Future<List<AttendanceRecord>> getByEmployee(int employeeId) async {
    final rows = await _db.query('attendance', where: 'employeeId = ?', whereArgs: [employeeId], orderBy: 'date DESC');
    return rows.map(AttendanceRecord.fromMap).toList();
  }

  Future<List<AttendanceRecord>> getByMonth(String monthKey) async {
    final rows = await _db.query('attendance', where: 'date LIKE ?', whereArgs: ['$monthKey%'], orderBy: 'date DESC');
    return rows.map(AttendanceRecord.fromMap).toList();
  }

  Future<List<AttendanceRecord>> getByEmployeeAndMonth(int employeeId, String monthKey) async {
    final rows = await _db.query(
      'attendance',
      where: 'employeeId = ? AND date LIKE ?',
      whereArgs: [employeeId, '$monthKey%'],
      orderBy: 'date ASC',
    );
    return rows.map(AttendanceRecord.fromMap).toList();
  }

  Future<AttendanceRecord?> getByEmployeeAndDate(int employeeId, String date) async {
    final rows = await _db.query('attendance', where: 'employeeId = ? AND date = ?', whereArgs: [employeeId, date], limit: 1);
    if (rows.isEmpty) return null;
    return AttendanceRecord.fromMap(rows.first);
  }

  Future<int> upsert(AttendanceRecord record) async {
    final existing = await getByEmployeeAndDate(record.employeeId, record.date);
    if (existing == null) {
      return _db.insert('attendance', record.toMap()..remove('id'));
    }
    // Preserve sourceLeaveId unless explicitly provided, to avoid accidental detachment.
    final merged = record.copyWith(
      sourceLeaveId: record.sourceLeaveId ?? existing.sourceLeaveId,
    );
    return _db.update('attendance', merged.toMap()..remove('id'), existing.id!);
  }

  Future<int> delete(int id) => _db.delete('attendance', id);
}

class LeaveService {
  final DatabaseService _db = DatabaseService.instance;

  Future<List<LeaveRecord>> getAll() async {
    final rows = await _db.query('leaves', orderBy: 'startDate DESC, id DESC');
    return rows.map(LeaveRecord.fromMap).toList();
  }

  Future<List<LeaveRecord>> getByEmployee(int employeeId) async {
    final rows = await _db.query('leaves', where: 'employeeId = ?', whereArgs: [employeeId], orderBy: 'startDate DESC');
    return rows.map(LeaveRecord.fromMap).toList();
  }

  Future<List<LeaveRecord>> getApprovedInRange(String start, String end) async {
    final rows = await _db.rawQuery(
      '''
      SELECT * FROM leaves
      WHERE status = 'Approved'
        AND NOT (endDate < ? OR startDate > ?)
      ORDER BY startDate DESC
      ''',
      [start, end],
    );
    return rows.map(LeaveRecord.fromMap).toList();
  }

  Future<int> insert(LeaveRecord record) => _db.insert('leaves', record.toMap()..remove('id'));

  Future<int> update(LeaveRecord record) => _db.update('leaves', record.toMap()..remove('id'), record.id!);

  Future<int> delete(int id) => _db.delete('leaves', id);

  /// Saves a leave and synchronizes generated leave-attendance atomically.
  /// Returns the saved leave id.
  Future<int> saveAndSyncLeave({
    required LeaveRecord record,
    required List<String> leaveDates,
    required String leaveNote,
  }) async {
    return _db.transaction<int>((txn) async {
      int leaveId;
      final data = record.toMap()..remove('id');
      if (record.id == null) {
        leaveId = await txn.insert('leaves', data);
      } else {
        leaveId = record.id!;
        await txn.update('leaves', data, where: 'id = ?', whereArgs: [leaveId]);
      }

      final existingSynced = await txn.query(
        'attendance',
        where: 'sourceLeaveId = ?',
        whereArgs: [leaveId],
      );

      final keepDates = leaveDates.toSet();
      for (final row in existingSynced) {
        final date = (row['date'] ?? '').toString();
        final id = (row['id'] as num?)?.toInt();
        if (id == null) continue;
        final shouldKeep = record.status == 'Approved' && keepDates.contains(date);
        if (!shouldKeep) {
          await txn.delete('attendance', where: 'id = ? AND sourceLeaveId = ?', whereArgs: [id, leaveId]);
        }
      }

      if (record.status == 'Approved') {
        for (final date in leaveDates) {
          final existingRows = await txn.query(
            'attendance',
            where: 'employeeId = ? AND date = ?',
            whereArgs: [record.employeeId, date],
            limit: 1,
          );

          if (existingRows.isEmpty) {
            await txn.insert('attendance', {
              'employeeId': record.employeeId,
              'date': date,
              'checkIn': null,
              'checkOut': null,
              'status': 'Leave',
              'workHours': 0,
              'overtimeHours': 0,
              'lateMinutes': 0,
              'earlyLeaveMinutes': 0,
              'notes': leaveNote,
              'manualOvertime': 0,
              'overtimeRateMultiplier': null,
              'sourceLeaveId': leaveId,
            });
            continue;
          }

          final row = existingRows.first;
          final existingId = (row['id'] as num).toInt();
          final status = (row['status'] ?? '').toString();
          final sourceLeaveId = (row['sourceLeaveId'] as num?)?.toInt();

          final canManage = sourceLeaveId == leaveId || status == 'Leave';
          final isWorkStatus = status == 'Present' || status == 'Half Day';
          if (!canManage || isWorkStatus) continue;

          await txn.update(
            'attendance',
            {
              'employeeId': record.employeeId,
              'date': date,
              'checkIn': null,
              'checkOut': null,
              'status': 'Leave',
              'workHours': 0,
              'overtimeHours': 0,
              'lateMinutes': 0,
              'earlyLeaveMinutes': 0,
              'notes': leaveNote,
              'manualOvertime': 0,
              'overtimeRateMultiplier': null,
              'sourceLeaveId': leaveId,
            },
            where: 'id = ?',
            whereArgs: [existingId],
          );
        }
      }

      return leaveId;
    });
  }

  Future<void> deleteAndUnsyncLeave(int leaveId) async {
    await _db.transaction<void>((txn) async {
      await txn.delete('attendance', where: 'sourceLeaveId = ?', whereArgs: [leaveId]);
      await txn.delete('leaves', where: 'id = ?', whereArgs: [leaveId]);
    });
  }
}

class SalaryAdjustmentService {
  final DatabaseService _db = DatabaseService.instance;

  Future<List<SalaryAdjustment>> getByMonth(String monthKey) async {
    final rows = await _db.query('salary_adjustments', where: 'monthKey = ?', whereArgs: [monthKey]);
    return rows.map(SalaryAdjustment.fromMap).toList();
  }

  Future<void> upsert(SalaryAdjustment adjustment) async {
    final db = await _db.database;
    await db.insert(
      'salary_adjustments',
      adjustment.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}

enum AuthFailureReason { invalidCredentials, locked }

enum AuthResult { created, signedIn, invalid }

class AuthSignInResult {
  final AuthResult result;
  final AuthFailureReason? failureReason;
  final DateTime? lockedUntil;
  final String? message;

  const AuthSignInResult(this.result, {this.failureReason, this.lockedUntil, this.message});

  bool get isInvalid => result == AuthResult.invalid;
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final DatabaseService _db = DatabaseService.instance;
  final FirebaseAuthService _firebaseAuth = FirebaseAuthService.instance;
  static const int _maxFailedAttempts = 5;
  static const Duration _lockDuration = Duration(minutes: 15);

  Future<bool> hasCredentials() async {
    final rows = await _db.query('auth', where: 'id = ?', whereArgs: [1], limit: 1);
    if (rows.isNotEmpty) return true;
    return _firebaseAuth.currentUser != null;
  }

  Future<bool> isSignedIn() async {
    if (_firebaseAuth.currentUser != null) return true;
    final rows = await _db.query('auth', where: 'id = ?', whereArgs: [1], limit: 1);
    if (rows.isEmpty) return false;
    return rows.first['signedIn'] == 1;
  }

  Future<String?> savedEmail() async {
    final firebaseEmail = _firebaseAuth.currentUser?.email;
    if (firebaseEmail != null && firebaseEmail.isNotEmpty) return firebaseEmail;
    final rows = await _db.query('auth', where: 'id = ?', whereArgs: [1], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['email']?.toString();
  }

  Future<AuthSignInResult> signUp(String email, String password) async {
    final normalizedEmail = email.trim().toLowerCase();
    final db = await _db.database;
    final rows = await db.query('auth', where: 'id = ?', whereArgs: [1], limit: 1);
    if (rows.isNotEmpty) {
      return const AuthSignInResult(AuthResult.invalid, message: 'An account already exists on this device. Please sign in.');
    }
    try {
      await _firebaseAuth.createAccount(normalizedEmail, password);
      await _saveLocalCredentials(normalizedEmail, password, signedIn: true);
      return const AuthSignInResult(AuthResult.created);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        try {
          await _firebaseAuth.signInWithEmail(normalizedEmail, password);
          await _saveLocalCredentials(normalizedEmail, password, signedIn: true);
          return const AuthSignInResult(AuthResult.signedIn);
        } on FirebaseAuthException catch (e2) {
          return AuthSignInResult(AuthResult.invalid, failureReason: AuthFailureReason.invalidCredentials, message: _firebaseAuth.friendlyError(e2));
        }
      }
      if (e.code == 'network-request-failed' || e.code == 'operation-not-allowed') {
        await _saveLocalCredentials(normalizedEmail, password, signedIn: true);
        return AuthSignInResult(AuthResult.created, message: 'Account created locally. ${_firebaseAuth.friendlyError(e)}');
      }
      return AuthSignInResult(AuthResult.invalid, failureReason: AuthFailureReason.invalidCredentials, message: _firebaseAuth.friendlyError(e));
    } catch (_) {
      await _saveLocalCredentials(normalizedEmail, password, signedIn: true);
      return const AuthSignInResult(AuthResult.created);
    }
  }
  Future<AuthSignInResult> signIn(String email, String password) async {
    final normalizedEmail = email.trim().toLowerCase();
    final db = await _db.database;
    final rows = await db.query('auth', where: 'id = ?', whereArgs: [1], limit: 1);

    // Prefer Firebase Authentication when available; keep local auth as preserved fallback.
    try {
      if (rows.isEmpty) {
        await _firebaseAuth.createAccount(normalizedEmail, password);
        await _saveLocalCredentials(normalizedEmail, password, signedIn: true);
        return const AuthSignInResult(AuthResult.created);
      }

      final local = await _signInLocal(normalizedEmail, password, rows.first);
      if (local.isInvalid) return local;

      try {
        await _firebaseAuth.signInWithEmail(normalizedEmail, password);
      } on FirebaseAuthException catch (e) {
        // If no Firebase account exists yet, create one using the verified local credentials.
        if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
          try {
            await _firebaseAuth.createAccount(normalizedEmail, password);
          } on FirebaseAuthException catch (e2) {
            // Keep local sign-in successful if Firebase cannot be linked now.
            if (e2.code != 'email-already-in-use') {
              return AuthSignInResult(local.result, message: 'Signed in locally. Cloud sign-in pending: ${_firebaseAuth.friendlyError(e2)}');
            }
          }
        } else if (e.code == 'network-request-failed' || e.code == 'too-many-requests' || e.code == 'operation-not-allowed') {
          return AuthSignInResult(local.result, message: 'Signed in locally. ${_firebaseAuth.friendlyError(e)}');
        } else {
          // Local credentials were valid; don't block access on Firebase-side mismatch.
          return AuthSignInResult(local.result, message: 'Signed in locally. ${_firebaseAuth.friendlyError(e)}');
        }
      }
      return local;
    } on FirebaseAuthException catch (e) {
      // No local credentials yet: surface Firebase auth errors, but fall back only when appropriate.
      if (rows.isEmpty) {
        if (e.code == 'email-already-in-use') {
          try {
            await _firebaseAuth.signInWithEmail(normalizedEmail, password);
            await _saveLocalCredentials(normalizedEmail, password, signedIn: true);
            return const AuthSignInResult(AuthResult.signedIn);
          } on FirebaseAuthException catch (e2) {
            return AuthSignInResult(AuthResult.invalid, failureReason: AuthFailureReason.invalidCredentials, message: _firebaseAuth.friendlyError(e2));
          }
        }
        if (e.code == 'network-request-failed' || e.code == 'operation-not-allowed') {
          // Preserve local-only access when Firebase is unavailable/misconfigured.
          await _saveLocalCredentials(normalizedEmail, password, signedIn: true);
          return AuthSignInResult(AuthResult.created, message: 'Account created locally. ${_firebaseAuth.friendlyError(e)}');
        }
        return AuthSignInResult(AuthResult.invalid, failureReason: AuthFailureReason.invalidCredentials, message: _firebaseAuth.friendlyError(e));
      }
      return AuthSignInResult(AuthResult.invalid, failureReason: AuthFailureReason.invalidCredentials, message: _firebaseAuth.friendlyError(e));
    } catch (_) {
      if (rows.isEmpty) {
        await _saveLocalCredentials(normalizedEmail, password, signedIn: true);
        return const AuthSignInResult(AuthResult.created);
      }
      return _signInLocal(normalizedEmail, password, rows.first);
    }
  }

  Future<AuthSignInResult> _signInLocal(String normalizedEmail, String password, Map<String, Object?> row) async {
    final db = await _db.database;
    final lockedUntilRaw = row['lockedUntil']?.toString();
    final lockedUntil = lockedUntilRaw == null || lockedUntilRaw.isEmpty ? null : DateTime.tryParse(lockedUntilRaw);
    final now = DateTime.now();
    if (lockedUntil != null && lockedUntil.isAfter(now)) {
      return AuthSignInResult(AuthResult.invalid, failureReason: AuthFailureReason.locked, lockedUntil: lockedUntil);
    }

    final savedEmail = (row['email'] ?? '').toString().toLowerCase();
    final salt = (row['passwordSalt'] ?? '').toString();
    final savedHash = (row['passwordHash'] ?? '').toString();
    final incomingHash = _hashPassword(password, salt, legacyCompatibilityHash: savedHash);
    final valid = savedEmail == normalizedEmail && _constantTimeEquals(savedHash, incomingHash);

    if (!valid) {
      final attempts = ((row['failedAttempts'] as num?)?.toInt() ?? 0) + 1;
      final lock = attempts >= _maxFailedAttempts;
      await db.update('auth', {
        'signedIn': 0,
        'failedAttempts': lock ? 0 : attempts,
        'lockedUntil': lock ? now.add(_lockDuration).toIso8601String() : null,
      }, where: 'id = ?', whereArgs: [1]);
      return AuthSignInResult(
        AuthResult.invalid,
        failureReason: lock ? AuthFailureReason.locked : AuthFailureReason.invalidCredentials,
        lockedUntil: lock ? now.add(_lockDuration) : null,
      );
    }

    final upgraded = _isLegacySha256Hash(savedHash) ? _hashPassword(password, salt) : savedHash;
    await db.update('auth', {
      'email': normalizedEmail,
      'passwordHash': upgraded,
      'signedIn': 1,
      'failedAttempts': 0,
      'lockedUntil': null,
    }, where: 'id = ?', whereArgs: [1]);
    return const AuthSignInResult(AuthResult.signedIn);
  }

  Future<void> _saveLocalCredentials(String email, String password, {required bool signedIn}) async {
    final db = await _db.database;
    final salt = _generateSalt();
    final hash = _hashPassword(password, salt);
    await db.insert('auth', {
      'id': 1,
      'email': email,
      'passwordHash': hash,
      'passwordSalt': salt,
      'signedIn': signedIn ? 1 : 0,
      'failedAttempts': 0,
      'lockedUntil': null,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> signOut() async {
    await _db.update('auth', {'signedIn': 0}, 1);
    try {
      await _firebaseAuth.signOut();
    } catch (_) {
      // Local sign-out is the source of truth for offline access.
    }
  }

  String _hashPassword(String password, String salt, {String? legacyCompatibilityHash}) {
    if (legacyCompatibilityHash != null && _isLegacySha256Hash(legacyCompatibilityHash)) {
      return sha256.convert(utf8.encode('$salt:$password')).toString();
    }
    const iterations = 120000;
    const dkLen = 32;
    final saltBytes = base64.decode(salt);
    final derived = _pbkdf2HmacSha256(utf8.encode(password), saltBytes, iterations, dkLen);
    return 'pbkdf2_sha256\$$iterations\$${base64.encode(derived)}';
  }

  bool _isLegacySha256Hash(String hash) => !hash.startsWith('pbkdf2_sha256\$');

  List<int> _pbkdf2HmacSha256(List<int> password, List<int> salt, int iterations, int dkLen) {
    final hLen = 32;
    final blockCount = (dkLen / hLen).ceil();
    final out = <int>[];
    for (var block = 1; block <= blockCount; block++) {
      final u1 = _hmacSha256(password, [...salt, ..._int32Be(block)]);
      var u = u1;
      final t = List<int>.from(u1);
      for (var i = 1; i < iterations; i++) {
        u = _hmacSha256(password, u);
        for (var j = 0; j < t.length; j++) {
          t[j] ^= u[j];
        }
      }
      out.addAll(t);
    }
    return out.sublist(0, dkLen);
  }

  List<int> _hmacSha256(List<int> key, List<int> message) {
    const blockSize = 64;
    var k = List<int>.from(key);
    if (k.length > blockSize) {
      k = sha256.convert(k).bytes;
    }
    if (k.length < blockSize) {
      k = [...k, ...List<int>.filled(blockSize - k.length, 0)];
    }
    final oPad = List<int>.generate(blockSize, (i) => k[i] ^ 0x5c);
    final iPad = List<int>.generate(blockSize, (i) => k[i] ^ 0x36);
    final inner = sha256.convert([...iPad, ...message]).bytes;
    return sha256.convert([...oPad, ...inner]).bytes;
  }

  List<int> _int32Be(int i) => [(i >> 24) & 0xff, (i >> 16) & 0xff, (i >> 8) & 0xff, i & 0xff];

  bool _constantTimeEquals(String a, String b) {
    final aa = utf8.encode(a);
    final bb = utf8.encode(b);
    if (aa.length != bb.length) return false;
    var diff = 0;
    for (var i = 0; i < aa.length; i++) {
      diff |= aa[i] ^ bb[i];
    }
    return diff == 0;
  }

  String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64.encode(bytes);
  }
}
