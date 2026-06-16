import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:csv/csv.dart'; // CSV package import
import '../Model/question_model.dart';

class Admin_Add_Question extends StatefulWidget {
  final String quizCategory;
  final String categoryId;

  const Admin_Add_Question({super.key,
    required this.quizCategory,
    required this.categoryId});

  @override
  _Admin_Add_QuestionState createState() => _Admin_Add_QuestionState();
}

class _Admin_Add_QuestionState extends State<Admin_Add_Question> {
  final TextEditingController questionController = TextEditingController();
  final List<TextEditingController> optionControllers =
  List.generate(4, (index) => TextEditingController());
  final TextEditingController correctAnswerController = TextEditingController();

  double progress = 0.0; // Variable to track progress

  // Updated parser that normalizes line endings and trims extra spaces for .txt file
  // (This function is no longer used because TXT upload is removed)
  List<Map<String, dynamic>> parseQuestions(String fileContent) {
    List<Map<String, dynamic>> questions = [];

    String normalizedContent = fileContent.replaceAll("\r\n", "\n");
    List<String> blocks = normalizedContent.split("\n\n");

    for (String block in blocks) {
      if (block.trim().isEmpty) continue;

      List<String> lines = block.split("\n");
      String? questionText;
      List<String> options = List.filled(4, '');
      int? answer;

      for (String line in lines) {
        String trimmedLine = line.trim();
        if (trimmedLine.toLowerCase().startsWith("question:")) {
          questionText = trimmedLine.substring("question:".length).trim();
        } else if (trimmedLine.toLowerCase().startsWith("option1:")) {
          options[0] = trimmedLine.substring("option1:".length).trim();
        } else if (trimmedLine.toLowerCase().startsWith("option2:")) {
          options[1] = trimmedLine.substring("option2:".length).trim();
        } else if (trimmedLine.toLowerCase().startsWith("option3:")) {
          options[2] = trimmedLine.substring("option3:".length).trim();
        } else if (trimmedLine.toLowerCase().startsWith("option4:")) {
          options[3] = trimmedLine.substring("option4:".length).trim();
        } else if (trimmedLine.toLowerCase().startsWith("answer:")) {
          answer = int.tryParse(trimmedLine.substring("answer:".length).trim());
        }
      }
      if (questionText != null &&
          options.every((opt) => opt.isNotEmpty) &&
          answer != null) {
        questions.add({
          'question': questionText,
          'options': options,
          'answer': answer,
        });
      }
    }
    return questions;
  }

  // Helper method to add a single question to Firestore.
  Future<void> addQuestionToFirestore(String questionText, List<String> options, int correctAnswer) async {
    await FirebaseFirestore.instance.collection('questions').add({
      'category': widget.quizCategory,
      'question': questionText,
      'options': options,
      'answer': correctAnswer,
      'categoryId': widget.categoryId,
    });
  }

  // Method to update progress.
  void updateProgress(int current, int total) {
    setState(() {
      progress = current / total;
    });
  }

  // Add question manually from text fields.
  void addQuestionManually() async {
    final String questionText = questionController.text;
    final List<String> options = optionControllers.map((controller) => controller.text).toList();
    final int correctAnswer = int.tryParse(correctAnswerController.text) ?? 0;

    await addQuestionToFirestore(questionText, options, correctAnswer);
    Fluttertoast.showToast(msg: "Question Added");

    // Clear fields after adding.
    questionController.clear();
    for (var controller in optionControllers) {
      controller.clear();
    }
    correctAnswerController.clear();
  }

  // CSV File Upload Method (TXT upload removed).
  Future<void> uploadCsvQuestions() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result != null && result.files.single.path != null) {
      File file = File(result.files.single.path!);

      try {
        String content = await file.readAsString(encoding: utf8);
        List<List<dynamic>> rows = CsvToListConverter().convert(content);

        if (rows.isEmpty) {
          Fluttertoast.showToast(msg: "No valid data found in the CSV file");
          return;
        }

        int totalQuestions = rows.length;
        int currentQuestion = 0;

        for (var row in rows) {
          if (row.length < 6) continue;

          // Convert each field to a string using toString()
          String questionText = row[0].toString();
          List<String> options = [
            row[1].toString(),
            row[2].toString(),
            row[3].toString(),
            row[4].toString()
          ];
          int correctAnswer = int.tryParse(row[5].toString()) ?? 0;

          await addQuestionToFirestore(questionText, options, correctAnswer);

          currentQuestion++;
          updateProgress(currentQuestion, totalQuestions);

          if (currentQuestion == totalQuestions) {
            Fluttertoast.showToast(msg: "CSV Questions uploaded successfully!");
          }
        }
      } catch (e) {
        Fluttertoast.showToast(msg: "Error reading CSV file: $e");
      }
    } else {
      Fluttertoast.showToast(msg: "No CSV file selected.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("${widget.quizCategory}"),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              // Manual question entry fields.
              TextFormField(
                controller: questionController,
                decoration: const InputDecoration(labelText: "Question"),
              ),
              for (var i = 0; i < 4; i++)
                TextFormField(
                  controller: optionControllers[i],
                  decoration: InputDecoration(labelText: "Option ${i + 1}"),
                ),
              TextFormField(
                controller: correctAnswerController,
                decoration: const InputDecoration(labelText: "Correct Answer (0-3)"),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  if (questionController.text.isEmpty ||
                      optionControllers.any((controller) => controller.text.isEmpty)) {
                    Fluttertoast.showToast(msg: "All fields are required");
                  } else {
                    addQuestionManually();
                  }
                },
                child: const Text("Add Question"),
              ),
              const SizedBox(height: 20),
              // Removed TXT upload button.
              const SizedBox(height: 20),
              // CSV File Upload Button remains.
              ElevatedButton(
                onPressed: uploadCsvQuestions,
                child: const Text("Upload CSV File"),
              ),
              const SizedBox(height: 20),
              // Progress bar.
              LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: Colors.grey[300],
                color: Colors.blue,
              ),
              const SizedBox(height: 10),
              Text("${(progress * 100).toStringAsFixed(0)}% Uploaded"),
            ],
          ),
        ),
      ),
    );
  }
}
