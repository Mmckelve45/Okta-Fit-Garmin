import 'package:firebase_auth/firebase_auth.dart';

// Google Sign-In removed — all social login goes through Auth0 Universal Login.
Future<UserCredential?> googleSignInFunc() async {
  throw UnimplementedError('Google Sign-In removed. Use Auth0 Universal Login.');
}

Future signOutWithGoogle() async {}
