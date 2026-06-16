import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // For input formatters
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import '../Authentication/login_screen.dart';
import '../Authentication/signup_screen.dart' show SignupScreen;
import 'Faculty Authentication/faculty_signup.dart';
import 'admin_add_quiz.dart';
import 'adminquizListscreen.dart';
import 'adminuserlistscreen.dart';
import 'create_fields.dart';
import 'score_table.dart';
import 'show_fields.dart';


class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _subtitleController = TextEditingController();
  // Controller for test duration.
  final TextEditingController _durationController = TextEditingController();
  // New controller for payment amount.
  final TextEditingController _paymentController = TextEditingController();

  // For test types fetched from Firestore.
  List<String> testTypes = [];
  String? selectedTestType; // Holds the selected test type.

  // State variables for data loading.
  bool isLoading = false;
  String errorMessage = "";

  // Controls the expandable FAB menu.
  bool _isFabExpanded = false;

  @override
  void initState() {
    super.initState();
    _loadTestTypes();
  }

  // Function to notify live quiz via EmailJS.
  Future<void> _notifyLiveQuiz() async {
    try {
      // Find a live quiz category.
      QuerySnapshot snapshot = await _firestore
          .collection('categories')
          .where('isLive', isEqualTo: true)
          .get();
      if (snapshot.docs.isNotEmpty) {
        Map<String, dynamic> quizData =
        snapshot.docs.first.data() as Map<String, dynamic>;
        await _sendEmailNotifications(quizData);
      } else {
        Fluttertoast.showToast(msg: "No live quiz category found.");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error notifying live quiz: $e");
    }
  }

  // Send email notifications using EmailJS.
  Future<void> _sendEmailNotifications(Map<String, dynamic> quizData) async {
    try {
      // Get all users' emails.
      QuerySnapshot usersSnapshot = await _firestore.collection('users').get();
      List<String> emails = [];
      for (var doc in usersSnapshot.docs) {
        if (doc['email'] != null) {
          emails.add(doc['email'] as String);
        }
      }

      // EmailJS configuration with sample "real" data.
      const serviceId = 'service_abc123';
      const templateId = 'template_def456';
      const userId = 'user_xyz789';
      const url = 'https://api.emailjs.com/api/v1.0/email/send';

      // Format start time.
      DateTime startTime = (quizData['startTime'] as Timestamp).toDate();
      String formattedTime =
          "${startTime.day}/${startTime.month}/${startTime.year} "
          "${startTime.hour}:${startTime.minute.toString().padLeft(2, '0')}";

      // Send emails to each user.
      for (String email in emails) {
        final response = await http.post(
          Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'service_id': serviceId,
            'template_id': templateId,
            'user_id': userId,
            'template_params': {
              'user_email': email,
              'quiz_title': quizData['title'] ?? 'New Quiz',
              'quiz_subtitle': quizData['subtitle'] ?? '',
              'start_time': formattedTime,
              'company_name': 'My Quiz App',
            },
          }),
        );
        if (response.statusCode != 200) {
          print('Failed to send email to $email: ${response.body}');
        }
      }

      Fluttertoast.showToast(
          msg: "Email notifications sent to ${emails.length} users");
    } catch (e) {
      Fluttertoast.showToast(msg: "Error sending emails: $e");
    }
  }

  // Fetches available test types from the "test_types" collection.
  Future<void> _loadTestTypes() async {
    try {
      QuerySnapshot snapshot = await _firestore.collection('test_types').get();
      Set<String> typeSet = {};
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        if (data.containsKey('type')) {
          typeSet.add(data['type'].toString());
        }
      }
      setState(() {
        testTypes = typeSet.toList();
        if (testTypes.isNotEmpty && selectedTestType == null) {
          selectedTestType = testTypes.first;
        }
      });
    } catch (e) {
      Fluttertoast.showToast(msg: "Error loading test types: $e");
      setState(() {
        testTypes = ['Test Name'];
        selectedTestType = testTypes.first;
      });
    }
  }

  // Helper method to pick a DateTime.
  Future<DateTime?> _pickDateTime(BuildContext context) async {
    DateTime? date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (date == null) return null;
    TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _loadUserData() async {
    setState(() {
      isLoading = true;
    });
    // Simulate a refresh delay. Replace with your actual data fetching.
    await Future.delayed(const Duration(seconds: 1));
    setState(() {
      isLoading = false;
    });
  }

  // Method to delete a category and its associated questions.
  Future<void> _deleteCategoryWithQuestions(String categoryId) async {
    try {
      var questionSnapshot = await _firestore
          .collection('questions')
          .where('categoryId', isEqualTo: categoryId)
          .get();
      for (var doc in questionSnapshot.docs) {
        await _firestore.collection('questions').doc(doc.id).delete();
      }
      await _firestore.collection('categories').doc(categoryId).delete();
      Fluttertoast.showToast(
          msg: 'Category and associated questions deleted successfully');
    } catch (e) {
      Fluttertoast.showToast(
          msg: 'Error deleting category or questions: $e');
    }
  }

  // Show the Add Category dialog.
  void _showAddCategoryDialog(BuildContext context) {
    DateTime? selectedStartTime;
    DateTime? selectedEndTime;
    String? dialogSelectedTestType = selectedTestType;
    final TextEditingController _passwordController = TextEditingController();
    // Create a local controller for payment.
    final TextEditingController _paymentControllerLocal = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(builder: (context, setStateDialog) {
          return AlertDialog(
            title: const Text("Add Quiz Category"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(hintText: "Category Title"),
                  ),
                  TextFormField(
                    controller: _subtitleController,
                    decoration: const InputDecoration(hintText: "Category Subtitle"),
                  ),
                  TextFormField(
                    controller: _durationController,
                    decoration: const InputDecoration(
                      hintText: "Test Duration (in minutes)",
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  // Payment Amount Field
                  TextFormField(
                    controller: _paymentControllerLocal,
                    decoration: const InputDecoration(
                      hintText: "Payment Amount (Pkr)",
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d*'))
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: dialogSelectedTestType,
                    decoration: const InputDecoration(
                      labelText: "Select Test Type",
                    ),
                    items: testTypes.map((String type) {
                      return DropdownMenuItem<String>(
                        value: type,
                        child: Text(type),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setStateDialog(() {
                        dialogSelectedTestType = value;
                      });
                    },
                    validator: (value) => value == null ? 'Select Test Type' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordController,
                    decoration: const InputDecoration(
                      labelText: "Category Password (4 digits)",
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Password required';
                      }
                      if (!RegExp(r'^\d{4}$').hasMatch(value)) {
                        return 'Enter exactly 4 digits';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () async {
                      final picked = await _pickDateTime(context);
                      if (picked != null) {
                        setStateDialog(() {
                          selectedStartTime = picked;
                        });
                      }
                    },
                    child: Text(selectedStartTime == null
                        ? 'Pick Start Time'
                        : 'Start: ${selectedStartTime.toString()}'),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () async {
                      final picked = await _pickDateTime(context);
                      if (picked != null) {
                        setStateDialog(() {
                          selectedEndTime = picked;
                        });
                      }
                    },
                    child: Text(selectedEndTime == null
                        ? 'Pick End Time'
                        : 'End: ${selectedEndTime.toString()}'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  // Validate all fields.
                  if (_titleController.text.isEmpty ||
                      _subtitleController.text.isEmpty ||
                      _durationController.text.isEmpty ||
                      dialogSelectedTestType == null ||
                      selectedStartTime == null ||
                      selectedEndTime == null ||
                      _passwordController.text.isEmpty ||
                      _paymentControllerLocal.text.isEmpty) {
                    Fluttertoast.showToast(
                        msg:
                        "Please fill in all fields including duration, test type, payment, password, start and end times");
                    return;
                  }
                  int? duration = int.tryParse(_durationController.text);
                  if (duration == null || duration <= 0) {
                    Fluttertoast.showToast(
                        msg: "Please enter a valid test duration in minutes");
                    return;
                  }
                  double? payment = double.tryParse(_paymentControllerLocal.text);
                  if (payment == null || payment < 0) {
                    Fluttertoast.showToast(
                        msg: "Please enter a valid payment amount");
                    return;
                  }
                  if (selectedStartTime!.isAfter(selectedEndTime!)) {
                    Fluttertoast.showToast(
                        msg: "Start time must be before End time");
                    return;
                  }
                  // Save the category including the payment field.
                  await _firestore.collection('categories').add({
                    'title': _titleController.text,
                    'subtitle': _subtitleController.text,
                    'duration': duration,
                    'payment': payment,
                    'testOption': {
                      'type': dialogSelectedTestType,
                      'password': _passwordController.text,
                    },
                    'startTime': Timestamp.fromDate(selectedStartTime!),
                    'endTime': Timestamp.fromDate(selectedEndTime!),
                    'isLive': true,
                    'createdAt': FieldValue.serverTimestamp(),
                  });
                  _titleController.clear();
                  _subtitleController.clear();
                  _durationController.clear();
                  _paymentControllerLocal.clear();
                  _passwordController.clear();
                  Navigator.pop(context);
                  Fluttertoast.showToast(msg: 'Category Added Successfully');
                },
                child: const Text('Add'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          );
        });
      },
    );
  }

//====================================================================================//
  //===================>   _showEditCategoryDialog     <==============================//
//====================================================================================//

  // Show Edit Category dialog with payment field.
  void _showEditCategoryDialog(
      BuildContext context, QueryDocumentSnapshot category) {
    final TextEditingController editTitleController =
    TextEditingController(text: category['title']);
    final TextEditingController editSubtitleController =
    TextEditingController(text: category['subtitle']);
    final TextEditingController editDurationController =
    TextEditingController(
      text: category.data().toString().contains('duration')
          ? category['duration'].toString()
          : '',
    );
    // New controller for payment in edit dialog.
    final TextEditingController editPaymentController =
    TextEditingController(
        text: category.data().toString().contains('payment')
            ? category['payment'].toString()
            : '');
    Map<String, dynamic>? existingTestOption =
    category['testOption'] as Map<String, dynamic>?;
    String selectedTypeLocal = existingTestOption != null
        ? existingTestOption['type']?.toString() ?? ""
        : "";
    final TextEditingController editPasswordController =
    TextEditingController(
        text: existingTestOption != null
            ? existingTestOption['password']?.toString() ?? ""
            : "");

    DateTime? selectedStartTime;
    DateTime? selectedEndTime;
    final data = category.data() as Map<String, dynamic>;
    if (data.containsKey('startTime') && data['startTime'] != null) {
      selectedStartTime = (data['startTime'] as Timestamp).toDate();
    }
    if (data.containsKey('endTime') && data['endTime'] != null) {
      selectedEndTime = (data['endTime'] as Timestamp).toDate();
    }
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(builder: (context, setStateDialog) {
          return AlertDialog(
            title: const Text("Edit Quiz Category"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: editTitleController,
                    decoration:
                    const InputDecoration(hintText: "Category Title"),
                  ),
                  TextFormField(
                    controller: editSubtitleController,
                    decoration:
                    const InputDecoration(hintText: "Category Subtitle"),
                  ),
                  TextFormField(
                    controller: editDurationController,
                    decoration: const InputDecoration(
                        hintText: "Test Duration (in minutes)"),
                    keyboardType: TextInputType.number,
                  ),
                  // Payment field in edit dialog.
                  TextFormField(
                    controller: editPaymentController,
                    decoration: const InputDecoration(
                      hintText: "Payment Amount (pkr)",
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d*'))
                    ],
                  ),
                  DropdownButtonFormField<String>(
                    value: selectedTypeLocal.isNotEmpty ? selectedTypeLocal : null,
                    decoration: const InputDecoration(
                      labelText: "Select Test Type",
                    ),
                    items: testTypes.map((String type) {
                      return DropdownMenuItem<String>(
                        value: type,
                        child: Text(type),
                      );
                    }).toList(),
                    onChanged: (newValue) {
                      setStateDialog(() {
                        selectedTypeLocal = newValue!;
                      });
                    },
                  ),
                  TextFormField(
                    controller: editPasswordController,
                    decoration: const InputDecoration(
                      labelText: "Category Password (4 digits)",
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Password required';
                      }
                      if (!RegExp(r'^\d{4}$').hasMatch(value)) {
                        return 'Enter exactly 4 digits';
                      }
                      return null;
                    },
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      final picked = await _pickDateTime(context);
                      if (picked != null) {
                        setStateDialog(() {
                          selectedStartTime = picked;
                        });
                      }
                    },
                    child: Text(selectedStartTime == null
                        ? 'Pick Start Time'
                        : 'Start: ${selectedStartTime.toString()}'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      final picked = await _pickDateTime(context);
                      if (picked != null) {
                        setStateDialog(() {
                          selectedEndTime = picked;
                        });
                      }
                    },
                    child: Text(selectedEndTime == null
                        ? 'Pick End Time'
                        : 'End: ${selectedEndTime.toString()}'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  int? duration = int.tryParse(editDurationController.text);
                  if (duration == null || duration <= 0) {
                    Fluttertoast.showToast(
                        msg: "Please enter a valid test duration in minutes");
                    return;
                  }
                  double? payment = double.tryParse(editPaymentController.text);
                  if (payment == null || payment < 0) {
                    Fluttertoast.showToast(
                        msg: "Please enter a valid payment amount");
                    return;
                  }
                  try {
                    await _firestore.collection('categories').doc(category.id).update({
                      'title': editTitleController.text,
                      'subtitle': editSubtitleController.text,
                      'duration': duration,
                      'payment': payment,
                      'testOption': {
                        'type': selectedTypeLocal,
                        'password': editPasswordController.text,
                      },
                      'startTime': selectedStartTime != null ? Timestamp.fromDate(selectedStartTime!) : null,
                      'endTime': selectedEndTime != null ? Timestamp.fromDate(selectedEndTime!) : null,
                    });
                    Navigator.pop(context);
                    Fluttertoast.showToast(msg: 'Category Updated Successfully');
                  } catch (e) {
                    Fluttertoast.showToast(msg: 'Error updating category: $e');
                  }
                },
                child: const Text('Update'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          );
        });
      },
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _durationController.dispose();
    _paymentController.dispose();
    super.dispose();
  }

  // Formats a Duration as MM:SS.
  String formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    int minutes = duration.inMinutes;
    int seconds = duration.inSeconds % 60;
    return "${twoDigits(minutes)}:${twoDigits(seconds)}";
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('categories').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        // Group categories by their test type from testOption.type.
        Map<String, List<QueryDocumentSnapshot>> groupedCategories = {};
        for (var doc in snapshot.data!.docs) {
          final data = doc.data() as Map<String, dynamic>;
          String type = "";
          if (data.containsKey('testOption') &&
              data['testOption'] is Map &&
              (data['testOption'] as Map).containsKey('type')) {
            type = (data['testOption'] as Map)['type'].toString();
          } else {
            type = "Uncategorized";
          }
          if (groupedCategories.containsKey(type)) {
            groupedCategories[type]!.add(doc);
          } else {
            groupedCategories[type] = [doc];
          }
        }
        List<String> groups = groupedCategories.keys.toList();
        groups.sort();

        //=========================================================================//
        //=========================>  Scaffold Design Start  <=====================//
        //=========================================================================//

        return DefaultTabController(
          length: groups.length,
          child: Scaffold(
            appBar: AppBar(
              title: const Text("Dashboard"),
              centerTitle: true,
              bottom: TabBar(
                dividerColor: Colors.black54,
                physics: BouncingScrollPhysics(),
                isScrollable: true,
                tabs: groups.map((group) => Tab(text: group)).toList(),
              ),
              actions: [
                IconButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AdminUserListScreen()),
                    );
                  },
                  icon: const Icon(Icons.manage_accounts),
                ),
                IconButton(
                  icon: const Icon(Icons.campaign),
                  tooltip: 'Notify all users about live quiz',
                  onPressed: _notifyLiveQuiz,
                ),
                IconButton(
                  icon: const Icon(Icons.logout_outlined, color: Colors.black),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const LoginScreen()),
                    );
                  },
                ),
              ],
            ),
            body: Padding(
              padding: const EdgeInsets.all(8.0),
              child: TabBarView(
                children: groups.map((group) {
                  List<QueryDocumentSnapshot> groupCategories = groupedCategories[group]!;
                  return ListView.builder(
                    itemCount: groupCategories.length,
                    itemBuilder: (context, index) {
                      final category = groupCategories[index];
                      final data = category.data() as Map<String, dynamic>;
                      return Card(
                        elevation: 2,
                        color: Colors.grey,
                        child: Padding(
                          padding: const EdgeInsets.all(2.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blue),
                                    onPressed: () {
                                      _showEditCategoryDialog(context, category);
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () async {
                                      await _deleteCategoryWithQuestions(category.id);
                                    },
                                  ),
                                  ElevatedButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => AdminQuestionListScreen(
                                            categoryId: category.id,
                                            quizCategory: data['title'] ?? '',
                                          ),
                                        ),
                                      );
                                    },
                                    child: const Text('See Question')),
                                  SizedBox(width: 2,),
                                  ElevatedButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => Admin_Add_Question(
                                            quizCategory: data['title'] ?? '',
                                            categoryId: category.id,
                                          ),
                                        ),
                                      );
                                    },
                                    child: const Text('Add Question'),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    data['title'] ?? '',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                                  ),
                                  Text(
                                    data['subtitle'] ?? '',
                                    style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                                  ),
                                  Text("Option: ${data['testOption'] != null ? 'Type: ${data['testOption']['type']}' : 'N/A'}"),
                                  if (data.containsKey('duration'))
                                    Text("Test Duration: ${data['duration']} minutes"),
                                  if (data.containsKey('payment'))
                                    Text("Payment: \ RS : ${data['payment']}"),
                                  if (data.containsKey('startTime') && data['startTime'] != null)
                                    Text("Live from: ${((data['startTime'] as Timestamp).toDate()).toString()}"),
                                  if (data.containsKey('endTime') && data['endTime'] != null)
                                    Text("Live until: ${((data['endTime'] as Timestamp).toDate()).toString()}"),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }).toList(),
              ),
            ),

            //====================================================================================//
            //=====================>     floatingActionButton       <=============================//
            //====================================================================================//

            // Expandable Floating Action Button menu.
            floatingActionButton: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (_isFabExpanded) ...[
                  FloatingActionButton(
                    heroTag: 'addCategory',
                    onPressed: () => _showAddCategoryDialog(context),
                    child: const Icon(Icons.add),
                    tooltip: 'Add Category',
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton(
                    heroTag: 'Show Fields',
                    onPressed: () async {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ShowFields()),
                      );
                    },
                    child: const Icon(Icons.category),
                    tooltip: 'Show Fields',
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton(
                    heroTag: 'create Faculty Account',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const FacultySignupScreen(),
                        ),
                      );
                    },
                    child: const Icon(Icons.people_alt),
                    tooltip: 'Result',
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton(
                    heroTag: 'createUserAccount',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SignupScreen(),
                        ),
                      );
                    },
                    child: const Icon(Icons.person_add),
                    tooltip: 'Result',
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton(
                    heroTag: 'Results',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const QuizResultsTable()),
                      );
                    },
                    child: Image(
                        height: 25,
                        image: AssetImage('asset/images/credit_score.png',)),
                    tooltip: 'See Results',
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton(
                    heroTag: 'createField',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const CreateFieldScreen()),
                      );
                    },
                    child: const Icon(Icons.file_copy_rounded),
                    tooltip: 'Create Test Type',
                  ),
                  const SizedBox(height: 10),
                ],
                FloatingActionButton(
                  heroTag: 'toggleMenu',
                  onPressed: () {
                    setState(() {
                      _isFabExpanded = !_isFabExpanded;
                    });
                  },
                  child: Icon(_isFabExpanded ? Icons.close : Icons.menu),
                  tooltip: 'Menu',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

//====================================================================================//
//============================> Scaffold ended  <=====================================//
//====================================================================================//



//====================================================================================//
//=====================> new class CountdownTimerWidget <=============================//
//====================================================================================//

//
// CountdownTimerWidget: Displays a countdown timer for a given target time.
//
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
    int minutes = duration.inMinutes.abs();
    int seconds = duration.inSeconds.abs() % 60;
    return "${twoDigits(minutes)}:${twoDigits(seconds)}";
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      "${widget.prefix}${formatDuration(remaining)}",
      style: const TextStyle(color: Colors.red),
    );
  }
}
