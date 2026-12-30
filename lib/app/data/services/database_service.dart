import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/app_settings.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;
  String? _dbPath;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _init();
    return _db!;
  }

  Future<String> get databasePath async {
    if (_dbPath != null) return _dbPath!;
    final dir = await getApplicationDocumentsDirectory();
    _dbPath = p.join(dir.path, 'worktrack.db');
    return _dbPath!;
  }

  Future<Database> _init() async {
    final path = await databasePath;
    return openDatabase(
      path,
      version: 6,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: (db) async {
        await _ensureSchema(db);
      },
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE employees (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employeeCode TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        phone TEXT,
        designation TEXT,
        joiningDate TEXT,
        basicSalary REAL NOT NULL DEFAULT 0,
        hourlyRate REAL NOT NULL DEFAULT 0,
        workStart TEXT NOT NULL DEFAULT '09:00',
        workEnd TEXT NOT NULL DEFAULT '18:00',
        breakMinutes INTEGER NOT NULL DEFAULT 60,
        isActive INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employeeId INTEGER NOT NULL,
        date TEXT NOT NULL,
        checkIn TEXT,
        checkOut TEXT,
        status TEXT NOT NULL,
        workHours REAL NOT NULL DEFAULT 0,
        overtimeHours REAL NOT NULL DEFAULT 0,
        lateMinutes INTEGER NOT NULL DEFAULT 0,
        earlyLeaveMinutes INTEGER NOT NULL DEFAULT 0,
        notes TEXT DEFAULT '',
        manualOvertime INTEGER NOT NULL DEFAULT 0,
        overtimeRateMultiplier REAL,
        sourceLeaveId INTEGER,
        FOREIGN KEY(employeeId) REFERENCES employees(id) ON DELETE CASCADE,
        FOREIGN KEY(sourceLeaveId) REFERENCES leaves(id) ON DELETE SET NULL,
        UNIQUE(employeeId, date)
      )
    ''');

    await db.execute('''
      CREATE TABLE leaves (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employeeId INTEGER NOT NULL,
        leaveType TEXT NOT NULL,
        startDate TEXT NOT NULL,
        endDate TEXT NOT NULL,
        reason TEXT,
        status TEXT NOT NULL DEFAULT 'Approved',
        FOREIGN KEY(employeeId) REFERENCES employees(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE auth (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        email TEXT NOT NULL,
        passwordHash TEXT NOT NULL,
        passwordSalt TEXT NOT NULL,
        signedIn INTEGER NOT NULL DEFAULT 0,
        failedAttempts INTEGER NOT NULL DEFAULT 0,
        lockedUntil TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE salary_adjustments (
        employeeId INTEGER NOT NULL,
        monthKey TEXT NOT NULL,
        allowance REAL NOT NULL DEFAULT 0,
        deduction REAL NOT NULL DEFAULT 0,
        updatedAt TEXT NOT NULL,
        PRIMARY KEY(employeeId, monthKey),
        FOREIGN KEY(employeeId) REFERENCES employees(id) ON DELETE CASCADE
      )
    ''');

    await _createIndexes(db);
    await _seedSettings(db, overwrite: false);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // IMPORTANT: migrations must be non-destructive. Never delete user data here.
    if (oldVersion < 2) {
      // Legacy cleanup only removed old company keys; keep behavior safe.
      await db.delete(
        'settings',
        where: 'key IN (?, ?, ?, ?)',
        whereArgs: ['companyName', 'companyEmail', 'companyPhone', 'companyAddress'],
      );
    }
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS auth (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          email TEXT NOT NULL,
          passwordHash TEXT NOT NULL,
          passwordSalt TEXT NOT NULL,
          signedIn INTEGER NOT NULL DEFAULT 0
        )
      ''');
    }
    if (oldVersion < 5) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS salary_adjustments (
          employeeId INTEGER NOT NULL,
          monthKey TEXT NOT NULL,
          allowance REAL NOT NULL DEFAULT 0,
          deduction REAL NOT NULL DEFAULT 0,
          updatedAt TEXT NOT NULL,
          PRIMARY KEY(employeeId, monthKey),
          FOREIGN KEY(employeeId) REFERENCES employees(id) ON DELETE CASCADE
        )
      ''');
    }
    if (oldVersion < 6) {
      await _ensureAttendanceSourceLeaveColumn(db);
      await _ensureAuthSecurityColumns(db);
    }
    await _createIndexes(db);
    await _seedSettings(db, overwrite: false);
  }

  Future<void> _ensureSchema(Database db) async {
    // Defensive schema guard for partially migrated/legacy installs; no data deletion.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS employees (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employeeCode TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        phone TEXT,
        designation TEXT,
        joiningDate TEXT,
        basicSalary REAL NOT NULL DEFAULT 0,
        hourlyRate REAL NOT NULL DEFAULT 0,
        workStart TEXT NOT NULL DEFAULT '09:00',
        workEnd TEXT NOT NULL DEFAULT '18:00',
        breakMinutes INTEGER NOT NULL DEFAULT 60,
        isActive INTEGER NOT NULL DEFAULT 1
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employeeId INTEGER NOT NULL,
        date TEXT NOT NULL,
        checkIn TEXT,
        checkOut TEXT,
        status TEXT NOT NULL,
        workHours REAL NOT NULL DEFAULT 0,
        overtimeHours REAL NOT NULL DEFAULT 0,
        lateMinutes INTEGER NOT NULL DEFAULT 0,
        earlyLeaveMinutes INTEGER NOT NULL DEFAULT 0,
        notes TEXT DEFAULT '',
        manualOvertime INTEGER NOT NULL DEFAULT 0,
        overtimeRateMultiplier REAL,
        sourceLeaveId INTEGER,
        FOREIGN KEY(employeeId) REFERENCES employees(id) ON DELETE CASCADE,
        UNIQUE(employeeId, date)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS leaves (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employeeId INTEGER NOT NULL,
        leaveType TEXT NOT NULL,
        startDate TEXT NOT NULL,
        endDate TEXT NOT NULL,
        reason TEXT,
        status TEXT NOT NULL DEFAULT 'Approved',
        FOREIGN KEY(employeeId) REFERENCES employees(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS auth (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        email TEXT NOT NULL,
        passwordHash TEXT NOT NULL,
        passwordSalt TEXT NOT NULL,
        signedIn INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS salary_adjustments (
        employeeId INTEGER NOT NULL,
        monthKey TEXT NOT NULL,
        allowance REAL NOT NULL DEFAULT 0,
        deduction REAL NOT NULL DEFAULT 0,
        updatedAt TEXT NOT NULL,
        PRIMARY KEY(employeeId, monthKey),
        FOREIGN KEY(employeeId) REFERENCES employees(id) ON DELETE CASCADE
      )
    ''');
    await _ensureAttendanceSourceLeaveColumn(db);
    await _ensureAuthSecurityColumns(db);
    await _createIndexes(db);
    await _seedSettings(db, overwrite: false);
  }

  Future<void> _ensureAttendanceSourceLeaveColumn(Database db) async {
    final cols = await db.rawQuery("PRAGMA table_info(attendance)");
    final has = cols.any((c) => (c['name'] ?? '').toString() == 'sourceLeaveId');
    if (!has) {
      await db.execute('ALTER TABLE attendance ADD COLUMN sourceLeaveId INTEGER');
    }
  }

  Future<void> _ensureAuthSecurityColumns(Database db) async {
    final cols = await db.rawQuery("PRAGMA table_info(auth)");
    final names = cols.map((c) => (c['name'] ?? '').toString()).toSet();
    if (!names.contains('failedAttempts')) {
      await db.execute('ALTER TABLE auth ADD COLUMN failedAttempts INTEGER NOT NULL DEFAULT 0');
    }
    if (!names.contains('lockedUntil')) {
      await db.execute('ALTER TABLE auth ADD COLUMN lockedUntil TEXT');
    }
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute('CREATE INDEX IF NOT EXISTS idx_attendance_date ON attendance(date)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_attendance_employee_date ON attendance(employeeId, date)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_attendance_source_leave ON attendance(sourceLeaveId)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_leaves_employee_dates ON leaves(employeeId, startDate, endDate)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_leaves_status_dates ON leaves(status, startDate, endDate)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_salary_adjustments_month ON salary_adjustments(monthKey)');
  }

  Future<void> _seedSettings(Database db, {required bool overwrite}) async {
    final defaults = AppSettings.defaults().toMap();
    final existing = await db.query('settings', columns: ['key']);
    final existingKeys = existing.map((e) => (e['key'] ?? '').toString()).toSet();
    final batch = db.batch();
    defaults.forEach((key, value) {
      if (overwrite || !existingKeys.contains(key)) {
        batch.insert(
          'settings',
          {'key': key, 'value': value},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
    await batch.commit(noResult: true);
  }

  // Generic helpers
  Future<int> insert(String table, Map<String, dynamic> data, {ConflictAlgorithm? conflictAlgorithm}) async {
    final db = await database;
    return db.insert(table, data, conflictAlgorithm: conflictAlgorithm ?? ConflictAlgorithm.abort);
  }

  Future<int> update(String table, Map<String, dynamic> data, int id) async {
    final db = await database;
    return db.update(table, data, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> delete(String table, int id) async {
    final db = await database;
    return db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> query(String table,
      {String? where, List<Object?>? whereArgs, String? orderBy, int? limit}) async {
    final db = await database;
    return db.query(table, where: where, whereArgs: whereArgs, orderBy: orderBy, limit: limit);
  }

  Future<List<Map<String, dynamic>>> rawQuery(String sql, [List<Object?>? args]) async {
    final db = await database;
    return db.rawQuery(sql, args);
  }

  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) async {
    final db = await database;
    return db.transaction<T>(action);
  }

  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }

  Future<String> backupTo(String targetPath) async {
    final sourcePath = await databasePath;
    await close();
    try {
      final src = File(sourcePath);
      if (!await src.exists()) {
        throw Exception('Database file not found.');
      }
      final target = File(targetPath);
      await target.parent.create(recursive: true);
      await src.copy(target.path);
      // Also copy WAL/SHM if present for completeness.
      final wal = File('$sourcePath-wal');
      final shm = File('$sourcePath-shm');
      if (await wal.exists()) await wal.copy('$targetPath-wal');
      if (await shm.exists()) await shm.copy('$targetPath-shm');
      return target.path;
    } finally {
      await database; // reopen
    }
  }

  Future<void> restoreFrom(String sourceBackupPath) async {
    final dbPath = await databasePath;
    final backup = File(sourceBackupPath);
    if (!await backup.exists()) {
      throw Exception('Backup file not found.');
    }
    await close();
    final target = File(dbPath);
    await target.parent.create(recursive: true);
    await backup.copy(dbPath);

    final backupWal = File('$sourceBackupPath-wal');
    final backupShm = File('$sourceBackupPath-shm');
    final wal = File('$dbPath-wal');
    final shm = File('$dbPath-shm');
    if (await backupWal.exists()) {
      await backupWal.copy(wal.path);
    } else if (await wal.exists()) {
      await wal.delete();
    }
    if (await backupShm.exists()) {
      await backupShm.copy(shm.path);
    } else if (await shm.exists()) {
      await shm.delete();
    }

    await database; // reopen and ensure schema
  }
}
