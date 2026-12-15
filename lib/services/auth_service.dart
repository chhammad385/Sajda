import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'notification_service.dart';
import 'push_notification_service.dart';

class AuthService {
  static Future<void>? _googleInitialization;
  static Future<void> initialize() async {
    await Firebase.initializeApp();
    if (Firebase.app().options.projectId != 'sajda-275a6') {
      throw StateError('Firebase configuration must belong to sajda-275a6.');
    }
  }

  static Future<void> signInWithGoogle() async {
    await (_googleInitialization ??= GoogleSignIn.instance.initialize(
      serverClientId: '747425383047-8boeofo2ch8c0qmpfctao0lgrfig7n9j.apps.googleusercontent.com',
    ));
    final account = await GoogleSignIn.instance.authenticate();
    final token = account.authentication.idToken;
    if (token == null) {
      throw StateError('Google did not return an identity token.');
    }
    await FirebaseAuth.instance.signInWithCredential(
      GoogleAuthProvider.credential(idToken: token),
    );
  }

  static Future<void> signOut() async {
    await PushNotificationService.instance.beforeSignOut();
    await NotificationService().cancelAll();
    await FirebaseAuth.instance.signOut();
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}
