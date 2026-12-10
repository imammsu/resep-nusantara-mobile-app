import 'api_exception.dart';

class NetworkException extends ApiException {
  const NetworkException([super.message = 'Tidak ada koneksi internet.']);
}

class ApiTimeoutException extends ApiException {
  const ApiTimeoutException([
    super.message = 'Koneksi ke server terlalu lama. Coba lagi.',
  ]);
}
