import 'api_exception.dart';

class NotFoundException extends ApiException {
  const NotFoundException([
    super.message = 'Data resep tidak ditemukan.',
  ]) : super(statusCode: 404);
}
