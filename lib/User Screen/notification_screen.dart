import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(color: Colors.white54)),
        backgroundColor: Colors.black87,
        iconTheme: const IconThemeData(color: Colors.white54),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background SVG image
          SvgPicture.asset('asset/images/bg.svg', fit: BoxFit.cover),
          // StreamBuilder to listen to notifications collection in Firestore
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('notifications')
                .orderBy('timestamp', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text(
                    "Error loading notifications",
                    style: TextStyle(color: Colors.white),
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) {
                return const Center(
                  child: Text(
                    "No notifications",
                    style: TextStyle(color: Colors.white),
                  ),
                );
              }
              return ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final title = data['title'] ?? 'No Title';
                  final body = data['body'] ?? 'No Content';
                  return Card(
                    color: Colors.black87,
                    margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    child: ListTile(
                      leading: const Icon(Icons.notifications, color: Colors.white54),
                      title: Text(title, style: const TextStyle(color: Colors.white54)),
                      subtitle: Text(body, style: const TextStyle(color: Colors.white54)),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
