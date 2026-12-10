import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../utils/auth_error_message.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service) {
    _sub = _service.authStateChanges.listen(_handleAuthChanged);
  }

  final AuthService _service;
  late final StreamSubscription<User?> _sub;

  User? _user;
  UserProfile? _profile;
  bool _initialized = false;
  bool _isLoading = false;
  String? _errorMessage;

  User? get user => _user;
  UserProfile? get profile => _profile;
  bool get initialized => _initialized;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<bool> login(String email, String password) =>
      _run(() => _service.login(email, password));

  Future<bool> register({
    required String nama,
    required String telepon,
    required String email,
    required String password,
  }) async {
    final result = await _run(
      () => _service.register(
        email: email,
        password: password,
        nama: nama,
        telepon: telepon,
      ),
    );
    if (result && _service.currentUser != null) {
      _profile = await _service.getProfile(_service.currentUser!.uid);
      notifyListeners();
    }
    return result;
  }

  Future<bool> resetPassword(String email) =>
      _run(() => _service.resetPassword(email));

  Future<bool> updateProfile({
    required String nama,
    required String telepon,
  }) async {
    final uid = _user?.uid;
    if (uid == null) return false;

    final result = await _run(
      () => _service.updateProfile(uid: uid, nama: nama, telepon: telepon),
    );
    if (result) {
      _profile = await _service.getProfile(uid);
      notifyListeners();
    }
    return result;
  }

  Future<void> logout() async {
    await _service.logout();
    _profile = null;
  }

  Stream<Map<String, dynamic>?> profileStream() {
    final uid = _user?.uid;
    if (uid == null) return Stream<Map<String, dynamic>?>.empty();
    return _service.profileStream(uid);
  }

  Future<void> _handleAuthChanged(User? user) async {
    _user = user;
    _profile = null;
    _initialized = false;
    notifyListeners();

    if (user != null) {
      try {
        _profile = await _service.getProfile(user.uid);
      } catch (_) {
        _errorMessage = 'Profil belum dapat dimuat.';
      }
    }

    _initialized = true;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = authErrorMessage(e.code);
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan. Coba lagi.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
