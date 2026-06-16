import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

class CreateFieldScreen extends StatefulWidget {
  const CreateFieldScreen({super.key});

  @override
  _CreateFieldScreenState createState() => _CreateFieldScreenState();
}

class _CreateFieldScreenState extends State<CreateFieldScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controller for entering the test type.
  final TextEditingController _typeController = TextEditingController();

  Future<void> _createField() async {
    if (_formKey.currentState!.validate()) {
      try {
        String testType = _typeController.text.trim();

        // Directly store the test type into Firestore in the "test_types" collection.
        await FirebaseFirestore.instance.collection('test_types').add({
          'type': testType,
          'createdAt': FieldValue.serverTimestamp(),
        });

        Fluttertoast.showToast(msg: "Test type stored successfully!");
        Navigator.pop(context);
      } catch (e) {
        Fluttertoast.showToast(msg: "Error storing test type: $e");
      }
    }
  }

  @override
  void dispose() {
    _typeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Create Test Type"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const SizedBox(height: 16),
              TextFormField(
                controller: _typeController,
                decoration: const InputDecoration(
                  labelText: "Test Type",
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                value == null || value.isEmpty ? "Enter test type" : null,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _createField,
                child: const Text("Create Field"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
