import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:fluttertoast/fluttertoast.dart';

class PersonalDetailsScreen extends StatefulWidget {
  final String userId;
  const PersonalDetailsScreen({Key? key, required this.userId}) : super(key: key);

  @override
  _PersonalDetailsScreenState createState() => _PersonalDetailsScreenState();
}

class _PersonalDetailsScreenState extends State<PersonalDetailsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _formKey = GlobalKey<FormState>();

  // Controllers for fixed fields (read-only).
  TextEditingController nameController = TextEditingController();
  TextEditingController emailController = TextEditingController();
  TextEditingController accountTypeController = TextEditingController();

  // Controllers for additional editable fields.
  TextEditingController cnicController = TextEditingController();
  TextEditingController mobileController = TextEditingController();
  TextEditingController fatherController = TextEditingController();
  TextEditingController dobController = TextEditingController();

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    debugPrint("PersonalDetailsScreen initiated with userId: '${widget.userId}'");
    _loadUserData();
  }

  /// Loads the user details from the Firestore "users" collection.
  Future<void> _loadUserData() async {
    try {
      DocumentSnapshot userDoc =
      await _firestore.collection('users').doc(widget.userId).get();
      if (userDoc.exists && userDoc.data() != null) {
        final data = userDoc.data() as Map<String, dynamic>;
        // These fields are fixed and read-only.
        nameController.text = data['name'] ?? '';
        emailController.text = data['email'] ?? '';
        accountTypeController.text = data['type'] ?? '';
        // Load additional fields.
        cnicController.text = data['cnic'] ?? '';
        mobileController.text = data['mobile'] ?? '';
        fatherController.text = data['father'] ?? '';
        dobController.text = data['dob'] ?? '';
      }
    } catch (e) {
      debugPrint("Error loading user data: $e");
      Fluttertoast.showToast(msg: "Error loading details: $e");
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  /// Updates the user details in the Firestore "users" collection.
  /// Note: The fixed fields (name, email, type) are not updated.
  Future<void> _updateUserData() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.userId.trim().isEmpty) {
      Fluttertoast.showToast(msg: "User ID is empty. Cannot update details.");
      return;
    }
    try {
      await _firestore.collection('users').doc(widget.userId).update({
        // Only update editable fields.
        'cnic': cnicController.text.trim(),
        'mobile': mobileController.text.trim(),
        'father': fatherController.text.trim(),
        'dob': dobController.text.trim(),
      });
      Fluttertoast.showToast(msg: "Details updated successfully!");
      Navigator.pop(context);
    } catch (e) {
      debugPrint("Error updating details: $e");
      Fluttertoast.showToast(msg: "Error updating details: $e");
    }
  }

  /// Opens a date picker to select a date of birth.
  Future<void> _selectDate() async {
    DateTime initialDate = DateTime.now();
    try {
      if (dobController.text.isNotEmpty) {
        initialDate = DateTime.parse(dobController.text);
      }
    } catch (e) {
      initialDate = DateTime.now();
    }
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        dobController.text =
        "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        iconTheme: const IconThemeData(color: Colors.white54),
        title: const Text("Personal Details",
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.black87,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset('asset/images/bg.svg', fit: BoxFit.cover),
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: ListView(
                children: [
                  // Fixed fields (read-only).
                  TextFormField(
                    controller: nameController,
                    readOnly: true,
                    style: const TextStyle(color: Colors.white54),
                    decoration: InputDecoration(
                      labelText: "Name",
                      hintStyle: const TextStyle(color: Colors.white54),
                      labelStyle: const TextStyle(color: Colors.white54),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Colors.blue),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: fatherController,
                    style: const TextStyle(color: Colors.white54),
                    decoration: InputDecoration(
                      labelText: "Father Name",
                      hintStyle: const TextStyle(color: Colors.white54),
                      labelStyle: const TextStyle(color: Colors.white54),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Colors.blue),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: emailController,
                    readOnly: true,
                    style: const TextStyle(color: Colors.white54),
                    decoration: InputDecoration(
                      labelText: "Email",
                      hintStyle: const TextStyle(color: Colors.white54),
                      labelStyle: const TextStyle(color: Colors.white54),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Colors.blue),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: accountTypeController,
                    readOnly: true,
                    style: const TextStyle(color: Colors.white54),
                    decoration: InputDecoration(
                      labelText: "Account Type",
                      hintStyle: const TextStyle(color: Colors.white54),
                      labelStyle: const TextStyle(color: Colors.white54),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Colors.blue),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Editable fields.
                  TextFormField(
                    controller: cnicController,
                    style: const TextStyle(color: Colors.white54),
                    decoration: InputDecoration(
                      labelText: "CNIC Number",
                      hintStyle: const TextStyle(color: Colors.white54),
                      labelStyle: const TextStyle(color: Colors.white54),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Colors.blue),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Colors.grey),
                      ),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Enter your CNIC number";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: mobileController,
                    style: const TextStyle(color: Colors.white54),
                    decoration: InputDecoration(
                      labelText: "Mobile Number",
                      hintStyle: const TextStyle(color: Colors.white54),
                      labelStyle: const TextStyle(color: Colors.white54),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Colors.blue),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Colors.grey),
                      ),
                    ),
                    keyboardType: TextInputType.phone,
                    validator: (value) => value!.isEmpty ? "Enter your mobile number" : null,
                  ),
                  const SizedBox(height: 8),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: dobController,
                    style: const TextStyle(color: Colors.white54),
                    decoration: InputDecoration(
                      labelText: "Date of Birth",
                      hintStyle: const TextStyle(color: Colors.white54),
                      labelStyle: const TextStyle(color: Colors.white54),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Colors.blue),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(color: Colors.grey),
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.calendar_today),
                        onPressed: _selectDate,
                      ),
                    ),
                    readOnly: true,
                    validator: (value) => value!.isEmpty ? "Select your date of birth" : null,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                    onPressed: _updateUserData,
                    child: const Text("Save Details", style: TextStyle(color: Colors.white)),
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
