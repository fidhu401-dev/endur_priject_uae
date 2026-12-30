class SalaryAdjustment {
  final int employeeId;
  final String monthKey; // yyyy-MM
  final double allowance;
  final double deduction;
  final String updatedAt;

  const SalaryAdjustment({
    required this.employeeId,
    required this.monthKey,
    required this.allowance,
    required this.deduction,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'employeeId': employeeId,
        'monthKey': monthKey,
        'allowance': allowance,
        'deduction': deduction,
        'updatedAt': updatedAt,
      };

  factory SalaryAdjustment.fromMap(Map<String, dynamic> map) {
    return SalaryAdjustment(
      employeeId: (map['employeeId'] as num).toInt(),
      monthKey: map['monthKey'] as String? ?? '',
      allowance: (map['allowance'] as num?)?.toDouble() ?? 0,
      deduction: (map['deduction'] as num?)?.toDouble() ?? 0,
      updatedAt: map['updatedAt'] as String? ?? '',
    );
  }
}
