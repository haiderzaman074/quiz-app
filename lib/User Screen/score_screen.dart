// score_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

import 'questionshowcategories.dart';

class ScorePage extends StatelessWidget {
  final int score;
  final int totalQuestions;
  final String quizCategory; // Category title

  const ScorePage({
    Key? key,
    required this.score,
    required this.totalQuestions,
    required this.quizCategory,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Calculate percentage.
    double percentage = totalQuestions > 0 ? (score / totalQuestions) * 100 : 0;
    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: const Text(
          "Result",
          style: TextStyle(
            fontSize: 20,
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.black54,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background image.
          SvgPicture.asset('asset/images/bg.svg', fit: BoxFit.cover),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "Quiz Completed",
                  style: TextStyle(
                      fontSize: 20,
                      color: Colors.grey,
                      fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 20),
                Text(
                  "Test Name : $quizCategory",
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                      fontSize: 14, color: Colors.white60),
                ),
                const SizedBox(height: 15,),
                // Animated container with images on four sides.
                Stack(
                  alignment: Alignment.center,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.0, end: 1.0),
                      duration: const Duration(seconds: 2),
                      builder: (context, value, child) {
                        return Container(
                          height: 160 * value,
                          width: 270 * value,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16 * value),
                            gradient: const LinearGradient(
                              colors: [
                                Colors.pinkAccent,
                                Colors.blueAccent,
                              ],
                            ),
                          ),
                          child: Opacity(
                            opacity: value,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Score: $score / $totalQuestions",
                                  style: const TextStyle(
                                      fontSize: 22,
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  "Percentage: ${percentage.toStringAsFixed(1)}%",
                                  style: const TextStyle(
                                      fontSize: 20, color: Colors.black),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    // Positioned images on the four sides.
                    Positioned(
                      left: 0,
                      child: Image.asset(
                        'asset/images/congratulations.gif',
                        height: 40,
                        width: 40,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      child: Image.asset(
                        'asset/images/congratulations.gif',
                        height: 40,
                        width: 40,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: () {
                    // Retrieve the current user from FirebaseAuth.
                    final user = FirebaseAuth.instance.currentUser;
                    if (user != null) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => QuizCategoryScreen(
                            userId: user.uid,
                            categoryField: '',
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text("Go Home"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
