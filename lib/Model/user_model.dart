import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String degree; // BS or MS
  final String department; // e.g., Computer Science
  final Timestamp createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.degree,
    required this.department,
    required this.createdAt,
  });

  // Convert UserModel to a Firestore document (Map)
  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'degree': degree,
      'department': department,
      'createdAt': createdAt,
    };
  }

  // Create UserModel from a Firestore document (Map)
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: json['uid'],
      name: json['name'],
      email: json['email'],
      degree: json['degree'],
      department: json['department'],
      createdAt: json['createdAt'] ?? Timestamp.now(),
    );
  }
}
