import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../Authentication/login_screen.dart';
import '../User Screen/quiz_screen.dart'; // This file now defines QuizCategoryScreen

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  bool _error = false;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();
    _initializeFirebase();
    _setupAnimations();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _colorAnimation = ColorTween(
      begin: Colors.blue,
      end: Colors.purple,
    ).animate(_animationController);

    _animationController.forward();
  }

  Future<void> _initializeFirebase() async {
    try {
      await Firebase.initializeApp();
      _navigateToNextScreen();
    } catch (e) {
      setState(() => _error = true);
    }
  }

  void _navigateToNextScreen() async {
    // Check if a user is currently logged in.
    final User? user = FirebaseAuth.instance.currentUser;

    Timer(const Duration(seconds: 3), () {
      if (user != null) {
        // If logged in, navigate to QuizCategoryScreen.
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder:
                (context) => QuizCategoryScreen(
                  userId: user.uid,
                  categoryField: '', // Pass additional parameter if needed.
                ),
          ),
        );
      } else {
        // If not logged in, navigate to LoginScreen.
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Error initializing Firebase',
                style: TextStyle(color: Colors.red, fontSize: 18),
              ),
              ElevatedButton(
                onPressed: _initializeFirebase,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: _colorAnimation.value,
          body: Center(
            child: Transform.scale(
              scale: _scaleAnimation.value,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  CircleAvatar(
                    radius: 120,
                    backgroundImage: AssetImage('asset/images/splash_image.png'),
                    backgroundColor: Colors.transparent,
                  ),
                  SizedBox(height: 20),
                  Text(
                    'Online Test',
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  // Column(
                  //   mainAxisAlignment: MainAxisAlignment.end,
                  //   crossAxisAlignment: CrossAxisAlignment.end,
                  //   children: [
                  //     SizedBox(height: 200),
                  //   Text('Develop by : HAIDER ZAMAN', style: TextStyle(
                  //     fontWeight: FontWeight.w600, color: Colors.white,
                  // )),
                  //   ],
                  // ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
