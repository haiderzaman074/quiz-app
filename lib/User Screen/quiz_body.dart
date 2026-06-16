// body.dart
import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:ntp/ntp.dart';
import 'package:intl/intl.dart';
import '../Model/question_model.dart';
import 'progress_bar.dart' show ProgressBar;
import 'question_card.dart';
import 'score_screen.dart';

class Body extends StatefulWidget {
  final List<Question> questions;
  final String userId;
  final String quizCategory; // Quiz title passed in (may be incorrect)
  final String categoryId;   // Category ID used to look up the real title
  final int testDuration;    // Admin-set test duration in minutes.

  const Body({
    Key? key,
    required this.questions,
    required this.userId,
    required this.quizCategory,
    required this.categoryId,
    required this.testDuration,
  }) : super(key: key);

  @override
  _BodyState createState() => _BodyState();
}

class _BodyState extends State<Body> with WidgetsBindingObserver, AutomaticKeepAliveClientMixin {
  late PageController _pageController;
  late List<Question> _shuffledQuestions;
  int currentPage = 0;
  int score = 0;
  bool answered = false;
  bool _quizSubmitted = false;
  Timer? _quizTimer;
  bool _isQuizAvailable = true;
  DateTime? _lastBackPressTime;
  int _minimizeCount = 0; // Count for app minimize events

  // Variables to store user details.
  String? _userName;
  String? userTestType;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Device time check variables.
  bool _deviceTimeAccurate = true;
  String _currentTimeStr = "";

