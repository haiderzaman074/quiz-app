import 'dart:async';  // For Timer (debounce)
import 'dart:convert';
import 'dart:io' show File;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
// Conditionally import dart:html for web.
// For non-web platforms, import a stub implementation.
import 'html_stub.dart' if (dart.library.html) 'dart:html' as html;

class QuizResultsTable extends StatefulWidget {
  const QuizResultsTable({Key? key}) : super(key: key);

  @override
  _QuizResultsTableState createState() => _QuizResultsTableState();
}

class _QuizResultsTableState extends State<QuizResultsTable> {
  List<QueryDocumentSnapshot> quizDocs = [];
  String searchQuery = "";
  final TextEditingController searchController = TextEditingController();
  bool _isSearching = false;
  Timer? _debounce;

  Stream<QuerySnapshot> getQuizResultsStream() {
    return FirebaseFirestore.instance.collection('quiz_results').snapshots();
  }

  void _downloadCSVForTitle(String title) async {
    List<List<String>> rows = [
      ["Name", "Email", "Title", "Score", "Total"],
    ];

    List<QueryDocumentSnapshot> filteredDocs = quizDocs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final docTitle = data['title']?.toString() ?? 'Unknown';
      return docTitle == title;
    }).toList();

    for (var doc in filteredDocs) {
      final data = doc.data() as Map<String, dynamic>;
      final name = data['name']?.toString() ?? 'No Name';
      final email = data['email']?.toString() ?? 'No Email';
      final docTitle = data['title']?.toString() ?? 'Unknown';
      final score = data['score']?.toString() ?? '0';
      final total = data['totalQuestions']?.toString() ?? '0';
      rows.add([name, email, docTitle, score, total]);
    }

    String csv = const ListToCsvConverter().convert(rows);

    if (kIsWeb) {
      final bytes = utf8.encode(csv);
      final blob = html.Blob([bytes]);
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute("download", "quiz_results_$title.csv")
        ..click();
      html.Url.revokeObjectUrl(url);
    } else {
      try {
        final directory = await getApplicationDocumentsDirectory();
        final path = '${directory.path}/quiz_results_$title.csv';
        final file = File(path);
        await file.writeAsString(csv);
        await Share.shareXFiles([XFile(file.path)],
            text: 'Quiz Results CSV for $title');
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("CSV saved at $path")));
      } catch (e) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Error saving CSV: $e")));
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: StreamBuilder<QuerySnapshot>(
        stream: getQuizResultsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return Scaffold(
              body: Center(child: Text('Error: ${snapshot.error}')),
            );
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Scaffold(
              body: Center(child: Text('No results available')),
            );
          }

          quizDocs = snapshot.data!.docs;
          List<QueryDocumentSnapshot> filteredDocs = quizDocs;
          if (searchQuery.isNotEmpty) {
            filteredDocs = quizDocs.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final title = data['title']?.toString().toLowerCase() ?? "";
              final name = data['name']?.toString().toLowerCase() ?? "";
              final email = data['email']?.toString().toLowerCase() ?? "";
              return title.contains(searchQuery) ||
                  name.contains(searchQuery) ||
                  email.contains(searchQuery);
            }).toList();
          }

          return Scaffold(
            appBar: AppBar(
              backgroundColor: Colors.black54,
              iconTheme: const IconThemeData(color: Colors.white),
              title: _isSearching
                  ? TextField(
                controller: searchController,
                autofocus: true,
                onChanged: (value) {
                  if (_debounce?.isActive ?? false) {
                    _debounce?.cancel();
                  }
                  _debounce =
                      Timer(const Duration(milliseconds: 300), () {
                        setState(() {
                          searchQuery = value.toLowerCase();
                        });
                      });
                },
                decoration: const InputDecoration(
                  hintText: "Search by title, name, email",
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: Colors.white54),
                ),
                style: const TextStyle(color: Colors.white),
              )
                  : const Text(
                'Quiz Results',
                style:
                TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
              ),
              actions: [
                _isSearching
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    setState(() {
                      _isSearching = false;
                      searchQuery = "";
                      searchController.clear();
                    });
                    FocusManager.instance.primaryFocus?.unfocus();
                  },
                )
                    : IconButton(
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () {
                    setState(() {
                      _isSearching = true;
                    });
                  },
                ),
                const SizedBox(width: 10),
              ],
            ),
          );
        },
      ),
    );
  }
}