import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

class AdminQuestionListScreen extends StatelessWidget {
  final String categoryId;
  final String quizCategory;

  const AdminQuestionListScreen({
    Key? key,
    required this.categoryId,
    required this.quizCategory,
  }) : super(key: key);

  void _editQuestion(BuildContext context, DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final questionController = TextEditingController(text: data['question'] ?? '');
    final List<dynamic> optionsData = data['options'] ?? [];
    final List<TextEditingController> optionControllers = List.generate(4, (index) {
      return TextEditingController(
          text: index < optionsData.length ? optionsData[index].toString() : '');
    });
    final correctAnswerController =
    TextEditingController(text: data['answer']?.toString() ?? '0');

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Edit Question"),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: questionController,
                  decoration: const InputDecoration(labelText: "Question"),
                ),
                for (var i = 0; i < 4; i++)
                  TextField(
                    controller: optionControllers[i],
                    decoration: InputDecoration(labelText: "Option ${i + 1}"),
                  ),
                TextField(
                  controller: correctAnswerController,
                  decoration: const InputDecoration(labelText: "Correct Answer (0-3)"),
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                final updatedData = {
                  'question': questionController.text,
                  'options': optionControllers.map((c) => c.text).toList(),
                  'answer': int.tryParse(correctAnswerController.text) ?? 0,
                };

                try {
                  await FirebaseFirestore.instance
                      .collection('questions')
                      .doc(doc.id)
                      .update(updatedData);
                  Fluttertoast.showToast(msg: "Question updated successfully!");
                  Navigator.of(context).pop();
                } catch (e) {
                  Fluttertoast.showToast(msg: "Error updating question: $e");
                }
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }

  void _deleteQuestion(String questionId) async {
    try {
      await FirebaseFirestore.instance.collection('questions').doc(questionId).delete();
      Fluttertoast.showToast(msg: "Question deleted successfully!");
    } catch (e) {
      Fluttertoast.showToast(msg: "Error deleting question: $e");
    }
  }


  void _deleteAllQuestions() async {
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('questions')
          .where('categoryId', isEqualTo: categoryId)
          .get();

      if (querySnapshot.docs.isEmpty) {
        Fluttertoast.showToast(msg: "No questions found for this category.");
        return;
      }

      final batch = FirebaseFirestore.instance.batch();

      for (var doc in querySnapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      Fluttertoast.showToast(msg: "All questions deleted successfully!");
    } catch (e) {
      Fluttertoast.showToast(msg: "Error deleting questions: $e");
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(quizCategory),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever, color: Colors.red),
            onPressed: _deleteAllQuestions,
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('questions')
            .where('categoryId', isEqualTo: categoryId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            Fluttertoast.showToast(
                msg: "Error fetching questions: ${snapshot.error}");
            return Center(child: Text('Error fetching questions: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No questions available for this category.'));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final questionText = data['question'] ?? 'No question provided';
              final options = data['options'] as List<dynamic>? ?? [];
              final answerIndex = data['answer'] != null ? data['answer'] as int : 0;
              final correctOption = (options.isNotEmpty && answerIndex < options.length)
                  ? options[answerIndex]
                  : 'Not specified';

              return Card(
                margin: const EdgeInsets.all(8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              "${index + 1}. $questionText",
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () {
                              _editQuestion(context, docs[index]);
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () {
                              _deleteQuestion(docs[index].id);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Options:",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      ...options.map((option) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Text(
                          "- $option",
                          style: const TextStyle(fontSize: 16),
                        ),
                      )),
                      const SizedBox(height: 8),
                      Text(
                        "Correct Option: $correctOption",
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.green),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
