import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_profile.dart';

/// Lapisan Firebase Auth + profil di Firestore (koleksi `pengguna`).
/// Hanya boleh dipanggil oleh Provider/Repository, bukan oleh UI.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> register({
    required String email,
    required String password,
    required String nama,
    required String telepon,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await _firestore.collection('pengguna').doc(cred.user!.uid).set({
      'nama': nama,
      'telepon': telepon,
      'email': email,
      'photoUrl': null,
      'provider': 'password',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> login(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> logout() => _auth.signOut();

  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<UserProfile?> getProfile(String uid) async {
    final snapshot = await _firestore.collection('pengguna').doc(uid).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return UserProfile.fromMap(<String, dynamic>{...data, 'uid': uid});
  }

  Future<void> updateProfile({
    required String uid,
    required String nama,
    required String telepon,
  }) {
    return _firestore.collection('pengguna').doc(uid).set(<String, dynamic>{
      'nama': nama,
      'telepon': telepon,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<Map<String, dynamic>?> profileStream(String uid) => _firestore
      .collection('pengguna')
      .doc(uid)
      .snapshots()
      .map((s) => s.data());
}
