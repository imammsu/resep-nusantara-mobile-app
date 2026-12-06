import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

/// Lapisan REST API. Versi awal hanya untuk uji koneksi (kategori).
/// TODO (A): daftar resep, detail, parser toleran, model Recipe.
class RecipeApiService {
  RecipeApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<String>> fetchCategoryNames() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/categories');
    try {
      final res = await _client.get(uri).timeout(ApiConfig.timeout);
      if (res.statusCode != 200) {
        throw Exception('Server mengembalikan status ${res.statusCode}.');
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final data = body['data'] as List<dynamic>;
      return data
          .map((e) => (e as Map<String, dynamic>)['name'].toString())
          .toList();
    } on TimeoutException {
      throw Exception('Koneksi ke server terlalu lama. Coba lagi.');
    } on SocketException {
      throw Exception('Tidak ada koneksi internet.');
    }
  }
}