  @override
  bool get wantKeepAlive => true; // Keeps the widget state alive

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // Listen for lifecycle events.
    _pageController = PageController(initialPage: 0);
    _shuffledQuestions = List<Question>.from(widget.questions);
    _shuffledQuestions.shuffle(Random());
    _checkQuizAvailability();
    _startQuizTimer();
    _checkDeviceTime();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    _quizTimer?.cancel();
    super.dispose();
  }

  // Listen for app lifecycle events to detect minimize/resume.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      _minimizeCount++;
      if (_minimizeCount >= 2 && !_quizSubmitted) {
        _submitQuiz();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_minimizeCount == 1 && !_quizSubmitted) {
        _showMinimizeWarningDialog();
      }
    }
  }

  Future<void> _showMinimizeWarningDialog() async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Warning'),
        content: const Text(
            'You have minimized the app. If you minimize it again, your quiz will be submitted automatically.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          )
        ],
      ),
    );
  }

  Future<void> _checkQuizAvailability() async {
    DocumentSnapshot userDoc =
    await _firestore.collection('users').doc(widget.userId).get();

    if (userDoc.exists) {
      final data = userDoc.data() as Map<String, dynamic>;
      _userName = data['name'] ?? 'No Name';
      userTestType = data['type'] ?? 'Unknown';
      if (data['lastQuizResult'] != null &&
          data['lastQuizResult']['timestamp'] != null) {
        Timestamp lastTimestamp = data['lastQuizResult']['timestamp'];
        DateTime lastQuizTime = lastTimestamp.toDate();
        Duration diff = DateTime.now().difference(lastQuizTime);
        if (diff < const Duration(hours: 1)) {
          setState(() => _isQuizAvailable = false);
          return;
        }
      }
    }
  }

  // Check device time accuracy using NTP.
  Future<void> _checkDeviceTime({Duration threshold = const Duration(minutes: 5)}) async {
    try {
      DateTime ntpTime = await NTP.now();
      DateTime deviceTime = DateTime.now();
      Duration diff = ntpTime.difference(deviceTime).abs();
      setState(() {
        _deviceTimeAccurate = diff < threshold;
        _currentTimeStr = DateFormat("yMMMd h:mm a").format(deviceTime);
      });
    } catch (e) {
      setState(() {
        _deviceTimeAccurate = true;
        _currentTimeStr = DateFormat("yMMMd h:mm a").format(DateTime.now());
      });
    }
  }

  void _startQuizTimer() {
    _quizTimer = Timer(Duration(minutes: widget.testDuration), () {
      if (mounted) {
        _showTimeUpDialog();
      }
    });
  }

  void _showTimeUpDialog() async {
    if (_quizSubmitted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        title: Text("Time's Up!"),
        content: Text("Your quiz is being submitted."),
      ),
    );
    await Future.delayed(const Duration(seconds: 3));
    Navigator.pop(context); // Close the dialog.
    _submitQuiz();
  }

  void _handleOptionSelected(Question question, int selectedIndex) {
    if (answered) return;
    setState(() => answered = true);
    if (selectedIndex == question.answer) score++;
    Future.delayed(const Duration(seconds: 1), _goToNextQuestion);
  }

  void _skipQuestion() {
    if (answered) return;
    setState(() => answered = true);
    _goToNextQuestion();
  }

  Future<void> _goToNextQuestion() async {
    if (currentPage < _shuffledQuestions.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.ease,
      );
      setState(() {
        currentPage++;
        answered = false;
      });
    } else {
      _submitQuiz();
    }
  }

  Future<void> _submitQuiz() async {
    // Ensure we submit only once.
    if (_quizSubmitted) return;
    _quizTimer?.cancel();
    setState(() {
      _quizSubmitted = true;
    });

    // Fetch the actual quiz title from Firestore using categoryId.
    String actualTitle = widget.quizCategory;
    try {
      DocumentSnapshot categoryDoc =
      await _firestore.collection('categories').doc(widget.categoryId).get();
      if (categoryDoc.exists && categoryDoc.data() != null) {
        final catData = categoryDoc.data() as Map<String, dynamic>;
        actualTitle = catData['title']?.toString() ?? widget.quizCategory;
      }
    } catch (e) {
      print("Error fetching category title: $e");
    }

    // Optionally store quiz result in Firestore if user details are valid.
    if (_userName == null ||
        _userName!.toLowerCase() == 'unknown' ||
        _userName!.toLowerCase() == 'no name' ||
        userTestType == null ||
        userTestType!.toLowerCase() == 'unknown' ||
        actualTitle.toLowerCase() == 'unknown') {
      print("Quiz result not stored due to unknown data.");
    } else {
      Map<String, dynamic> resultData = {
        'categoryId': widget.categoryId,
        'name': _userName,
        'score': score,
        'timestamp': FieldValue.serverTimestamp(),
        'title': actualTitle,
        'totalQuestions': _shuffledQuestions.length.toString(),
        'type': userTestType,
        'userId': widget.userId,
      };

      try {
        await _firestore.collection('quiz_results').add(resultData);
        print("Quiz result stored successfully: $resultData");
      } catch (e) {
        print("Error storing quiz result: $e");
      }
    }

    // Navigate to ScorePage. If the widget is not mounted (e.g. app in background),
    // schedule the navigation on the next frame.
    void navigateToScore() {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ScorePage(
            score: score,
            totalQuestions: _shuffledQuestions.length,
            quizCategory: actualTitle,
          ),
        ),
      );
    }

    if (mounted) {
      navigateToScore();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) navigateToScore();
      });
    }
  }

  @override
  Widget build(BuildContext context) {

    //===================================================================================//
    //                                Set Design                                         //
    //===================================================================================//

    super.build(context); // Required when using AutomaticKeepAliveClientMixin
    // If device time is not accurate, show a message.
    if (!_deviceTimeAccurate) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                "Set Date and Time correctly then you can solve this question",
                style: TextStyle(
                  fontSize: 20,
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Text(
                "Current device time: $_currentTimeStr",
                style: const TextStyle(fontSize: 16, color: Colors.white),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  await _checkDeviceTime();
                },
                child: const Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    return WillPopScope(
      onWillPop: () async {
        if (_quizSubmitted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("You have already submitted.")),
          );
          return false;
        }
        DateTime now = DateTime.now();
        if (_lastBackPressTime == null ||
            now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
          _lastBackPressTime = now;
          Fluttertoast.showToast(msg: "Press back again to submit the quiz");
          return false;
        }
        _submitQuiz();
        return false;
      },
      child: _isQuizAvailable
          ? SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: ProgressBar(
                onTimeUp: _showTimeUpDialog,
                testDuration: widget.testDuration,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Text(
                    "Question ${currentPage + 1} / ${_shuffledQuestions.length}",
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: ElevatedButton(
                    onPressed: _skipQuestion,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    child: const Text("Skip", style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _shuffledQuestions.length,
                itemBuilder: (context, index) => QuestionCard(
                  question: _shuffledQuestions[index],
                  onOptionSelected: _handleOptionSelected,
                ),
              ),
            ),
          ],
        ),
      )
          : Center(
        child: Container(
          margin: const EdgeInsets.all(10),
          padding: const EdgeInsets.all(10),
          alignment: Alignment.center,
          height: 100,
          color: Colors.black54,
          child: const Text(
            "Quiz unavailable. Try again later.",
            style: TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
  }
}
