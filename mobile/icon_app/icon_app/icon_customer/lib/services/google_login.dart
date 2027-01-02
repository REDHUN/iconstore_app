import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/api.dart';
import 'push_notification_service.dart' show ensureFirebase;

/// Lets a customer pick their Google account, and gives the proof of it that
/// the shop's server can check.
///
/// The app stays logged in with the server's own token, as with a code by SMS.
/// So Google and Firebase are left again at once, and the next login asks for
/// an account again.
class GoogleLogin {
  bool _ready = false;

  /// The proof, or null when the customer closed the list of accounts.
  Future<String?> proof() async {
    try {
      await ensureFirebase();
      // Once for the whole app. The ids are those in google-services.json.
      if (!_ready) await GoogleSignIn.instance.initialize();
      _ready = true;
      final account = await GoogleSignIn.instance.authenticate();
      final login = await FirebaseAuth.instance.signInWithCredential(
        GoogleAuthProvider.credential(idToken: account.authentication.idToken),
      );
      final token = await login.user?.getIdToken();
      if (token == null) throw StateError('No token from Firebase');
      return token;
    } on GoogleSignInException catch (e) {
      // Android also says "canceled" when the signing key of this build is not
      // known to the Firebase project, so the reason is worth a line.
      debugPrint('Google login: ${e.code.name} ${e.description ?? ''}');
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw ApiException(_failed, code: 'google');
    } on FirebaseAuthException catch (e) {
      debugPrint('Google login: ${e.code} ${e.message ?? ''}');
      throw e.code == 'network-request-failed'
          ? ApiException(_offline, code: 'network')
          : ApiException(_failed, code: 'google');
    } catch (e) {
      debugPrint('Google login: $e');
      throw ApiException(_failed, code: 'google');
    } finally {
      await _leave();
    }
  }

  Future<void> _leave() async {
    try {
      await FirebaseAuth.instance.signOut();
      await GoogleSignIn.instance.signOut();
    } catch (e) {
      debugPrint('Google login: not signed out: $e');
    }
  }

  static const _failed = 'Google login did not work. Please try again.';
  static const _offline =
      'You seem to be offline. Check your connection and try again.';
}
