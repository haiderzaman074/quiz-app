import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';


class AdminUserListScreen extends StatefulWidget {
  const AdminUserListScreen({Key? key}) : super(key: key);

  @override
  _AdminUserListScreenState createState() => _AdminUserListScreenState();
}

class _AdminUserListScreenState extends State<AdminUserListScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2, // Two tabs: Users and Faculty
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.black87,
           iconTheme: IconThemeData(color: Colors.white),
          title: const Text(
            'Admin Panel',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () {
                final TabController? tabController = DefaultTabController.of(context);
                if (tabController != null && tabController.index == 0) {
                  showSearch(
                    context: context,
                    delegate: UserSearchDelegate(),
                  );
                } else {
                  showSearch(
                    context: context,
                    delegate: FacultySearchDelegate(),
                  );
                }
              },
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Users'),
              Tab(text: 'Faculty'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            UsersTab(),
            FacultyTab(),
          ],
        ),
      ),
    );
  }
}

// ----------------- Users Tab -----------------
class UsersTab extends StatelessWidget {
  const UsersTab({Key? key}) : super(key: key);

  // Show a dialog for editing the user's account details.
  void _showEditUserDialog(BuildContext context, String userId, Map<String, dynamic> userData) {
    // Pre-fill the fields with current data.
    final nameController = TextEditingController(text: userData['name'] ?? '');
    final emailController = TextEditingController(text: userData['email'] ?? '');
    final mobileController = TextEditingController(text: userData['mobile'] ?? '');
    // Allowed account types are now "PAF Test" and "Computer Science".
    final allowedTypes = <String>['PAF Test', 'Computer Science'];
    String newType = userData['type'] ?? 'PAF Test';
    if (!allowedTypes.contains(newType)) {
      newType = 'PAF Test';
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: const Text('Edit User Account'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Name'),
                  ),
                  TextField(
                    controller: emailController,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  TextField(
                    controller: mobileController,
                    decoration: const InputDecoration(labelText: 'Mobile'),
                  ),
                  DropdownButton<String>(
                    value: newType,
                    onChanged: (value) {
                      setState(() {
                        newType = value!;
                      });
                    },
                    items: allowedTypes.map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () async {
                  // Update the user account document in Firestore.
                  await FirebaseFirestore.instance.collection('users').doc(userId).update({
                    'name': nameController.text,
                    'email': emailController.text,
                    'mobile': mobileController.text,
                    'type': newType,
                  });
                  Navigator.pop(context);
                },
                child: const Text('Save'),
              ),
            ],
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade300,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final userDocs = snapshot.data!.docs;
          if (userDocs.isEmpty) {
            return const Center(child: Text('No users found.'));
          }
          return ListView.builder(
            itemCount: userDocs.length,
            itemBuilder: (context, index) {
              final data = userDocs[index].data() as Map<String, dynamic>;
              final accountType = data['type'] ?? 'PAF Test';
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Button to edit the user account.
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () {
                            _showEditUserDialog(context, userDocs[index].id, data);
                          },
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          label: const Text(
                            'Edit Account',
                            style: TextStyle(color: Colors.blue),
                          ),
                        ),
                      ),
                      Text(
                        'Name: ${data['name'] ?? 'N/A'}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('Email: ${data['email'] ?? 'N/A'}'),
                      const SizedBox(height: 4),
                      Text('Account Type: $accountType'),
                      const SizedBox(height: 4),
                      Text('Mobile: ${data['mobile'] ?? 'N/A'}'),
                      const SizedBox(height: 8),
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

// ----------------- Faculty Tab -----------------
class FacultyTab extends StatelessWidget {
  const FacultyTab({Key? key}) : super(key: key);

  String formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return 'Unknown';
    return DateFormat("yMMMd h:mm a").format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade300,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('Faculty').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final facultyDocs = snapshot.data!.docs;
          if (facultyDocs.isEmpty) {
            return const Center(child: Text('No faculty members found.'));
          }
          return ListView.builder(
            itemCount: facultyDocs.length,
            itemBuilder: (context, index) {
              final data = facultyDocs[index].data() as Map<String, dynamic>;
              final name = data['name'] ?? 'N/A';
              final email = data['email'] ?? 'N/A';
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Name: $name',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('Email: $email'),
                      const SizedBox(height: 6),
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

// ----------------- Search Delegates -----------------

// SearchDelegate for the users collection.
class UserSearchDelegate extends SearchDelegate {
  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          query = '';
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('name', isGreaterThanOrEqualTo: query)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(child: Text('No results found.'));
        }
        return ListView(
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return ListTile(
              title: Text(data['name'] ?? 'N/A'),
              subtitle: Text(data['email'] ?? 'N/A'),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return Container();
  }
}

// SearchDelegate for the Faculty collection.
class FacultySearchDelegate extends SearchDelegate {
  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          query = '';
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, null);
      },
    );
  }

  String formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return 'Unknown';
    return DateFormat("yMMMd h:mm a").format(timestamp.toDate());
  }

  @override
  Widget buildResults(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Faculty')
          .where('name', isGreaterThanOrEqualTo: query)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(child: Text('No results found.'));
        }
        return ListView(
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final createdAt = formatTimestamp(data['createdAt'] as Timestamp?);
            return ListTile(
              title: Text(data['name'] ?? 'N/A'),
              subtitle: Text('${data['email'] ?? 'N/A'}\nCreated At: $createdAt'),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return Container();
  }
}
