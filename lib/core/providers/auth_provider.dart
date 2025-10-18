import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';

class AuthProvider extends ChangeNotifier {
  User? _user;
  UserModel? _userModel;
  bool _isInitialized = false;
  bool _isLoading = false;
  String? _error;

  User? get user => _user;
  UserModel? get userModel => _userModel;
  User? get currentUser => _user;
  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;
  // Fallback admin emails in case Firestore role is missing/incorrect
  static const Set<String> _fallbackAdminEmails = {
    'admin@demo.com',
  };

  bool get isAdmin {
    final email = _user?.email?.toLowerCase();
    final hasAdminEmail = email != null && _fallbackAdminEmails.contains(email);
    return (_userModel?.role == 'admin') || hasAdminEmail;
  }
  String? get error => _error;

  void clearError() {
    _error = null;
    notifyListeners();
  }

  AuthProvider() {
    _initialize();
  }

  String _getErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No user found for that email.';
      case 'wrong-password':
        return 'Wrong password provided.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'too-many-requests':
        return 'Too many failed login attempts. Please try again later.';
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'weak-password':
        return 'The password provided is too weak.';
      case 'email-already-in-use':
        return 'The account already exists for that email.';
      case 'operation-not-allowed':
        return 'Email/password accounts are not enabled.';
      case 'requires-recent-login':
        return 'Please log out and log back in before changing your password.';
      default:
        return e.message ?? 'An error occurred.';
    }
  }

  Future<void> _initialize() async {
    try {
      _isLoading = true;
      notifyListeners();

      // Listen to auth state changes
      FirebaseService.auth.authStateChanges().listen(_onAuthStateChanged);

      // Set initial user if already logged in - but don't wait for user model loading
      _user = FirebaseService.auth.currentUser;

      // Set as initialized immediately - don't wait for Firestore operations
      _isInitialized = true;
      _isLoading = false;
      notifyListeners();

      // Load user model in background (non-blocking)
      if (_user != null) {
        _loadUserModel().catchError((e) {
          print('Background user model loading error: $e');
        });
      }
    } catch (e) {
      print('Auth initialization error: $e');
      _isInitialized = true;
      _isLoading = false;
      notifyListeners();
    }
  }

  void _onAuthStateChanged(User? user) async {
    _user = user;
    if (user != null) {
      await _loadUserModel();
    } else {
      _userModel = null;
    }
    notifyListeners();
  }

  Future<void> _loadUserModel() async {
    if (_user == null) return;

    try {
      // Add timeout to prevent hanging
      final doc = await FirebaseService.usersCollection
          .doc(_user!.uid)
          .get()
          .timeout(const Duration(seconds: 10));

      if (doc.exists) {
        _userModel = UserModel.fromFirestore(doc);
      } else {
        // Create user document if it doesn't exist
        _userModel = UserModel(
          uid: _user!.uid,
          name: _user!.displayName ?? '',
          email: _user!.email ?? '',
          role: 'user',
          createdAt: DateTime.now(),
        );

        // Add timeout to set operation too
        await FirebaseService.usersCollection
            .doc(_user!.uid)
            .set(_userModel!.toMap())
            .timeout(const Duration(seconds: 10));
      }
      notifyListeners(); // Notify listeners after user model is loaded
    } catch (e) {
      print('Error loading user model: $e');
      // Create a basic user model if Firestore fails
      _userModel = UserModel(
        uid: _user!.uid,
        name: _user!.displayName ?? '',
        email: _user!.email ?? '',
        role: 'user',
        createdAt: DateTime.now(),
      );
      notifyListeners();
    }
  }

  Future<String?> signIn(String email, String password) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final credential = await FirebaseService.auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      _user = credential.user;
      if (_user != null) {
        await _loadUserModel();
      }

      _isLoading = false;
      notifyListeners();
      return null; // Success
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();

      switch (e.code) {
        case 'user-not-found':
          return 'No user found for that email.';
        case 'wrong-password':
          return 'Wrong password provided.';
        case 'invalid-email':
          return 'The email address is not valid.';
        case 'user-disabled':
          return 'This user account has been disabled.';
        case 'too-many-requests':
          return 'Too many failed login attempts. Please try again later.';
        case 'invalid-credential':
          return 'Invalid email or password.';
        default:
          return 'An error occurred during sign in: ${e.message}';
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'An unexpected error occurred: $e';
    }
  }

  Future<String?> signUp(String name, String email, String password,
      {bool isAdmin = false}) async {
    try {
      _isLoading = true;
      notifyListeners();

      final credential =
          await FirebaseService.auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      _user = credential.user;
      if (_user != null) {
        // Update display name
        await _user!.updateDisplayName(name);

        // Create user document
        _userModel = UserModel(
          uid: _user!.uid,
          name: name,
          email: email,
          role: isAdmin ? 'admin' : 'user',
          createdAt: DateTime.now(),
        );

        await FirebaseService.usersCollection
            .doc(_user!.uid)
            .set(_userModel!.toMap());
      }

      _isLoading = false;
      notifyListeners();
      return null; // Success
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();

      switch (e.code) {
        case 'weak-password':
          return 'The password provided is too weak.';
        case 'email-already-in-use':
          return 'The account already exists for that email.';
        case 'invalid-email':
          return 'The email address is not valid.';
        case 'operation-not-allowed':
          return 'Email/password accounts are not enabled.';
        default:
          return 'An error occurred during sign up: ${e.message}';
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'An unexpected error occurred: $e';
    }
  }

  Future<void> signOut() async {
    try {
      await FirebaseService.auth.signOut();
      _user = null;
      _userModel = null;
      notifyListeners();
    } catch (e) {
      print('Error signing out: $e');
    }
  }

  Future<void> logout() async {
    await signOut(); // Added for compatibility
  }

  Future<String?> updateEmail(String newEmail) async {
    if (_user == null) return 'User not logged in';

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _user!.verifyBeforeUpdateEmail(newEmail);

      // Update Firestore document
      await FirebaseService.usersCollection.doc(_user!.uid).update({
        'email': newEmail,
      });

      // Update local user model
      if (_userModel != null) {
        _userModel = _userModel!.copyWith(email: newEmail);
      }

      _isLoading = false;
      notifyListeners();
      return null; // Success
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _error = _getErrorMessage(e);
      notifyListeners();
      return _error;
    } catch (e) {
      _isLoading = false;
      _error = 'An unexpected error occurred: $e';
      notifyListeners();
      return _error;
    }
  }

  Future<String?> updatePassword(
      String currentPassword, String newPassword) async {
    if (_user == null) return 'User not logged in';

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Re-authenticate user with current password
      final credential = EmailAuthProvider.credential(
        email: _user!.email!,
        password: currentPassword,
      );
      await _user!.reauthenticateWithCredential(credential);

      // Update password
      await _user!.updatePassword(newPassword);

      _isLoading = false;
      notifyListeners();
      return null; // Success
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      _error = _getErrorMessage(e);
      notifyListeners();
      return _error;
    } catch (e) {
      _isLoading = false;
      _error = 'An unexpected error occurred: $e';
      notifyListeners();
      return _error;
    }
  }

  Future<String?> resetPassword(String email) async {
    try {
      await FirebaseService.auth.sendPasswordResetEmail(email: email);
      return null; // Success
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          return 'No user found for that email address.';
        case 'invalid-email':
          return 'The email address is not valid.';
        default:
          return 'An error occurred: ${e.message}';
      }
    } catch (e) {
      return 'An unexpected error occurred: $e';
    }
  }

  Future<String?> updateProfile({String? name, String? email}) async {
    if (_user == null || _userModel == null) return 'User not logged in';

    try {
      _isLoading = true;
      notifyListeners();

      // Update Firebase Auth profile
      if (name != null && name != _user!.displayName) {
        await _user!.updateDisplayName(name);
      }

      if (email != null && email != _user!.email) {
        await _user!.verifyBeforeUpdateEmail(email);
      }

      // Update Firestore document
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (email != null) updates['email'] = email;

      if (updates.isNotEmpty) {
        await FirebaseService.usersCollection.doc(_user!.uid).update(updates);

        // Update local user model
        _userModel = _userModel!.copyWith(
          name: name,
          email: email,
        );
      }

      _isLoading = false;
      notifyListeners();
      return null; // Success
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Error updating profile: $e';
    }
  }

  Future<String?> changePassword(
      String currentPassword, String newPassword) async {
    if (_user == null) return 'User not logged in';

    try {
      _isLoading = true;
      notifyListeners();

      // Re-authenticate user
      final credential = EmailAuthProvider.credential(
        email: _user!.email!,
        password: currentPassword,
      );
      await _user!.reauthenticateWithCredential(credential);

      // Update password
      await _user!.updatePassword(newPassword);

      _isLoading = false;
      notifyListeners();
      return null; // Success
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();

      switch (e.code) {
        case 'wrong-password':
          return 'Current password is incorrect.';
        case 'weak-password':
          return 'The new password is too weak.';
        case 'requires-recent-login':
          return 'Please log out and log back in before changing your password.';
        default:
          return 'An error occurred: ${e.message}';
      }
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'An unexpected error occurred: $e';
    }
  }

  Future<void> deleteAccount() async {
    if (_user == null) return;

    try {
      _isLoading = true;
      notifyListeners();

      // Delete user document from Firestore
      await FirebaseService.usersCollection.doc(_user!.uid).delete();

      // Delete user from Firebase Auth
      await _user!.delete();

      _user = null;
      _userModel = null;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      print('Error deleting account: $e');
      rethrow;
    }
  }
}
