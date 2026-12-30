class LeaveRecord {
  final int? id;
  final int employeeId;
  final String leaveType;
  final String startDate; // yyyy-MM-dd
  final String endDate; // yyyy-MM-dd
  final String reason;
  final String status; // Approved, Pending, Rejected

  const LeaveRecord({
    this.id,
    required this.employeeId,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.reason,
    this.status = 'Approved',
  });

  LeaveRecord copyWith({
    int? id,
    int? employeeId,
    String? leaveType,
    String? startDate,
    String? endDate,
    String? reason,
    String? status,
  }) {
    return LeaveRecord(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      leaveType: leaveType ?? this.leaveType,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      reason: reason ?? this.reason,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'employeeId': employeeId,
      'leaveType': leaveType,
      'startDate': startDate,
      'endDate': endDate,
      'reason': reason,
      'status': status,
    };
  }

  factory LeaveRecord.fromMap(Map<String, dynamic> map) {
    return LeaveRecord(
      id: map['id'] as int?,
      employeeId: (map['employeeId'] as num).toInt(),
      leaveType: map['leaveType'] as String? ?? 'Annual',
      startDate: map['startDate'] as String? ?? '',
      endDate: map['endDate'] as String? ?? '',
      reason: map['reason'] as String? ?? '',
      status: map['status'] as String? ?? 'Approved',
    );
  }
}
