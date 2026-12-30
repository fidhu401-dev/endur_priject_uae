class AttendanceRecord {
  final int? id;
  final int employeeId;
  final String date; // yyyy-MM-dd
  final String? checkIn; // HH:mm
  final String? checkOut; // HH:mm
  final String status; // Present, Half Day, Absent, Leave
  final double workHours;
  final double overtimeHours;
  final int lateMinutes;
  final int earlyLeaveMinutes;
  final String notes;
  final bool manualOvertime;
  final double? overtimeRateMultiplier; // null = use default
  final int? sourceLeaveId; // leave that generated/synced this attendance (if any)

  const AttendanceRecord({
    this.id,
    required this.employeeId,
    required this.date,
    this.checkIn,
    this.checkOut,
    required this.status,
    required this.workHours,
    required this.overtimeHours,
    required this.lateMinutes,
    required this.earlyLeaveMinutes,
    this.notes = '',
    this.manualOvertime = false,
    this.overtimeRateMultiplier,
    this.sourceLeaveId,
  });

  AttendanceRecord copyWith({
    int? id,
    int? employeeId,
    String? date,
    String? checkIn,
    String? checkOut,
    String? status,
    double? workHours,
    double? overtimeHours,
    int? lateMinutes,
    int? earlyLeaveMinutes,
    String? notes,
    bool? manualOvertime,
    double? overtimeRateMultiplier,
    int? sourceLeaveId,
    bool clearCheckIn = false,
    bool clearCheckOut = false,
    bool clearMultiplier = false,
    bool clearSourceLeaveId = false,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      date: date ?? this.date,
      checkIn: clearCheckIn ? null : (checkIn ?? this.checkIn),
      checkOut: clearCheckOut ? null : (checkOut ?? this.checkOut),
      status: status ?? this.status,
      workHours: workHours ?? this.workHours,
      overtimeHours: overtimeHours ?? this.overtimeHours,
      lateMinutes: lateMinutes ?? this.lateMinutes,
      earlyLeaveMinutes: earlyLeaveMinutes ?? this.earlyLeaveMinutes,
      notes: notes ?? this.notes,
      manualOvertime: manualOvertime ?? this.manualOvertime,
      overtimeRateMultiplier: clearMultiplier
          ? null
          : (overtimeRateMultiplier ?? this.overtimeRateMultiplier),
      sourceLeaveId:
          clearSourceLeaveId ? null : (sourceLeaveId ?? this.sourceLeaveId),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'employeeId': employeeId,
      'date': date,
      'checkIn': checkIn,
      'checkOut': checkOut,
      'status': status,
      'workHours': workHours,
      'overtimeHours': overtimeHours,
      'lateMinutes': lateMinutes,
      'earlyLeaveMinutes': earlyLeaveMinutes,
      'notes': notes,
      'manualOvertime': manualOvertime ? 1 : 0,
      'overtimeRateMultiplier': overtimeRateMultiplier,
      'sourceLeaveId': sourceLeaveId,
    };
  }

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) {
    return AttendanceRecord(
      id: map['id'] as int?,
      employeeId: (map['employeeId'] as num).toInt(),
      date: map['date'] as String? ?? '',
      checkIn: map['checkIn'] as String?,
      checkOut: map['checkOut'] as String?,
      status: map['status'] as String? ?? 'Absent',
      workHours: (map['workHours'] as num?)?.toDouble() ?? 0,
      overtimeHours: (map['overtimeHours'] as num?)?.toDouble() ?? 0,
      lateMinutes: (map['lateMinutes'] as num?)?.toInt() ?? 0,
      earlyLeaveMinutes: (map['earlyLeaveMinutes'] as num?)?.toInt() ?? 0,
      notes: map['notes'] as String? ?? '',
      manualOvertime: (map['manualOvertime'] as num?)?.toInt() == 1,
      overtimeRateMultiplier: (map['overtimeRateMultiplier'] as num?)?.toDouble(),
      sourceLeaveId: (map['sourceLeaveId'] as num?)?.toInt(),
    );
  }
}
