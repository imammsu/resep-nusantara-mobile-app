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

  Future<List<Note>> getNotes(String uid) async {
    final firestore = _firestore;
    if (firestore is! PersonalNotesDataSource) {
      throw RepositoryException('Daftar catatan belum tersedia.');
    }
    try {
      return await (firestore as PersonalNotesDataSource).getNotes(uid);
    } catch (error) {
      throw RepositoryException('Daftar catatan tidak dapat dimuat.', cause: error);
    }
  }

  Future<void> saveNoteEntry(String uid, Note note) async {
    final firestore = _firestore;
    try {
      if (firestore is PersonalNotesDataSource) {
        await (firestore as PersonalNotesDataSource).saveNoteEntry(uid, note);
      } else {
        await firestore.saveNote(uid, note.key, note.text);
      }
    } catch (error) {
      throw RepositoryException('Catatan gagal disimpan.', cause: error);
    }
  }

  Future<void> deleteNote(String uid, String key) async {
    final firestore = _firestore;
    if (firestore is! PersonalNotesDataSource) {
      throw RepositoryException('Catatan belum dapat dihapus.');
    }
    try {
      await (firestore as PersonalNotesDataSource).deleteNote(uid, key);
    } catch (error) {
      throw RepositoryException('Catatan gagal dihapus.', cause: error);
    }
  }
}
