import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

const dataReadTimeout = Duration(seconds: 12);

String dataErrorMessage(Object error) {
  if (error is TimeoutException)
    return 'The request took too long. Check your connection and try again.';
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'Access denied by Firebase security rules. Please contact support.';
      case 'unauthenticated':
        return 'Your session has expired. Please sign in again.';
      case 'unavailable':
        return 'Could not connect to Firebase. Check your connection and retry.';
      case 'failed-precondition':
        return 'This data needs a Firebase configuration update. Please contact support.';
    }
  }
  return 'Could not load this information. Please try again.';
}

class SafeChangeNotifier extends ChangeNotifier {
  bool _disposed = false;
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Reuse recent reads and share in-flight requests between screens.
class ReadCache {
  Future<void>? _pending;
  String? _pendingScope;
  String? _scope;
  DateTime? _loadedAt;
  bool isFresh([String scope = '']) =>
      _scope == scope &&
      _loadedAt != null &&
      DateTime.now().difference(_loadedAt!) < const Duration(minutes: 1);

  void invalidate() {
    _scope = null;
    _loadedAt = null;
  }

  Future<void> run(Future<void> Function() fetch,
      {String scope = '', required bool Function() succeeded}) {
    final active = _pending;
    if (active != null) {
      if (_pendingScope == scope) return active;
      return active.then((_) => run(fetch, scope: scope, succeeded: succeeded));
    }
    _pendingScope = scope;
    return _pending = Future<void>.sync(fetch).then((_) {
      if (succeeded()) {
        _scope = scope;
        _loadedAt = DateTime.now();
      }
    }).whenComplete(() {
      _pending = null;
      _pendingScope = null;
    });
  }
}
