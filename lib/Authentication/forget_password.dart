import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:fluttertoast/fluttertoast.dart';

/// Dummy function to simulate sending an email.
/// Replace this with your actual email-sending logic.
Future<void> sendEmail(String email, String code) async {
  // For example, you could integrate an email service here.
  print("Sending email to $email with verification code: $code");
}

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    TextEditingController emailController = TextEditingController();

    Future<void> sendVerificationCode() async {
      if (emailController.text.trim().isEmpty) {
        Fluttertoast.showToast(msg: "Please enter your email");
        return;
      }
      try {
        String email = emailController.text.trim();
        // Generate a random 5-digit code.
        String verificationCode = (10000 + Random().nextInt(90000)).toString();

        // Store the verification code and current timestamp in Firestore.
        await FirebaseFirestore.instance.collection('password_resets').doc(email).set({
          'code': verificationCode,
          'timestamp': FieldValue.serverTimestamp(),
        });

        // Call the function to send the email (replace with your actual implementation).
        await sendEmail(email, verificationCode);

        Fluttertoast.showToast(msg: "Verification code sent to $email");

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => VerificationScreen(email: email),
          ),
        );
      } catch (e) {
        Fluttertoast.showToast(msg: "Error: ${e.toString()}");
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Reset Password",style: TextStyle(
        color: Colors.white54
      ),),
        iconTheme: const IconThemeData(color: Colors.white54),
        backgroundColor: Colors.black87,),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset('asset/images/bg.svg', fit: BoxFit.cover),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                TextField(
                  controller: emailController,
                  decoration: const InputDecoration(labelText: "Enter your email"),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => sendVerificationCode(),
                  child: const Text("Send Verification Code"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class VerificationScreen extends StatefulWidget {
  final String email;
  const VerificationScreen({super.key, required this.email});

  @override
  _VerificationScreenState createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  TextEditingController codeController = TextEditingController();
  Timer? _timer;
  int _remainingSeconds = 60;
  bool _isExpired = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _remainingSeconds = 60;
    _isExpired = false;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds == 0) {
        setState(() {
          _isExpired = true;
        });
        timer.cancel();
      } else {
        setState(() {
          _remainingSeconds--;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    codeController.dispose();
    super.dispose();
  }

  String formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  Future<void> verifyCode() async {
    try {
      DocumentSnapshot snapshot = await FirebaseFirestore.instance
          .collection('password_resets')
          .doc(widget.email)
          .get();
      if (!snapshot.exists) {
        Fluttertoast.showToast(msg: "No verification code found");
        return;
      }
      // Check if the code has expired (older than 1 minute).
      Timestamp timestamp = snapshot['timestamp'];
      DateTime codeTime = timestamp.toDate();
      if (DateTime.now().difference(codeTime) > const Duration(minutes: 1)) {
        Fluttertoast.showToast(msg: "Verification code expired");
        setState(() {
          _isExpired = true;
        });
        return;
      }
      if (snapshot['code'] == codeController.text.trim()) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => NewPasswordScreen(email: widget.email),
          ),
        );
      } else {
        Fluttertoast.showToast(msg: "Invalid verification code");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error: ${e.toString()}");
    }
  }

  Future<void> _resendCode() async {
    // Generate a new verification code.
    String newCode = (10000 + Random().nextInt(90000)).toString();
    try {
      await FirebaseFirestore.instance
          .collection('password_resets')
          .doc(widget.email)
          .update({
        'code': newCode,
        'timestamp': FieldValue.serverTimestamp(),
      });
      // Show the verification code in a Flutter toast message
      // Duration is set to 10 seconds and it appears at the top of the screen.
      Fluttertoast.showToast(
        msg: "New verification code: $newCode",
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.TOP,
        timeInSecForIosWeb: 10,
        backgroundColor: Colors.black54,
        textColor: Colors.white,
        fontSize: 16.0,
      );
      // Restart the timer.
      _startTimer();
    } catch (e) {
      Fluttertoast.showToast(msg: "Error resending code: ${e.toString()}");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Verify Code",style: TextStyle(
          color: Colors.white54
      )),
        iconTheme: const IconThemeData(color: Colors.white54),
        backgroundColor: Colors.black87,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            TextField(
              controller: codeController,
              decoration: InputDecoration(
                labelText: "Enter Verification Code",
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: Colors.indigoAccent),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: Colors.blueGrey),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // TextButton labeled "Sent" to resend the verification code.
                TextButton(
                  onPressed: _resendCode,
                  child: const Text("Sent"),
                ),
                Text(
                  "Time remaining: ${formatTime(_remainingSeconds)}",
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isExpired ? null : verifyCode,
              child: const Text("Verify"),
            ),
            if (_isExpired)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  "Verification code expired. Please request a new code.",
                  style: TextStyle(color: Colors.red),
                ),
              ),
          ],
        ),
      ),
    );
  }
}


class NewPasswordScreen extends StatelessWidget {
  final String email;
  const NewPasswordScreen({super.key, required this.email});

  @override
  Widget build(BuildContext context) {
    TextEditingController passwordController = TextEditingController();

    Future<void> setNewPassword() async {
      try {
        final String newPassword = passwordController.text.trim();
        // Retrieve the current user. The user must be reauthenticated if needed.
        User? user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          // Update the password for the current user.
          await user.updatePassword(newPassword);
          Fluttertoast.showToast(
              msg:
              "Password updated successfully. Please login with your new password.");
          // Optionally, sign the user out so they must re-login.
          await FirebaseAuth.instance.signOut();
          Navigator.popUntil(context, (route) => route.isFirst);
        } else {
          Fluttertoast.showToast(msg: "User not found. Please login again.");
        }
      } catch (e) {
        Fluttertoast.showToast(msg: "Error: ${e.toString()}");
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Set New Password",
        style: TextStyle(
            color: Colors.white54
        )),
        backgroundColor: Colors.black87,
        iconTheme: const IconThemeData(color: Colors.white54),),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            TextField(
              controller: passwordController,
              decoration:
              const InputDecoration(labelText: "Enter New Password"),
              obscureText: true,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: setNewPassword,
              child: const Text("Set Password"),
            ),
          ],
        ),
      ),
    );
  }
}

