import 'package:firebase_auth/firebase_auth.dart';

// Apple Sign-In removed — all social login goes through Auth0 Universal Login.
Future<UserCredential> appleSignIn() async {
  throw UnimplementedError('Apple Sign-In removed. Use Auth0 Universal Login.');
}
