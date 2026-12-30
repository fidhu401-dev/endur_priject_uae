class AppSettings {
  final String companyName;
  final String companyEmail;
  final String companyPhone;
  final String companyAddress;
  final String currency;
  final String workStart;
  final String workEnd;
  final int breakMinutes;
  final double standardWorkHours;
  final double overtimeRateNormal;
  final double overtimeRateSpecial;
  final double overtimeRateHoliday;
  final double defaultOvertimeMultiplier;
  final int lateGraceMinutes;
  final List<String> workingDays;
  final String salaryCalcMode; // monthly or hourly

  const AppSettings({
    required this.companyName,
    required this.companyEmail,
    required this.companyPhone,
    required this.companyAddress,
    required this.currency,
    required this.workStart,
    required this.workEnd,
    required this.breakMinutes,
    required this.standardWorkHours,
    required this.overtimeRateNormal,
    required this.overtimeRateSpecial,
    required this.overtimeRateHoliday,
    required this.defaultOvertimeMultiplier,
    required this.lateGraceMinutes,
    required this.workingDays,
    required this.salaryCalcMode,
  });

  factory AppSettings.defaults() {
    return const AppSettings(
      companyName: '',
      companyEmail: '',
      companyPhone: '',
      companyAddress: '',
      currency: 'AED',
      workStart: '09:00',
      workEnd: '18:00',
      breakMinutes: 60,
      standardWorkHours: 8,
      overtimeRateNormal: 1.0,
      overtimeRateSpecial: 1.5,
      overtimeRateHoliday: 2.0,
      defaultOvertimeMultiplier: 1.5,
      lateGraceMinutes: 10,
      workingDays: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'],
      salaryCalcMode: 'monthly',
    );
  }

  AppSettings copyWith({
    String? companyName,
    String? companyEmail,
    String? companyPhone,
    String? companyAddress,
    String? currency,
    String? workStart,
    String? workEnd,
    int? breakMinutes,
    double? standardWorkHours,
    double? overtimeRateNormal,
    double? overtimeRateSpecial,
    double? overtimeRateHoliday,
    double? defaultOvertimeMultiplier,
    int? lateGraceMinutes,
    List<String>? workingDays,
    String? salaryCalcMode,
  }) {
    return AppSettings(
      companyName: companyName ?? this.companyName,
      companyEmail: companyEmail ?? this.companyEmail,
      companyPhone: companyPhone ?? this.companyPhone,
      companyAddress: companyAddress ?? this.companyAddress,
      currency: currency ?? this.currency,
      workStart: workStart ?? this.workStart,
      workEnd: workEnd ?? this.workEnd,
      breakMinutes: breakMinutes ?? this.breakMinutes,
      standardWorkHours: standardWorkHours ?? this.standardWorkHours,
      overtimeRateNormal: overtimeRateNormal ?? this.overtimeRateNormal,
      overtimeRateSpecial: overtimeRateSpecial ?? this.overtimeRateSpecial,
      overtimeRateHoliday: overtimeRateHoliday ?? this.overtimeRateHoliday,
      defaultOvertimeMultiplier:
          defaultOvertimeMultiplier ?? this.defaultOvertimeMultiplier,
      lateGraceMinutes: lateGraceMinutes ?? this.lateGraceMinutes,
      workingDays: workingDays ?? this.workingDays,
      salaryCalcMode: salaryCalcMode ?? this.salaryCalcMode,
    );
  }

  Map<String, String> toMap() {
    return {
      'companyName': companyName,
      'companyEmail': companyEmail,
      'companyPhone': companyPhone,
      'companyAddress': companyAddress,
      'currency': currency,
      'workStart': workStart,
      'workEnd': workEnd,
      'breakMinutes': breakMinutes.toString(),
      'standardWorkHours': standardWorkHours.toString(),
      'overtimeRateNormal': overtimeRateNormal.toString(),
      'overtimeRateSpecial': overtimeRateSpecial.toString(),
      'overtimeRateHoliday': overtimeRateHoliday.toString(),
      'defaultOvertimeMultiplier': defaultOvertimeMultiplier.toString(),
      'lateGraceMinutes': lateGraceMinutes.toString(),
      'workingDays': workingDays.join(','),
      'salaryCalcMode': salaryCalcMode,
    };
  }

  factory AppSettings.fromMap(Map<String, String> map) {
    final d = AppSettings.defaults();
    double pd(String key, double fallback) =>
        double.tryParse(map[key] ?? '') ?? fallback;
    int pi(String key, int fallback) => int.tryParse(map[key] ?? '') ?? fallback;
    final wdRaw = map['workingDays'];
    final wd = (wdRaw == null || wdRaw.trim().isEmpty)
        ? d.workingDays
        : wdRaw.split(',').where((e) => e.trim().isNotEmpty).toList();
    return AppSettings(
      companyName: map['companyName'] ?? d.companyName,
      companyEmail: map['companyEmail'] ?? d.companyEmail,
      companyPhone: map['companyPhone'] ?? d.companyPhone,
      companyAddress: map['companyAddress'] ?? d.companyAddress,
      currency: map['currency'] ?? d.currency,
      workStart: map['workStart'] ?? d.workStart,
      workEnd: map['workEnd'] ?? d.workEnd,
      breakMinutes: pi('breakMinutes', d.breakMinutes),
      standardWorkHours: pd('standardWorkHours', d.standardWorkHours),
      overtimeRateNormal: pd('overtimeRateNormal', d.overtimeRateNormal),
      overtimeRateSpecial: pd('overtimeRateSpecial', d.overtimeRateSpecial),
      overtimeRateHoliday: pd('overtimeRateHoliday', d.overtimeRateHoliday),
      defaultOvertimeMultiplier:
          pd('defaultOvertimeMultiplier', d.defaultOvertimeMultiplier),
      lateGraceMinutes: pi('lateGraceMinutes', d.lateGraceMinutes),
      workingDays: wd,
      salaryCalcMode: map['salaryCalcMode'] ?? d.salaryCalcMode,
    );
  }
}
