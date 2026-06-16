import 'dart:math';

class QuestionModel {
  final String question;
  final List<String> options;
  final int answer; // Correct answer index
  final String category;
  final String categoryId;
  final String id;

  QuestionModel({
    required this.question,
    required this.options,
    required this.answer,
    required this.category,
    required this.categoryId,
    required this.id,
  });

  // Convert QuestionModel to Map for Firestore or JSON storage
  Map<String, dynamic> toMap() {
    return {
      'question': question,
      'options': options,
      'answer': answer,
      'category': category,
      'categoryId': categoryId,
      'id': id,
    };
  }

  // Create a QuestionModel from Map
  factory QuestionModel.fromMap(Map<String, dynamic> map) {
    return QuestionModel(
      question: map['question'],
      options: List<String>.from(map['options']),
      answer: map['answer'] ?? Random().nextInt(4),
      category: map['category'],
      categoryId: map['categoryId'],
      id: map['id'],
    );
  }
}
