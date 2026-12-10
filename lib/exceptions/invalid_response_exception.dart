import 'api_exception.dart';

class InvalidResponseException extends ApiException {
  const InvalidResponseException([
    super.message = 'Respons API tidak sesuai format.',
  ]);
}
