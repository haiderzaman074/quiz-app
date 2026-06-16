// faculty.dart
import 'package:firebase_auth/firebase_auth.dart';

/// A simple Faculty model.
class Faculty {
  final String uid;
  final String? email;

  Faculty({required this.uid, this.email});

  factory Faculty.fromUser(User user) {
    return Faculty(uid: user.uid, email: user.email);
  }

  Future<void> sendEmailVerification() async {
    // Use the Firebase User to send the email verification.
    await FirebaseAuth.instance.currentUser?.sendEmailVerification();
  }
}

/// A wrapper for the Firebase UserCredential that provides a Faculty getter.
class FacultyCredential {
  final UserCredential userCredential;

  FacultyCredential({required this.userCredential});

  Faculty? get faculty {
    if (userCredential.user != null) {
      return Faculty.fromUser(userCredential.user!);
    }
    return null;
  }

  /// Factory method to create a FacultyCredential.
  static Future<FacultyCredential> createFaculty(String email, String password) async {
    UserCredential uc = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return FacultyCredential(userCredential: uc);
  }
}
