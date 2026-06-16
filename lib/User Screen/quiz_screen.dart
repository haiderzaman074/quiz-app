import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'quiz_body.dart';
import 'score_screen.dart';
import '../Model/question_model.dart';

class QuizScreen extends StatefulWidget {
  final String categoryId; // Quiz category id
  final dynamic category; // Category details (could be a Map or a String)
  final DateTime testStartTime;
  final Duration testDuration;
  final String userTestType;

  const QuizScreen({
    Key? key,
    required this.categoryId,
    required this.category,
    required this.testStartTime,
    required this.testDuration,
    required this.userTestType,
  }) : super(key: key);

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late Future<List<Question>> _questionsFuture;
  List<Question>? _fetchedQuestions;
  bool _quizSubmitted = false;
  int score = 0;
  late Timer _timer;
  Duration _remainingTime = Duration.zero;
  DateTime? _endTime;
  int? _adminTestDuration; // Admin-set test duration in minutes

  // Flag to mark if the user has already attempted this quiz.
  bool _alreadyAttempted = false;

  @override
  void initState() {
    super.initState();
    _checkIfAlreadyAttempted(); // Check if the user already attempted the test.
    _questionsFuture = _fetchQuestions();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchCategory());
  }

  /// Checks if the user has already attempted the test.
  Future<void> _checkIfAlreadyAttempted() async {
    String userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (userId.isEmpty) return; // Not logged in.
    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();
      if (userDoc.exists) {
        var data = userDoc.data() as Map<String, dynamic>;
        // Adjust the field name and logic based on your app’s structure.
        if (data['lastQuizResult'] != null) {
          // User has already attempted the test.
          setState(() {
            _alreadyAttempted = true;
          });
          await _showAlreadyAttemptedDialog();
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => QuizCategoryScreen(
                userId: userId,
                categoryField: '',
              ),
            ),
          );
        }
      }
    } catch (e) {
      print("Error checking quiz attempt: $e");
    }
  }

  /// Shows a dialog informing the user that the quiz has already been attempted.
  Future<void> _showAlreadyAttemptedDialog() async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // Force the user to acknowledge.
      builder: (context) => AlertDialog(
        title: const Text('Quiz Unavailable'),
        content: const Text('You have already attempted the test.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          )
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  // Fetch category details from Firestore.
  Future<void> _fetchCategory() async {
    if (_alreadyAttempted) return; // Skip if user already attempted.
    try {
      DocumentSnapshot categorySnapshot = await FirebaseFirestore.instance
          .collection('categories')
          .doc(widget.categoryId)
          .get();

      if (!categorySnapshot.exists || !mounted) {
        Fluttertoast.showToast(msg: "Category not found");
        Navigator.pop(context);
        return;
      }

      var data = categorySnapshot.data() as Map<String, dynamic>;
      DateTime startTime = (data['startTime'] as Timestamp).toDate();
      _endTime = (data['endTime'] as Timestamp).toDate();
      _adminTestDuration = data['duration'] != null
          ? data['duration'] as int
          : _endTime!.difference(startTime).inMinutes;

      DateTime now = DateTime.now();
      if (now.isBefore(startTime)) {
        Fluttertoast.showToast(msg: "Quiz starts at ${startTime.toString()}");
        Navigator.pop(context);
      } else if (now.isAfter(_endTime!)) {
        Fluttertoast.showToast(msg: "Quiz has ended");
        _submitQuiz();
        Navigator.pop(context);
      } else {
        _updateRemainingTime();
        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          _updateRemainingTime();
        });
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error fetching category: $e");
      Navigator.pop(context);
    }
  }

  // Update remaining time until quiz end.
  void _updateRemainingTime() {
    if (_endTime == null) return;
    DateTime now = DateTime.now();
    Duration remaining = _endTime!.difference(now);
    if (remaining.isNegative || remaining.inSeconds == 0) {
      _timer.cancel();
      _submitQuiz();
      remaining = Duration.zero;
    }
    if (mounted) {
      setState(() {
        _remainingTime = remaining;
      });
    }
  }

  // Format duration as HH:MM:SS.
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    String hours = twoDigits(duration.inHours);
    String minutes = twoDigits(duration.inMinutes.remainder(60));
    String seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  // Fetch questions from Firestore.
  Future<List<Question>> _fetchQuestions() async {
    if (_alreadyAttempted) return [];
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('questions')
          .where('categoryId', isEqualTo: widget.categoryId)
          .get();
      final questions = querySnapshot.docs
          .map((doc) => Question.fromFirestore(doc))
          .toList();
      _fetchedQuestions = questions;
      return questions;
    } catch (e) {
      Fluttertoast.showToast(msg: "Error fetching questions: $e");
      return [];
    }
  }

  // Submit the quiz, calculate score, save result, and navigate to the ScorePage.
  void _submitQuiz() {
    if (_quizSubmitted) return;
    _quizSubmitted = true;
    score = _calculateScore();
    FirebaseFirestore.instance.collection('quiz_results').add({
      'userId': FirebaseAuth.instance.currentUser?.uid ?? 'unknown',
      'categoryId': widget.categoryId,
      'score': score,
      'timestamp': Timestamp.now(),
    });
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ScorePage(
          score: score,
          totalQuestions: _fetchedQuestions?.length ?? 0,
          quizCategory: widget.category is Map
              ? widget.category['title'] ?? ""
              : widget.category,
        ),
      ),
    );
  }

  // Calculate score by comparing each question's selectedAnswer with the correct answer.
  int _calculateScore() {
    int calculatedScore = 0;
    if (_fetchedQuestions != null) {
      for (var question in _fetchedQuestions!) {
        int? selected = question.selectedAnswer is int
            ? question.selectedAnswer
            : int.tryParse(question.selectedAnswer.toString());
        int? correct = question.answer is int
            ? question.answer
            : int.tryParse(question.answer.toString());
        if (selected != null && correct != null && selected == correct) {
          calculatedScore++;
        }
      }
    }
    return calculatedScore;
  }

  @override
  Widget build(BuildContext context) {
    // If the user has already attempted the quiz, simply return an empty container.
    if (_alreadyAttempted) {
      return Container();
    }

    //===================================================================================//
    //                                Set Design                                         //
    //===================================================================================//

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        iconTheme: IconThemeData(color: Colors.white),
        backgroundColor: Colors.transparent,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset(
            'asset/images/bg.svg',
            fit: BoxFit.cover,
          ),
          FutureBuilder<List<Question>>(
            future: _questionsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              final questions = snapshot.data ?? [];
              _fetchedQuestions = questions;
              return questions.isEmpty
                  ? const Center(
                child: Text(
                  'No questions available in this category',
                  style: TextStyle(color: Colors.white),
                ),
              )
                  : Body(
                questions: questions,
                userId: FirebaseAuth.instance.currentUser?.uid ?? '',
                quizCategory: widget.categoryId,
                testDuration: _adminTestDuration ?? 5,
                categoryId: widget.categoryId,
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Dummy QuizCategoryScreen for navigation (replace with your actual implementation)
class QuizCategoryScreen extends StatelessWidget {
  final String userId;
  final String categoryField;

  const QuizCategoryScreen({Key? key, required this.userId, required this.categoryField}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Quiz Categories"),
      ),
      body: Center(
        child: Text("Quiz Categories Screen for user: $userId"),
      ),
    );
  }
}
