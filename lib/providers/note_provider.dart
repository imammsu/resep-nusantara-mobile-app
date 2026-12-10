import 'package:flutter/foundation.dart';

import '../models/note.dart';
import '../repositories/note_repository.dart';
import '../utils/firestore_error_message.dart';

class NoteProvider extends ChangeNotifier {
  NoteProvider(this._repository);

  final NoteRepository _repository;

  String? _uid;
  final Map<String, Note?> _notes = <String, Note?>{};
  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void setUid(String? uid) {
    if (_uid == uid) return;
    _uid = uid;
    _notes.clear();
    _errorMessage = null;
    notifyListeners();
  }

  Future<Note?> getNote(String key) async {
    final uid = _uid;
    if (uid == null) {
      _setError('Anda belum masuk ke akun.');
      return null;
    }
    if (_notes.containsKey(key)) return _notes[key];

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final note = await _repository.getNote(uid, key);
      _notes[key] = note;
      return note;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveNote(String key, String text) async {
    final uid = _uid;
    if (uid == null) return _fail('Anda belum masuk ke akun.');

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.saveNote(uid, key, text);
      _notes[key] = Note(key: key, text: text, updatedAt: DateTime.now());
      return true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool _fail(String message) {
    _setError(message);
    return false;
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }
}
