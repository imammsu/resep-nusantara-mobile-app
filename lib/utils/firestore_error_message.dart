import 'package:cloud_firestore/cloud_firestore.dart';

import '../exceptions/repository_exception.dart';

String firestoreErrorMessage(Object error) {
  if (error is RepositoryException) return error.message;
  if (error is FirebaseException && error.message != null) {
    return error.message!;
  }
  if (error is ArgumentError && error.message != null) {
    return error.message.toString();
  }
  return 'Terjadi kesalahan saat mengakses Firestore.';
}
