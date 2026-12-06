class Validators {
  static String? notEmpty(String? v, [String field = 'Kolom ini']) =>
      (v == null || v.trim().isEmpty) ? '$field wajib diisi' : null;

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());
    return ok ? null : 'Format email tidak valid';
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Kata sandi wajib diisi';
    return v.length < 6 ? 'Minimal 6 karakter' : null;
  }

  static String? Function(String?) confirmPassword(String Function() original) {
    return (String? v) {
      if (v == null || v.isEmpty) return 'Konfirmasi kata sandi wajib diisi';
      return v == original() ? null : 'Konfirmasi kata sandi tidak sama';
    };
  }

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'Nomor telepon wajib diisi';
    return RegExp(r'^[0-9]{9,14}$').hasMatch(v.trim())
        ? null
        : 'Nomor telepon 9-14 digit angka';
  }
}
