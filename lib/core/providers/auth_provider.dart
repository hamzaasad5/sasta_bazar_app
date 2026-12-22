import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import '../services/data_status.dart';
import '../services/push_notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider extends SafeChangeNotifier {
  StreamSubscription<User?>? _authSubscription;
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
  bool get isAdmin =>
      _userModel?.uid == _user?.uid && _userModel?.role == 'admin';
  String? get error => _error;

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  AuthProvider() {
    retryInitialization();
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

  Future<void>? _startup;
  Future<void> retryInitialization() =>
      _startup ??= _initialize().whenComplete(() => _startup = null);

  Future<void> _initialize() async {
    _isLoading = true;
    _isInitialized = false;
    notifyListeners();
    try {
      _user = FirebaseService.auth.currentUser;
      if (_user != null) {
        await _loadUserModel();
        unawaited(PushNotificationService.registerCurrentDevice());
      }
      await _authSubscription?.cancel();
      _authSubscription = FirebaseService.auth
          .authStateChanges()
          .listen(_onAuthStateChanged, onError: (Object error) {
        _error = dataErrorMessage(error);
        notifyListeners();
      });
    } catch (error) {
      _error = dataErrorMessage(error);
      debugPrint('Auth restoration failed: $error');
    } finally {
      _isInitialized = true;
      _isLoading = false;
      notifyListeners();
    }
  }

  void _onAuthStateChanged(User? user) async {
    if (_user?.uid == user?.uid && (user == null || _userModel != null)) return;
    _user = user;
    _userModel = null;
    if (user != null) {
      await _loadUserModel();
      unawaited(PushNotificationService.registerCurrentDevice());
    }
    notifyListeners();
  }

  Future<void> _loadUserModel() async {
    final loadingUser = _user;
    if (loadingUser == null) return;
    try {
      final doc = await FirebaseService.usersCollection
          .doc(loadingUser.uid)
          .get()
          .timeout(const Duration(seconds: 6));
      if (_user?.uid != loadingUser.uid) return;
      _userModel = doc.exists
          ? UserModel.fromFirestore(doc)
          : UserModel(
              uid: loadingUser.uid,
              name: loadingUser.displayName ?? '',
              email: loadingUser.email ?? '',
              role: 'user',
              createdAt: DateTime.now());
    } catch (error) {
      if (_user?.uid != loadingUser.uid) return;
      _error = dataErrorMessage(error);
      debugPrint('User profile read failed: $error');
      _userModel = UserModel(
          uid: loadingUser.uid,
          name: loadingUser.displayName ?? '',
          email: loadingUser.email ?? '',
          role: 'user',
          createdAt: DateTime.now());
    }
    notifyListeners();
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
        unawaited(PushNotificationService.registerCurrentDevice());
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
        unawaited(PushNotificationService.registerCurrentDevice());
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

  Future<bool> signOut() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await PushNotificationService.unregisterCurrentDevice();
      await FirebaseService.auth.signOut();
      try {
        final preferences = await SharedPreferences.getInstance();
        await preferences.remove('wishlist');
      } catch (error) {
        debugPrint('Could not clear local wishlist on sign out: $error');
      }
      _user = null;
      _userModel = null;
      return true;
    } catch (e) {
      _error = dataErrorMessage(e);
      debugPrint('Error signing out: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> logout() => signOut();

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

  Future<String?> deleteAccount(String password) async {
    final account = FirebaseService.auth.currentUser;
    if (account == null) return 'You are not signed in.';
    final email = account.email;
    if (email == null || email.isEmpty) {
      return 'Account deletion currently requires an email and password account.';
    }

    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final credential =
          EmailAuthProvider.credential(email: email, password: password);
      await account.reauthenticateWithCredential(credential);
      await FirebaseFunctions.instanceFor(region: 'asia-south1')
          .httpsCallable('deleteMyAccount')
          .call();

      final preferences = await SharedPreferences.getInstance();
      await preferences.remove('wishlist');
      await FirebaseService.auth.signOut();
      _user = null;
      _userModel = null;
      return null;
    } on FirebaseAuthException catch (error) {
      switch (error.code) {
        case 'wrong-password':
        case 'invalid-credential':
          return 'The password is incorrect.';
        case 'requires-recent-login':
          return 'Please sign in again, then retry account deletion.';
        default:
          return error.message ?? 'Could not verify your account.';
      }
    } on FirebaseFunctionsException catch (error) {
      debugPrint(
          'Account deletion function failed (${error.code}): ${error.message}');
      if (error.code == 'not-found' || error.code == 'unavailable') {
        return 'Account deletion is temporarily unavailable. Please try again later or contact support.';
      }
      return error.message ??
          'Could not delete your account. Please try again.';
    } catch (error) {
      debugPrint('Account deletion failed: $error');
      return 'Could not delete your account. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
