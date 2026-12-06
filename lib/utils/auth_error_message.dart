/// Menerjemahkan kode galat FirebaseAuthException ke bahasa Indonesia.
String authErrorMessage(String code) {
  switch (code) {
    case 'invalid-email':
      return 'Format email tidak valid.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'Email atau kata sandi salah.';
    case 'email-already-in-use':
      return 'Email sudah terdaftar.';
    case 'weak-password':
      return 'Kata sandi terlalu lemah (minimal 6 karakter).';
    case 'network-request-failed':
      return 'Tidak ada koneksi internet.';
    case 'too-many-requests':
      return 'Terlalu banyak percobaan. Coba lagi nanti.';
    case 'user-disabled':
      return 'Akun ini dinonaktifkan.';
    case 'operation-not-allowed':
      return 'Metode login belum diaktifkan di Firebase Console.';
    default:
      return 'Terjadi kesalahan ($code). Coba lagi.';
  }
}
