import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_picker/image_picker.dart';
import '../Authentication/login_screen.dart';
import 'generate_bill.dart';
import 'persional_details.dart';
import 'get_start_button.dart';
import 'package:ntp/ntp.dart'; // For device time accuracy check

/// Check if the device time is accurate.
Future<bool> isDeviceTimeAccurate({
  Duration threshold = const Duration(minutes: 5),
}) async {
  try {
    final ntpTime = await NTP.now();
    final deviceTime = DateTime.now();
    final difference = ntpTime.difference(deviceTime).abs();
    return difference < threshold;
  } catch (e) {
    return true;
  }
}

class QuizCategoryScreen extends StatefulWidget {
  final String userId;
  const QuizCategoryScreen({
    Key? key,
    required this.userId,
    required String categoryField,
  }) : super(key: key);

  @override
  State<QuizCategoryScreen> createState() => _QuizCategoryScreenState();
}

class _QuizCategoryScreenState extends State<QuizCategoryScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Removed local categories list since we're now using StreamBuilder.
  String? userName;
  String? userEmail;
  String? userTestType;
  String? profilePicUrl;
  bool isLoading = true;
  String errorMessage = "";
  int? lastScore;
  int? lastTotalQuestions;
  // New state variable to hold quiz attempts.
  Map<String, dynamic> quizAttempts = {};

  bool _isRefreshing = false;
  bool deviceTimeAccurate = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    checkDeviceTimeAccuracy();
  }

  Future<void> _loadUserData() async {
    try {
      var userDoc = await _firestore.collection('users').doc(widget.userId).get();
      if (userDoc.exists && userDoc.data() != null) {
        var data = userDoc.data()!;
        setState(() {
          userName = data['name']?.toString().trim();
          userEmail = data['email']?.toString().trim();
          userTestType = data['type']?.toString().trim();
          profilePicUrl = data['profilePic']?.toString().trim();
          lastScore = data.containsKey('lastQuizResult') && data['lastQuizResult'] != null
              ? data['lastQuizResult']['score']
              : null;
          lastTotalQuestions = data.containsKey('lastQuizResult') && data['lastQuizResult'] != null
              ? data['lastQuizResult']['totalQuestions']
              : null;
          // Check quizAttempts as a Map<String, dynamic> without casting to Timestamp.
          if (data['quizAttempts'] != null) {
            quizAttempts = Map<String, dynamic>.from(data['quizAttempts']);
            // If the current category id is marked true, then the quiz has been attempted.
            // Alternatively, if you store attempts with the category id as key.
          } else {
            quizAttempts = {};
          }
        });
        print("User Test Type (raw): $userTestType");
        // Removed call to _loadCategories since we're using StreamBuilder now.
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    } catch (e) {
      setState(() {
        errorMessage = "Error loading user data: $e";
      });
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _pickAndUploadProfileImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null) return;
    File imageFile = File(pickedFile.path);
    try {
      String filePath = 'profile_pictures/${widget.userId}.jpg';
      UploadTask uploadTask = FirebaseStorage.instance.ref().child(filePath).putFile(imageFile);
      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();

      await _firestore.collection('users').doc(widget.userId).update({
        'profilePic': downloadUrl,
      });
      setState(() {
        profilePicUrl = downloadUrl;
      });
      Fluttertoast.showToast(msg: "Profile picture updated successfully!");
    } catch (e) {
      Fluttertoast.showToast(msg: "Error uploading image: $e");
    }
  }

  String formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    int days = duration.inDays;
    int hours = duration.inHours.remainder(24);
    int minutes = duration.inMinutes.remainder(60);
    int seconds = duration.inSeconds.remainder(60);
    return "${twoDigits(days)}:${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}";
  }

  Future<void> checkDeviceTimeAccuracy() async {
    bool accurate = await isDeviceTimeAccurate();
    setState(() {
      deviceTimeAccurate = accurate;
    });
  }

  void handleQuizTap(
      Map<String, dynamic> category,
      bool canTap,
      bool quizNotStarted,
      bool quizEnded,
      ) {
    // Check if the user has already attempted this category.
    if (quizAttempts.containsKey(category['id']) && quizAttempts[category['id']] == true) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Quiz Attempted"),
          content: const Text("You have already attempted this quiz. You cannot retake it."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        ),
      );
      return;
    }

    if (!deviceTimeAccurate) {
      Fluttertoast.showToast(
        msg: "Your device time is incorrect. Please adjust it to view live quizzes.",
      );
      return;
    }
    if (canTap) {
      // Pass userId and category details to the detail screen.
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CategoryDetailScreen(
            category: category,
            userTestType: userTestType ?? '',
            userId: widget.userId,
          ),
        ),
      );
    } else {
      if (quizNotStarted) {
        final Duration remainingTime =
            (category['startTime'] as Timestamp?)?.toDate().difference(DateTime.now()) ??
                Duration.zero;
        Fluttertoast.showToast(
          msg: "Quiz will be live in ${formatDuration(remainingTime)}",
        );
      } else if (quizEnded) {
        Fluttertoast.showToast(msg: "Quiz has ended");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Drawer(
        clipBehavior: Clip.antiAlias,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              accountName: Text('Name : ${userName ?? "Name not available"}'),
              accountEmail: Text(
                'Email : ${userEmail ?? "Email not available"}',
              ),
              currentAccountPicture: GestureDetector(
                onTap: _pickAndUploadProfileImage,
                child: CircleAvatar(
                  backgroundImage:
                  profilePicUrl != null ? NetworkImage(profilePicUrl!) : null,
                  child: profilePicUrl == null
                      ? const Icon(Icons.person, size: 40)
                      : null,
                ),
              ),
              decoration: const BoxDecoration(color: Colors.blue),
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text("Personal Details"),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PersonalDetailsScreen(userId: widget.userId),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.category),
              title: Text("Type: ${userTestType ?? 'N/A'}"),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text("Logout"),
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                      (route) => false,
                );
              },
            ),
          ],
        ),
      ),
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white54),
        title: const Text(
          "TEST FIELDS",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.black54,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white54),
            onPressed: () async {
              setState(() {
                isLoading = true;
              });
              await _loadUserData();
            },
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset('asset/images/bg.svg', fit: BoxFit.cover),
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : errorMessage.isNotEmpty
              ? Center(
            child: Text(
              "${errorMessage} check yor internet connection the refresh the screen",
              style: const TextStyle(color: Colors.white, fontSize: 16),
              textAlign: TextAlign.center,
            ),
          )
              : StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('categories')
                .where('testOption.type', isEqualTo: userTestType)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text('Error: ${snapshot.error}',
                      style: const TextStyle(color: Colors.white)),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) {
                return const Center(
                    child: Text('No categories found',
                        style: TextStyle(color: Colors.white)));
              }
              return Stack(
                children: [
                  Positioned.fill(
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(6),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.8,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        final category = {
                          'id': docs[index].id,
                          'title': data['title'],
                          'subtitle': data['subtitle'],
                          'startTime': data['startTime'],
                          'endTime': data['endTime'],
                          'isLive': data['isLive'] ?? false,
                          'duration': data['duration'],
                          'testOption': data['testOption'],
                        };
                        final DateTime startTime =
                            (category['startTime'] as Timestamp?)?.toDate() ?? DateTime.now();
                        final DateTime endTime =
                            (category['endTime'] as Timestamp?)?.toDate() ?? DateTime.now();
                        final DateTime now = DateTime.now();
                        final bool quizNotStarted = now.isBefore(startTime);
                        final bool quizInProgress = now.isAfter(startTime) && now.isBefore(endTime);
                        final bool quizEnded = now.isAfter(endTime);
                        final bool canTap = quizInProgress;

                        Widget timerWidget;
                        if (quizNotStarted) {
                          timerWidget = CountdownTimerWidget(
                            targetTime: startTime,
                            prefix: "Starts in: ",
                            onComplete: () async {
                              setState(() {
                                _isRefreshing = true;
                              });
                              await Future.delayed(const Duration(seconds: 2));
                              // Removed _loadCategories call since using StreamBuilder
                              setState(() {
                                _isRefreshing = false;
                              });
                            },
                          );
                        } else if (quizInProgress) {
                          timerWidget = CountdownTimerWidget(
                            targetTime: endTime,
                            prefix: "Remaining: ",
                            onComplete: () async {
                              setState(() {
                                _isRefreshing = true;
                              });
                              await Future.delayed(const Duration(seconds: 2));
                              // Removed _loadCategories call since using StreamBuilder
                              setState(() {
                                _isRefreshing = false;
                              });
                            },
                          );
                        } else {
                          timerWidget = const Text(
                            "Quiz live soon",
                            style: TextStyle(color: Colors.grey),
                          );
                        }

                        Widget liveBadge = quizInProgress
                            ? Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              "LIVE",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                            : Container();

                        return GestureDetector(
                          onTap: () {
                            handleQuizTap(
                              category,
                              canTap,
                              quizNotStarted,
                              quizEnded,
                            );
                          },
                          child: Card(
                            elevation: 5,
                            color: Colors.black38,
                            child: Stack(
                              children: [
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const SizedBox(height: 2),
                                    Text(
                                      category['title'],
                                      textDirection: TextDirection.ltr,
                                      maxLines: 2,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Padding(
                                      padding: const EdgeInsets.only(left: 3, right: 3),
                                      child: Text(
                                        category['subtitle'],
                                        textDirection: TextDirection.ltr,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),

                                    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++//
                                    //                                   Fee Bill
                                    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++//

                                    const SizedBox(height: 3),
                                    timerWidget,
                                    const SizedBox(height: 20),
                                    // Button to generate the bill.
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        fixedSize: const Size(100, 30),
                                        elevation: 2,
                                        backgroundColor: Colors.blue,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                      onPressed: () {
                                        var selectedCategory = category;
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => BillPage(
                                              categoryId: selectedCategory['id'],
                                              userId: widget.userId,
                                            ),
                                          ),
                                        );
                                      },
                                      child: const Text(
                                        "Fee Bill",
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ),
                                    //+++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++//
                                    //                                     End
                                    //++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++//
                                  ],
                                ),
                                liveBadge,
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (_isRefreshing)
                    const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class CountdownTimerWidget extends StatefulWidget {
  final DateTime targetTime;
  final String prefix;
  final VoidCallback? onComplete;
  const CountdownTimerWidget({
    Key? key,
    required this.targetTime,
    required this.prefix,
    this.onComplete,
  }) : super(key: key);

  @override
  _CountdownTimerWidgetState createState() => _CountdownTimerWidgetState();
}

class _CountdownTimerWidgetState extends State<CountdownTimerWidget> {
  late Timer _timer;
  Duration remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    remaining = widget.targetTime.difference(DateTime.now());
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        remaining = widget.targetTime.difference(DateTime.now());
        if (remaining.inSeconds <= 0) {
          _timer.cancel();
          if (widget.onComplete != null) {
            widget.onComplete!();
          }
        }
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    int days = duration.inDays;
    int hours = duration.inHours.remainder(24);
    int minutes = duration.inMinutes.remainder(60);
    int seconds = duration.inSeconds.remainder(60);
    return "${twoDigits(days)}:${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}";
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          "DD:HH:MM:SS",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
        ),
        Text(
          "${widget.prefix}${formatDuration(remaining)}",
          style: const TextStyle(color: Colors.red),
        ),
      ],
    );
  }
}

String formatDuration(Duration duration) {
  String twoDigits(int n) => n.toString().padLeft(2, '0');
  int days = duration.inDays;
  int hours = duration.inHours.remainder(24);
  int minutes = duration.inMinutes.remainder(60);
  int seconds = duration.inSeconds.remainder(60);
  return "${twoDigits(days)}:${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}";
}
