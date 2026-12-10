/// Konfigurasi REST API. Satu-satunya tempat alamat dan sumber API dicatat.
/// API ini tidak memakai API key (catat di README).
class ApiConfig {
  static const String baseUrl = 'https://api-resep-masakan.vercel.app/api/v1';
  static const String scope = 'INDONESIA';
  static const Duration timeout = Duration(seconds: 12);
  static const int pageSize = 100;
  static const String categoriesPath = '/categories';
  static const String recipesPath = '/recipes';

  // Atribusi sumber (ditampilkan di Profil > Tentang dan README).
  static const String sourceName = 'api-resep-masakan';
  static const String sourceUrl =
      'https://github.com/Aldikurniawan19/api-resep-masakan';
}
