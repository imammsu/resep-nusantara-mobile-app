import 'package:cloud_firestore/cloud_firestore.dart';

String firestoreErrorMessage(Object error) {
  if (error is FirebaseException && error.message != null) {
    return error.message!;
  }
  if (error is ArgumentError && error.message != null) {
    return error.message.toString();
  }
  return 'Terjadi kesalahan saat mengakses Firestore.';
}
