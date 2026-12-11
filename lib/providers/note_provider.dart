import 'package:flutter/foundation.dart';

import '../models/note.dart';
import '../repositories/note_repository.dart';
import '../utils/firestore_error_message.dart';

class NoteProvider extends ChangeNotifier {
  NoteProvider(this._repository);

  final NoteRepository _repository;

  String? _uid;
  final Map<String, Note?> _notes = <String, Note?>{};
  bool _allNotesLoaded = false;
  bool _isLoading = false;
  bool _isLoadingNotes = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get cachedNoteCount => _notes.values
      .whereType<Note>()
      .where((note) => note.text.trim().isNotEmpty)
      .length;
  List<Note> get notes {
    final sorted = _notes.values
        .whereType<Note>()
        .where((note) => note.text.trim().isNotEmpty)
        .toList()
      ..sort(
        (a, b) => (b.updatedAt ?? DateTime(0)).compareTo(
          a.updatedAt ?? DateTime(0),
        ),
      );
    return List<Note>.unmodifiable(sorted);
  }

  void setUid(String? uid) {
    if (_uid == uid) return;
    _uid = uid;
    _notes.clear();
    _allNotesLoaded = false;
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

  Future<List<Note>> loadNotes({bool forceRefresh = false}) async {
    final uid = _uid;
    if (uid == null) {
      _setError('Anda belum masuk ke akun.');
      return const <Note>[];
    }
    if (_allNotesLoaded && !forceRefresh) return notes;
    if (_isLoadingNotes) return notes;

    _isLoadingNotes = true;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final loadedNotes = await _repository.getNotes(uid);
      _notes
        ..clear()
        ..addEntries(loadedNotes.map((note) => MapEntry(note.key, note)));
      _allNotesLoaded = true;
      return notes;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
      return const <Note>[];
    } finally {
      _isLoadingNotes = false;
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
      final existing = _notes[key];
      _notes[key] = Note(
        key: key,
        text: text,
        title: existing?.title,
        kind: existing?.kind,
        recipeKey: existing?.recipeKey,
        recipeName: existing?.recipeName,
        labels: existing?.labels ?? const <String>[],
        updatedAt: DateTime.now(),
      );
      return true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveNoteEntry(Note note) async {
    final uid = _uid;
    if (uid == null) return _fail('Anda belum masuk ke akun.');

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.saveNoteEntry(uid, note);
      _notes[note.key] = Note(
        key: note.key,
        text: note.text,
        title: note.title,
        kind: note.kind,
        recipeKey: note.recipeKey,
        recipeName: note.recipeName,
        labels: note.labels,
        updatedAt: DateTime.now(),
      );
      return true;
    } catch (error) {
      _errorMessage = firestoreErrorMessage(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteNote(String key) async {
    final uid = _uid;
    if (uid == null) return _fail('Anda belum masuk ke akun.');

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.deleteNote(uid, key);
      _notes.remove(key);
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
