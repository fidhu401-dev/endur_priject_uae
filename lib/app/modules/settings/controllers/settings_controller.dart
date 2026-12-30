import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/app_settings.dart';
import '../../../data/services/cloud_sync_service.dart';
import '../../../data/services/database_service.dart';
import '../../../data/services/firebase_auth_service.dart';
import '../../../data/services/repositories.dart';

class SettingsController extends GetxController {
  final SettingsService _service = SettingsService();
  final CloudSyncService _cloud = CloudSyncService.instance;
  final FirebaseAuthService _firebaseAuth = FirebaseAuthService.instance;
  final Rxn<AppSettings> settings = Rxn<AppSettings>();
  final RxBool isLoading = false.obs;
  final RxBool isSaving = false.obs;
  final RxBool isBackingUp = false.obs;
  final RxBool isRestoring = false.obs;
  final RxBool isCloudSyncing = false.obs;
  final RxString lastBackupPath = ''.obs;
  final RxString cloudStatus = ''.obs;

  final companyName = TextEditingController();
  final companyEmail = TextEditingController();
  final companyPhone = TextEditingController();
  final companyAddress = TextEditingController();
  final currency = TextEditingController();
  final workStart = TextEditingController();
  final workEnd = TextEditingController();
  final breakMinutes = TextEditingController();
  final standardWorkHours = TextEditingController();
  final otNormal = TextEditingController();
  final otSpecial = TextEditingController();
  final otHoliday = TextEditingController();
  final defaultOtMultiplier = TextEditingController();
  final lateGrace = TextEditingController();
  final RxList<String> workingDays = <String>[].obs;
  final RxString salaryCalcMode = 'monthly'.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      final s = await _service.getSettings();
      settings.value = s;
      _populate(s);
    } finally {
      isLoading.value = false;
    }
  }

  void _populate(AppSettings s) {
    companyName.text = s.companyName;
    companyEmail.text = s.companyEmail;
    companyPhone.text = s.companyPhone;
    companyAddress.text = s.companyAddress;
    currency.text = s.currency;
    workStart.text = Formatters.displayTime(s.workStart);
    workEnd.text = Formatters.displayTime(s.workEnd);
    breakMinutes.text = s.breakMinutes.toString();
    standardWorkHours.text = s.standardWorkHours.toString();
    otNormal.text = s.overtimeRateNormal.toString();
    otSpecial.text = s.overtimeRateSpecial.toString();
    otHoliday.text = s.overtimeRateHoliday.toString();
    defaultOtMultiplier.text = s.defaultOvertimeMultiplier.toString();
    lateGrace.text = s.lateGraceMinutes.toString();
    workingDays.assignAll(s.workingDays);
    salaryCalcMode.value = s.salaryCalcMode;
  }

  Future<void> pickTime(TextEditingController controller, BuildContext context) async {
    final initial = AppUtils.parseTimeOfDay(controller.text) ?? const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      controller.text = AppUtils.timeOfDayToString(picked);
    }
  }

  void toggleWorkingDay(String day) {
    if (workingDays.contains(day)) {
      workingDays.remove(day);
    } else {
      workingDays.add(day);
    }
  }

  Future<void> save() async {
    isSaving.value = true;
    try {
      final current = settings.value ?? AppSettings.defaults();
      final s = current.copyWith(
        companyName: companyName.text.trim(),
        companyEmail: companyEmail.text.trim(),
        companyPhone: companyPhone.text.trim(),
        companyAddress: companyAddress.text.trim(),
        currency: currency.text.trim().isEmpty ? 'AED' : currency.text.trim(),
        workStart: workStart.text.trim(),
        workEnd: workEnd.text.trim(),
        breakMinutes: int.tryParse(breakMinutes.text.trim()) ?? current.breakMinutes,
        standardWorkHours: double.tryParse(standardWorkHours.text.trim()) ?? current.standardWorkHours,
        overtimeRateNormal: double.tryParse(otNormal.text.trim()) ?? current.overtimeRateNormal,
        overtimeRateSpecial: double.tryParse(otSpecial.text.trim()) ?? current.overtimeRateSpecial,
        overtimeRateHoliday: double.tryParse(otHoliday.text.trim()) ?? current.overtimeRateHoliday,
        defaultOvertimeMultiplier: double.tryParse(defaultOtMultiplier.text.trim()) ?? current.defaultOvertimeMultiplier,
        lateGraceMinutes: int.tryParse(lateGrace.text.trim()) ?? current.lateGraceMinutes,
        workingDays: workingDays.toList(),
        salaryCalcMode: salaryCalcMode.value,
      );
      await _service.saveSettings(s);
      settings.value = s;
      Get.snackbar('Settings saved', 'Configuration updated successfully.',
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> syncSettingsToCloud() async {
    if (!_cloud.isSignedIn) {
      Get.snackbar('Cloud sync', 'Sign in to sync settings to Firebase.',
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
      return;
    }
    isCloudSyncing.value = true;
    try {
      final s = settings.value ?? await _service.getSettings();
      await _cloud.ensureUserProfile(email: _firebaseAuth.currentUser?.email);
      await _cloud.backupSettings(s.toMap());
      cloudStatus.value = 'Settings synced to Cloud Firestore.';
      Get.snackbar('Cloud sync', cloudStatus.value,
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    } catch (e) {
      Get.snackbar('Cloud sync failed', e.toString(),
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    } finally {
      isCloudSyncing.value = false;
    }
  }

  Future<void> pullSettingsFromCloud() async {
    if (!_cloud.isSignedIn) {
      Get.snackbar('Cloud sync', 'Sign in to pull settings from Firebase.',
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
      return;
    }
    isCloudSyncing.value = true;
    try {
      final data = await _cloud.fetchSettings();
      if (data == null) {
        Get.snackbar('Cloud sync', 'No cloud settings found for this account.',
            snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
        return;
      }
      final pulled = AppSettings.fromMap(data.map((key, value) => MapEntry(key, value?.toString() ?? '')));
      await _service.saveSettings(pulled);
      settings.value = pulled;
      _populate(pulled);
      cloudStatus.value = 'Settings pulled from Cloud Firestore.';
      Get.snackbar('Cloud sync', cloudStatus.value,
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    } catch (e) {
      Get.snackbar('Cloud sync failed', e.toString(),
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    } finally {
      isCloudSyncing.value = false;
    }
  }

  Future<void> uploadLatestBackupToCloud() async {
    if (!_cloud.isSignedIn) {
      Get.snackbar('Cloud backup', 'Sign in to upload backups to Firebase Storage.',
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
      return;
    }
    isCloudSyncing.value = true;
    try {
      final path = lastBackupPath.value.isNotEmpty
          ? lastBackupPath.value
          : (await listBackups()).cast<File>().firstOrNull?.path;
      if (path == null || path.isEmpty) {
        Get.snackbar('Cloud backup', 'Create a local backup first.',
            snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
        return;
      }
      final name = p.basename(path);
      await _cloud.uploadDatabaseBackup(path, name);
      cloudStatus.value = 'Backup uploaded to Firebase Storage.';
      Get.snackbar('Cloud backup', cloudStatus.value,
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    } catch (e) {
      Get.snackbar('Cloud backup failed', e.toString(),
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    } finally {
      isCloudSyncing.value = false;
    }
  }

  Future<void> backupDatabase() async {
    isBackingUp.value = true;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final backupDir = Directory(p.join(dir.path, 'worktrack_backups'));
      await backupDir.create(recursive: true);
      final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final target = p.join(backupDir.path, 'worktrack_backup_$stamp.db');
      final saved = await DatabaseService.instance.backupTo(target);
      lastBackupPath.value = saved;
      Get.snackbar('Backup created', 'Saved to $saved',
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16), duration: const Duration(seconds: 6));
    } catch (e) {
      Get.snackbar('Backup failed', e.toString(), snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    } finally {
      isBackingUp.value = false;
    }
  }

  Future<List<FileSystemEntity>> listBackups() async {
    final dir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(dir.path, 'worktrack_backups'));
    if (!await backupDir.exists()) return [];
    final files = backupDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.db'))
        .toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  Future<void> restoreDatabase(String path) async {
    isRestoring.value = true;
    try {
      await DatabaseService.instance.restoreFrom(path);
      await load();
      Get.snackbar('Database restored', 'Backup restored. Please review your data.',
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16), duration: const Duration(seconds: 5));
    } catch (e) {
      Get.snackbar('Restore failed', e.toString(), snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    } finally {
      isRestoring.value = false;
    }
  }

  @override
  void onClose() {
    companyName.dispose();
    companyEmail.dispose();
    companyPhone.dispose();
    companyAddress.dispose();
    currency.dispose();
    workStart.dispose();
    workEnd.dispose();
    breakMinutes.dispose();
    standardWorkHours.dispose();
    otNormal.dispose();
    otSpecial.dispose();
    otHoliday.dispose();
    defaultOtMultiplier.dispose();
    lateGrace.dispose();
    super.onClose();
  }
}
