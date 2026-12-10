import '../exceptions/repository_exception.dart';
import '../models/note.dart';
import '../services/firestore_service.dart';
import 'data_sources.dart';

class NoteRepository {
  NoteRepository({CommunityDataSource? firestore})
    : _firestore = firestore ?? FirestoreService();

  final CommunityDataSource _firestore;

  Future<Note?> getNote(String uid, String key) async {
    try {
      return await _firestore.getNote(uid, key);
    } catch (error) {
      throw RepositoryException('Catatan tidak dapat dimuat.', cause: error);
    }
  }

  Future<void> saveNote(String uid, String key, String text) async {
    try {
      await _firestore.saveNote(uid, key, text);
    } catch (error) {
      throw RepositoryException('Catatan gagal disimpan.', cause: error);
    }
  }
}
