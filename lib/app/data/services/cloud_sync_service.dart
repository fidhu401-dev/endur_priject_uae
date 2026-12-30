import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import 'firebase_auth_service.dart';

class CloudSyncService {
  CloudSyncService._();
  static final CloudSyncService instance = CloudSyncService._();

  FirebaseFirestore? _firestore;
  FirebaseStorage? _storage;

  bool get isAvailable {
    if (!FirebaseAuthService.instance.isAvailable) return false;
    try {
      _firestore ??= FirebaseFirestore.instance;
      _storage ??= FirebaseStorage.instance;
      return true;
    } catch (_) {
      return false;
    }
  }

  String? get _uid => FirebaseAuthService.instance.currentUser?.uid;
  bool get isSignedIn => _uid != null;

  DocumentReference<Map<String, dynamic>>? get _userDoc {
    if (!isAvailable) return null;
    final uid = _uid;
    if (uid == null) return null;
    return _firestore!.collection('users').doc(uid);
  }

  Future<void> ensureUserProfile({String? email}) async {
    final doc = _userDoc;
    if (doc == null) return;
    await doc.set({
      'email': email ?? FirebaseAuthService.instance.currentUser?.email,
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> backupSettings(Map<String, dynamic> settings) async {
    final doc = _userDoc;
    if (doc == null) throw StateError('Not signed in');
    await doc.collection('app').doc('settings').set({
      ...settings,
      'syncedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Map<String, dynamic>?> fetchSettings() async {
    final doc = _userDoc;
    if (doc == null) return null;
    final snap = await doc.collection('app').doc('settings').get();
    return snap.data();
  }

  Future<void> uploadDatabaseBackup(String localPath, String fileName) async {
    final uid = _uid;
    if (uid == null) throw StateError('Not signed in');
    if (!isAvailable || kIsWeb) {
      throw UnsupportedError('File upload not supported on this platform');
    }
    final ref = _storage!.ref().child('users/$uid/backups/$fileName');
    await ref.putFile(File(localPath));
  }

  Future<List<String>> listCloudBackups() async {
    final uid = _uid;
    if (uid == null || !isAvailable) return [];
    final result = await _storage!.ref().child('users/$uid/backups').listAll();
    final names = result.items.map((e) => e.name).toList()..sort((a, b) => b.compareTo(a));
    return names;
  }
}
