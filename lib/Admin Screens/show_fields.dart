import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ShowFields extends StatefulWidget {
  const ShowFields({Key? key}) : super(key: key);

  @override
  State<ShowFields> createState() => _ShowFieldsState();
}

class _ShowFieldsState extends State<ShowFields> {
  // Reference to the "test_types" collection in Firestore.
  final CollectionReference _fieldsRef =
  FirebaseFirestore.instance.collection('test_types');

  // Function to show an edit dialog for a given document.
  Future<void> _showEditDialog(DocumentSnapshot doc) async {
    final data = doc.data() as Map<String, dynamic>;
    final TextEditingController typeController =
    TextEditingController(text: data['type']);

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Edit Field"),
          content: TextField(
            controller: typeController,
            decoration: const InputDecoration(labelText: "Type"),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                await _fieldsRef.doc(doc.id).update({
                  'type': typeController.text,
                });
                Navigator.pop(context);
                setState(() {}); // Refresh UI.
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }

  // Function to delete a field document.
  Future<void> _deleteField(DocumentSnapshot doc) async {
    bool confirmed = await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Delete Field"),
          content: const Text("Are you sure you want to delete this field?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Delete"),
            ),
          ],
        );
      },
    );
    if (confirmed) {
      await _fieldsRef.doc(doc.id).delete();
      setState(() {}); // Refresh UI.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Test Fields"),
        backgroundColor: Colors.blueAccent,
      ),
      body: FutureBuilder<QuerySnapshot>(
        future: _fieldsRef.orderBy('createdAt', descending: true).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          } else if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No test fields found."));
          } else {
            final fields = snapshot.data!.docs;
            return ListView.builder(
              itemCount: fields.length,
              itemBuilder: (context, index) {
                final doc = fields[index];
                final data = doc.data() as Map<String, dynamic>;
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  child: ListTile(
                    leading: const Icon(Icons.view_list),
                    title: Text(data['type'] ?? "No Type"),
                    subtitle: data.containsKey('createdAt')
                        ? Text((data['createdAt'] as Timestamp)
                        .toDate()
                        .toString())
                        : const SizedBox.shrink(),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _showEditDialog(doc),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteField(doc),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          }
        },
      ),
    );
  }
}
