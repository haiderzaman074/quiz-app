// faculty_signup_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../../Model/faculty_model.dart';
import '../admin_dashboard.dart';
// Import the separated Faculty model

class FacultySignupScreen extends StatefulWidget {
  const FacultySignupScreen({super.key});

  @override
  State<FacultySignupScreen> createState() => _FacultySignupScreenState();
}

class _FacultySignupScreenState extends State<FacultySignupScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers for user input.
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Toggle variables for password visibility.
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Regular expression for email validation.
  final RegExp _emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');

  /// Validates that the password is strong.
  String? _validateStrongPassword(String? value) {
    if (value == null || value.isEmpty) return 'Required';
    // Regex: at least 8 characters, one uppercase, one lowercase, one digit, and one special character.
    final RegExp passwordRegex =
    RegExp(r'^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[@$!%*#?&]).{8,}$');
    if (!passwordRegex.hasMatch(value)) {
      return 'Password must be at least 8 characters and include uppercase, lowercase, number, and special character';
    }
    return null;
  }

  /// Creates a new faculty account, sends a verification email,
  /// and then navigates to the VerifyEmailScreen.
  Future<void> _createAccount() async {
    if (_formKey.currentState!.validate()) {
      try {
        // Create the user account using FacultyCredential.
        FacultyCredential facultyCredential = await FacultyCredential.createFaculty(
          emailController.text.trim(),
          passwordController.text.trim(),
        );
        // Convert the Firebase user into a Faculty instance.
        Faculty? faculty = facultyCredential.faculty;
        if (faculty != null) {
          // Send the verification email.
          await faculty.sendEmailVerification();
          Fluttertoast.showToast(
              msg:
              "Verification email sent.\nPlease verify your email to complete registration.");
          // Navigate to the VerifyEmailScreen passing faculty details.
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => VerifyEmailScreen(
                name: nameController.text.trim(),
                email: faculty.email!,
              ),
            ),
          );
        }
      } catch (e) {
        // Display error in a dialog.
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Error'),
            content: Text(e.toString()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              )
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset(
            'asset/images/bg.svg',
            fit: BoxFit.cover,
          ),
          Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 60),
                  Container(
                    width: MediaQuery.of(context).size.width,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Sign Up!',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 24),
                        ),
                        Image.asset(
                          'asset/images/removebg.png',
                          height: 80,
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'KHUSHAL KHAN KHATTAK UNIVERSITY OF KARAK',
                    style: TextStyle(
                        color: Colors.white54,
                        fontWeight: FontWeight.bold,
                        fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  const Align(
                    alignment: Alignment.center,
                    child: Text(
                      'Faculty Members',
                      style: TextStyle(
                          color: Colors.white54,
                          fontWeight: FontWeight.w800,
                          fontSize: 18),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Center(
                    child: Text(
                      'Enter your information below?',
                      style: TextStyle(
                          color: Colors.white54,
                          fontWeight: FontWeight.normal,
                          fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 25),
                  // Full Name field.
                  Container(
                    padding: const EdgeInsets.only(top: 25, left: 15, right: 15),
                    height: 430,
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        TextFormField(
                          controller: nameController,
                          style: const TextStyle(color: Colors.white54),
                          decoration: const InputDecoration(
                            filled: true,
                            fillColor: Color(0xFF1C2341),
                            hintStyle: TextStyle(color: Colors.white54),
                            labelText: "Full Name",
                            labelStyle: TextStyle(color: Colors.white54),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) =>
                          value == null || value.isEmpty ? 'Required' : null,
                        ),
                        const SizedBox(height: 10),
                        // Email field.
                        TextFormField(
                          style: const TextStyle(color: Colors.white54),
                          controller: emailController,
                          decoration: const InputDecoration(
                            labelText: "Email",
                            labelStyle: TextStyle(color: Colors.white54),
                            filled: true,
                            fillColor: Color(0xFF1C2341),
                            hintStyle: TextStyle(color: Colors.white54),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || !_emailRegex.hasMatch(value)) {
                              return 'Enter a valid email';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        // Password field.
                        TextFormField(
                          style: const TextStyle(color: Colors.white54),
                          controller: passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xFF1C2341),
                            hintStyle: const TextStyle(color: Colors.white54),
                            labelText: "Password",
                            labelStyle: const TextStyle(color: Colors.white54),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                          validator: _validateStrongPassword,
                        ),
                        const SizedBox(height: 10),
                        // Confirm Password field.
                        TextFormField(
                          style: const TextStyle(color: Colors.white54),
                          controller: confirmPasswordController,
                          obscureText: _obscureConfirmPassword,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xFF1C2341),
                            hintStyle: const TextStyle(color: Colors.white54),
                            labelText: "Confirm Password",
                            labelStyle: const TextStyle(color: Colors.white54),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureConfirmPassword = !_obscureConfirmPassword;
                                });
                              },
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Required';
                            if (value != passwordController.text)
                              return 'Passwords do not match';
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        Center(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                                fixedSize: const Size(300, 40)),
                            onPressed: _createAccount,
                            child: const Text(
                              "Create Account",
                              style: TextStyle(color: Colors.black),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VerifyEmailScreen extends StatefulWidget {
  final String name;
  final String email;

  const VerifyEmailScreen({super.key, required this.name, required this.email});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool isVerifying = false;

  /// Checks whether the user's email has been verified.
  /// If verified, stores faculty data in a separate Firestore collection "Faculty".
  Future<void> _checkEmailVerified() async {
    setState(() {
      isVerifying = true;
    });
    User? user = _auth.currentUser;
    await user?.reload();
    user = _auth.currentUser;
    if (user != null && user.emailVerified) {
      await _firestore.collection('Faculty').doc(user.uid).set({
        'name': widget.name,
        'email': widget.email,
        'createdAt': FieldValue.serverTimestamp(),
      });
      Fluttertoast.showToast(
          msg: "Email verified! Account created successfully.");
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (context) => const AdminDashboard()));
    } else {
      Fluttertoast.showToast(
          msg: "Email not verified yet. Please verify your email.");
    }
    setState(() {
      isVerifying = false;
    });
  }

  /// Resends the verification email.
  Future<void> _resendVerificationEmail() async {
    User? user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
      Fluttertoast.showToast(msg: "Verification email resent.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset(
            'asset/images/bg.svg',
            fit: BoxFit.cover,
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                const SizedBox(height: 40),
                Row(
                  children: [
                    IconButton(
                        onPressed: () {
                          Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => const FacultySignupScreen()));
                        },
                        icon: const Icon(
                          Icons.arrow_back_ios,
                          color: Colors.white,
                        ))
                  ],
                ),
                const SizedBox(height: 40),
                Row(
                  children: const [
                    Text(
                      "Verify Email",
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 50),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Container(
                    width: double.infinity,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          "A verification email has been sent to ${widget.email}. Please verify your email to complete registration.",
                          style: const TextStyle(fontSize: 16, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                isVerifying
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      fixedSize: const Size(double.infinity, 50),
                      shape: ContinuousRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      backgroundColor: Colors.blue),
                  onPressed: _checkEmailVerified,
                  child: const Text(
                    "Verified Email",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 30),
                TextButton(
                  style: ElevatedButton.styleFrom(
                      fixedSize: const Size(double.infinity, 50),
                      shape: ContinuousRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      backgroundColor: Colors.white),
                  onPressed: _resendVerificationEmail,
                  child: const Text(
                    "Resend Verification Email",
                    style: TextStyle(
                        color: Colors.black,
                        fontSize: 18,
                        fontWeight: FontWeight.w800),
                  ),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}
