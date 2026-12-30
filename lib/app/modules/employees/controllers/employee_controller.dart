import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../data/models/employee.dart';
import '../../../data/services/repositories.dart';

class EmployeeController extends GetxController {
  final EmployeeService _service = EmployeeService();
  final RxList<Employee> employees = <Employee>[].obs;
  final RxBool isLoading = false.obs;
  final RxString search = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadEmployees();
  }

  Future<void> loadEmployees() async {
    isLoading.value = true;
    try {
      employees.assignAll(await _service.getAll());
    } finally {
      isLoading.value = false;
    }
  }

  List<Employee> get filtered {
    final q = search.value.trim().toLowerCase();
    if (q.isEmpty) return employees;
    return employees.where((e) {
      return e.name.toLowerCase().contains(q) ||
          e.employeeCode.toLowerCase().contains(q) ||
          e.designation.toLowerCase().contains(q) ||
          e.phone.toLowerCase().contains(q);
    }).toList();
  }

  Employee? byId(int id) => employees.firstWhereOrNull((e) => e.id == id);

  Future<String> nextCode() => _service.nextEmployeeCode();

  Future<void> saveEmployee(Employee employee) async {
    if (employee.id == null) {
      await _service.insert(employee);
      Get.snackbar('Employee added', '${employee.name} was added successfully.',
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    } else {
      await _service.update(employee);
      Get.snackbar('Employee updated', '${employee.name} was updated successfully.',
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    }
    await loadEmployees();
  }

  Future<void> deleteEmployee(Employee employee) async {
    if (employee.id == null) return;
    await _service.delete(employee.id!);
    await loadEmployees();
    Get.snackbar('Employee deleted', '${employee.name} was removed.',
        snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
  }
}
