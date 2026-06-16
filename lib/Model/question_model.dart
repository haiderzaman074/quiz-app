import 'package:cloud_firestore/cloud_firestore.dart';

class Question {
  final String question; // The question text
  final List<String> options; // List of options
  final int answer; // Correct answer index
  final String category; // Category of the question
  final String categoryId; // Category document ID
  final String id; // Document ID from Firestore
  int? selectedAnswer; // User's selected answer (nullable)

  Question({
    required this.question,
    required this.options,
    required this.answer,
    required this.category,
    required this.categoryId,
    required this.id,
    this.selectedAnswer,
  });

  // Getter to match your QuizScreen code.
  int get correctAnswer => answer;

  // Convert Question to JSON.
  Map<String, dynamic> toJson() {
    return {
      "question": question,
      "options": options,
      "answer": answer,
      "category": category,
      "categoryId": categoryId,
      "id": id,
      "selectedAnswer": selectedAnswer,
    };
  }

  // Create Question from JSON.
  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      question: json["question"] ?? '',
      options: json["options"] != null ? List<String>.from(json["options"]) : [],
      answer: json["answer"] ?? 0,
      category: json["category"] ?? '',
      categoryId: json["categoryId"] ?? '',
      id: json["id"] ?? '',
      selectedAnswer: json["selectedAnswer"],
    );
  }

  // Create Question from Firestore DocumentSnapshot.
  factory Question.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Question(
      question: data["question"] ?? '',
      options: data["options"] != null ? List<String>.from(data["options"]) : [],
      answer: data["answer"] ?? 0,
      category: data["category"] ?? '',
      categoryId: data["categoryId"] ?? '',
      id: doc.id,
      selectedAnswer: data["selectedAnswer"],
    );
  }
}
