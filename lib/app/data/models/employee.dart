class Employee {
  final int? id;
  final String employeeCode;
  final String name;
  final String phone;
  final String designation;
  final String joiningDate; // yyyy-MM-dd
  final double basicSalary;
  final double hourlyRate;
  final String workStart; // HH:mm
  final String workEnd; // HH:mm
  final int breakMinutes;
  final bool isActive;

  const Employee({
    this.id,
    required this.employeeCode,
    required this.name,
    required this.phone,
    required this.designation,
    required this.joiningDate,
    required this.basicSalary,
    required this.hourlyRate,
    required this.workStart,
    required this.workEnd,
    required this.breakMinutes,
    this.isActive = true,
  });

  Employee copyWith({
    int? id,
    String? employeeCode,
    String? name,
    String? phone,
    String? designation,
    String? joiningDate,
    double? basicSalary,
    double? hourlyRate,
    String? workStart,
    String? workEnd,
    int? breakMinutes,
    bool? isActive,
  }) {
    return Employee(
      id: id ?? this.id,
      employeeCode: employeeCode ?? this.employeeCode,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      designation: designation ?? this.designation,
      joiningDate: joiningDate ?? this.joiningDate,
      basicSalary: basicSalary ?? this.basicSalary,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      workStart: workStart ?? this.workStart,
      workEnd: workEnd ?? this.workEnd,
      breakMinutes: breakMinutes ?? this.breakMinutes,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'employeeCode': employeeCode,
      'name': name,
      'phone': phone,
      'designation': designation,
      'joiningDate': joiningDate,
      'basicSalary': basicSalary,
      'hourlyRate': hourlyRate,
      'workStart': workStart,
      'workEnd': workEnd,
      'breakMinutes': breakMinutes,
      'isActive': isActive ? 1 : 0,
    };
  }

  factory Employee.fromMap(Map<String, dynamic> map) {
    return Employee(
      id: map['id'] as int?,
      employeeCode: map['employeeCode'] as String? ?? '',
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      designation: map['designation'] as String? ?? '',
      joiningDate: map['joiningDate'] as String? ?? '',
      basicSalary: (map['basicSalary'] as num?)?.toDouble() ?? 0,
      hourlyRate: (map['hourlyRate'] as num?)?.toDouble() ?? 0,
      workStart: map['workStart'] as String? ?? '09:00',
      workEnd: map['workEnd'] as String? ?? '18:00',
      breakMinutes: (map['breakMinutes'] as num?)?.toInt() ?? 60,
      isActive: (map['isActive'] as num?)?.toInt() == 1,
    );
  }
}
