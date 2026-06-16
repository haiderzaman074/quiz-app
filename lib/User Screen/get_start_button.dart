import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:quiz_time/User%20Screen/quiz_screen.dart' as userquiz;


class CategoryDetailScreen extends StatefulWidget {
  final Map<String, dynamic> category;
  final String userTestType;
  final String userId;

  const CategoryDetailScreen({
    Key? key,
    required this.category,
    required this.userTestType,
    required this.userId,
  }) : super(key: key);

  @override
  _CategoryDetailScreenState createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
  bool hasStartedTest = false;
  DateTime? testStartTime;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Duration get testDuration {
    if (widget.category['duration'] != null) {
      return Duration(minutes: widget.category['duration'] as int);
    }
    return const Duration(minutes: 30);
  }

  Future<void> _showPasswordDialogAndStartQuiz() async {
    final TextEditingController passwordController = TextEditingController();
    bool isValid = false;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text("Enter Category Password"),
          content: TextField(
            controller: passwordController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: "Enter Test Password"),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                String inputPassword = passwordController.text.trim();
                String categoryPassword = "";
                if (widget.category['testOption'] != null &&
                    widget.category['testOption']['password'] != null) {
                  categoryPassword =
                      widget.category['testOption']['password'].toString();
                }
                if (inputPassword == categoryPassword) {
                  isValid = true;
                  Navigator.pop(context);
                } else {
                  Fluttertoast.showToast(
                    msg: "Incorrect password. Please try again.",
                  );
                }
              },
              child: const Text("Submit"),
            ),
          ],
        );
      },
    );
    if (isValid) {
      await _firestore.collection('users').doc(widget.userId).update({
        "quizAttempts.${widget.category['id']}": true,
      });
      setState(() {
        hasStartedTest = true;
        testStartTime = DateTime.now();
      });
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => userquiz.QuizScreen(
            category: widget.category['title'],
            categoryId: widget.category['id'],
            testStartTime: testStartTime!,
            testDuration: testDuration,
            userTestType: widget.userTestType,
          ),
        ),
      );
    }
  }

  void _showRulesDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Quiz Rules"),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  "1. You must enter the correct category password to start the quiz.",
                ),
                SizedBox(height: 4),
                Text(
                  "2. The quiz is only available within the scheduled time window.",
                ),
                SizedBox(height: 4),
                Text("3. Your score is saved automatically after completion."),
                SizedBox(height: 4),
                Text(
                  "4. Do not exit the quiz mid-way; use the back button carefully.",
                ),
                SizedBox(height: 4),
                Text("5. Questions will not be repeated once answered."),
                SizedBox(height: 4),
                Text(
                  "6. Do not use the back button during the quiz. If you press back, the current question will be automatically submitted.",
                ),
                SizedBox(height: 4),
                Text(
                  "7. If you solve the question, do not minimize the app. If you minimize, all questions will be automatically submitted.",
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Close"),
            ),
          ],
        );
      },
    );
  }

  Future<void> _loadUserData() async {
    try {
      var userDoc =
      await _firestore.collection('users').doc(widget.userId).get();
      if (userDoc.exists && userDoc.data() != null) {
        var data = userDoc.data()!;
        if (data.containsKey("quizAttempts")) {
          Map<String, dynamic> attempts =
          Map<String, dynamic>.from(data["quizAttempts"]);
          if (attempts.containsKey(widget.category['id']) &&
              attempts[widget.category['id']] == true) {
            setState(() {
              hasStartedTest = true;
            });
          }
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error loading user data: $e");
    }
  }

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  Widget build(BuildContext context) {
    final DateTime startTime =
        (widget.category['startTime'] as Timestamp?)?.toDate() ??
            DateTime.now();
    final DateTime endTime =
        (widget.category['endTime'] as Timestamp?)?.toDate() ?? DateTime.now();
    final bool isQuizLive =
        DateTime.now().isAfter(startTime) && DateTime.now().isBefore(endTime);
    final Duration availableWindow = endTime.difference(startTime);

    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white54),
        title: Row(
          children: [
            Text(
              widget.category['title'] ?? "Category Detail",
              style: const TextStyle(
                color: Colors.white54,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            Text(
              '\t Test',
              style: const TextStyle(
                color: Colors.white54,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            )
          ],
        ),
        backgroundColor: Colors.black87,
        actions: [
          IconButton(
            onPressed: _showRulesDialog,
            icon: const Icon(Icons.rule, color: Colors.white54),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset('asset/images/bg.svg', fit: BoxFit.cover),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  widget.category['title'] ?? "",
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.white54,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  widget.category['subtitle'] ?? "",
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white54,
                    fontWeight: FontWeight.normal,
                  ),
                ),
                const SizedBox(height: 20),
                const SizedBox(height: 50),
                if (!hasStartedTest)
                  Text(
                    "Test Duration: ${testDuration.inMinutes} minutes",
                    style: const TextStyle(fontSize: 16, color: Colors.green),
                  )
                else if (hasStartedTest && testStartTime != null)
                  EndTimeDisplay(
                    testStartTime: testStartTime!,
                    testDuration: testDuration,
                  ),
                const SizedBox(height: 30),
                GetStartButton(
                  onPressed: () {
                    if (availableWindow.inMinutes < testDuration.inMinutes) {
                      Fluttertoast.showToast(
                        msg:
                        "Quiz cannot be started. Time window is insufficient.",
                      );
                      return;
                    }
                    if (hasStartedTest) {
                      Fluttertoast.showToast(
                        msg: "You have already submitted this quiz.",
                      );
                    } else {
                      _showPasswordDialogAndStartQuiz();
                    }
                  },
                  text: "Get Start", // Always shows "Get Start"
                ),
                if (!isQuizLive)
                  const Padding(
                    padding: EdgeInsets.only(top: 8.0),
                    child: Text(
                      "Quiz End",
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class GetStartButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String text;

  const GetStartButton({Key? key, this.onPressed, this.text = "Get Start"})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        fixedSize: const Size(300, 50),
        elevation: 2,
        backgroundColor: onPressed != null ? Colors.blue : Colors.grey,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(text, style: const TextStyle(color: Colors.white)),
    );
  }
}

class EndTimeDisplay extends StatelessWidget {
  final DateTime testStartTime;
  final Duration testDuration;

  const EndTimeDisplay({
    Key? key,
    required this.testStartTime,
    required this.testDuration,
  }) : super(key: key);

  String formatTime(DateTime time) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final String hours = twoDigits(time.hour);
    final String minutes = twoDigits(time.minute);
    return "$hours:$minutes";
  }

  @override
  Widget build(BuildContext context) {
    final DateTime endTime = testStartTime.add(testDuration);
    return Text(
      "Test End Time: ${formatTime(endTime)}",
      style: const TextStyle(fontSize: 16, color: Colors.green),
    );
  }
}
