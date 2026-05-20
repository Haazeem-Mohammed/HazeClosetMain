import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class FirebaseAuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  // ─── Singleton GoogleSignIn ──────────────────────────────────────────────
  // IMPORTANT: GoogleSignIn must be constructed exactly ONCE for the entire
  // app lifetime. On Flutter Web, the underlying GIS (Google Identity Services)
  // library calls google.accounts.id.initialize() inside the GoogleSignIn
  // constructor. Calling initialize() more than once produces the browser
  // console warning:
  //   [GSI_LOGGER]: google.accounts.id.initialize() is called multiple times.
  //
  // Making this `static final` guarantees a single instance regardless of how
  // many times FirebaseAuthService() is constructed (e.g. due to Provider
  // rebuilds or hot-reload cycles).
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
      clientId: kIsWeb
          ? '896013394125-g7n9v0ah65mnhuoftnvn85hslf7rl9cd.apps.googleusercontent.com'
          : null,
      serverClientId: !kIsWeb
          ? '896013394125-g7n9v0ah65mnhuoftnvn85hslf7rl9cd.apps.googleusercontent.com'
          : null,
  );

  // ─── Re-entry guard ─────────────────────────────────────────────────────
  // Prevents a second sign-in popup from opening if the user double-taps the
  // Google button while the first popup is still open.
  static bool _isGoogleSignInInProgress = false;

  // Stream to listen to Auth State changes
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  // Get current user
  User? get currentUser => _firebaseAuth.currentUser;

  // Sign Up with Email & Password
  Future<User?> signUpWithEmailAndPassword(String email, String password) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential.user;
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } catch (e) {
      throw Exception('An unexpected error occurred during sign up.');
    }
  }

  // Log In with Email & Password
  Future<User?> signInWithEmailAndPassword(String email, String password) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential.user;
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } catch (e) {
      throw Exception('An unexpected error occurred during login.');
    }
  }

  // Google Sign In
  Future<User?> signInWithGoogle() async {
    // Guard: do not open a second popup if one is already in progress.
    if (_isGoogleSignInInProgress) return null;
    _isGoogleSignInInProgress = true;

    try {
      // Trigger the Google Authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return null; // The user canceled the sign-in
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Create a new credential
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with the Google credential
      final UserCredential userCredential =
          await _firebaseAuth.signInWithCredential(credential);
      return userCredential.user;
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } catch (e) {
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('sign_in_canceled') ||
          errorStr.contains('popup_closed') ||
          errorStr.contains('canceled') ||
          errorStr.contains('cancelled') ||
          errorStr.contains('web-context-canceled')) {
        return null; // User simply closed the popup or canceled, fail gracefully
      }
      if (errorStr.contains('network_error')) {
        throw Exception(
            'Network connection failed. Please check your internet and try again.');
      }
      throw Exception('Error signing in with Google: $e');
    } finally {
      // Always release the lock so subsequent sign-in attempts can proceed.
      _isGoogleSignInInProgress = false;
    }
  }
  
  // Password Reset
  Future<void> sendPasswordResetEmail(String email) async {
    try {
       await _firebaseAuth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
       throw Exception(_handleAuthException(e));
    } catch (e) {
       throw Exception('An unexpected error occurred sending the reset email.');
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      if (await _googleSignIn.isSignedIn()) {
        await _googleSignIn.signOut();
      }
    } catch (_) {}
    await _firebaseAuth.signOut();
  }

  // Send Email Verification
  Future<void> sendEmailVerification() async {
    try {
      await _firebaseAuth.currentUser?.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } catch (e) {
      throw Exception('An unexpected error occurred sending verification email.');
    }
  }

  // Reload user and check if email is verified
  Future<bool> isEmailVerified() async {
    final user = _firebaseAuth.currentUser;
    if (user != null) {
      try {
        await user.reload();
      } catch (e) {
        // Suppress rate-limiting or network errors to prevent crashing the flow.
        // It will just check the previous cached state.
      }
      return _firebaseAuth.currentUser!.emailVerified;
    }
    return false;
  }

  // Helper function to provide user-friendly error messages.
  //
  // IMPORTANT: Firebase Auth SDK v9+ (firebase_auth ^6.x) on Flutter Web
  // no longer returns separate 'wrong-password' / 'user-not-found' codes.
  // Both are collapsed into 'invalid-credential' for privacy/security reasons.
  // The old codes are kept below for Android/iOS compatibility.
  String _handleAuthException(FirebaseAuthException e) {
    // Log the raw code in debug mode so you can see exactly what Firebase sends
    debugPrint('FirebaseAuthException code: ${e.code} | message: ${e.message}');

    switch (e.code) {
      // ── Modern Firebase SDK (v9+) / Flutter Web ────────────────────────────
      // Returned instead of 'wrong-password' / 'user-not-found' on Web for
      // security — prevents enumeration of registered email addresses.
      case 'invalid-credential':
        return 'The email or password is incorrect. Please try again.';

      // ── Classic codes (still returned on Android / iOS) ────────────────────
      case 'user-not-found':
        return 'No account found with that email address.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';

      // ── Account / registration issues ──────────────────────────────────────
      case 'email-already-in-use':
        return 'An account already exists with that email address.';
      case 'invalid-email':
        return 'The email address format is not valid.';
      case 'weak-password':
        return 'Your password is too weak. Please use at least 6 characters.';

      // ── Account state ──────────────────────────────────────────────────────
      case 'user-disabled':
        return 'This account has been disabled. Please contact support.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please wait a moment and try again.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled. Please contact support.';

      // ── Credential / token issues ──────────────────────────────────────────
      case 'credential-already-in-use':
        return 'This credential is already linked to a different account.';
      case 'requires-recent-login':
        return 'For security, please log out and log back in before continuing.';
      case 'expired-action-code':
        return 'This link has expired. Please request a new one.';
      case 'invalid-action-code':
        return 'This link is invalid. It may have already been used.';

      // ── Network ────────────────────────────────────────────────────────────
      case 'network-request-failed':
        return 'Network error. Please check your internet connection and try again.';

      default:
        // Fallback: show Firebase's own message if it exists, otherwise generic.
        // Strip any raw technical prefix Firebase sometimes includes.
        final msg = e.message ?? '';
        if (msg.isNotEmpty) return msg;
        return 'Something went wrong (code: ${e.code}). Please try again.';
    }
  }

  // Delete Account
  Future<void> deleteAccount() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user != null) {
        await user.delete();
      }
    } on FirebaseAuthException catch (e) {
      throw Exception(_handleAuthException(e));
    } catch (e) {
      throw Exception('An unexpected error occurred while deleting account.');
    }
  }
}
