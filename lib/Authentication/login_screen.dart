import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:fluttertoast/fluttertoast.dart';
// Alias the imports to resolve naming conflicts:

import '../Admin Screens/admin_dashboard.dart' as admin_screen;
import '../User Screen/questionshowcategories.dart' as user_screen;
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool _obscurePassword = true;

  Future<void> login() async {
    try {
      final FirebaseAuth auth = FirebaseAuth.instance;
      UserCredential userCredential = await auth.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      User? user = userCredential.user;

      // Check for admin credentials.
      if (emailController.text.trim() == 'admin1122@gmail.com' &&
          passwordController.text.trim() == 'Admin123') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (context) => admin_screen.AdminDashboard()),
        );
        return;
      }

      if (user != null) {
        // Check if the user exists in the Faculty collection.
        DocumentSnapshot facultyDoc = await FirebaseFirestore.instance
            .collection('Faculty')
            .doc(user.uid)
            .get();

        if (facultyDoc.exists) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => admin_screen.AdminDashboard(),
            ),
          );
          return;
        }

        // Check if the user exists in the users collection.
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => user_screen.QuizCategoryScreen(
                userId: user.uid,
                categoryField: '',
              ),
            ),
          );
        } else {
          Fluttertoast.showToast(msg: "User data not found in Firestore.");
        }
      } else {
        Fluttertoast.showToast(msg: "User authentication failed.");
      }
    } catch (e) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Error'),
          content: Text(e.toString()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {

    //====================================================================================//
    //                                    Set Your Design                                 //
    //====================================================================================//

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SvgPicture.asset(
            'asset/images/bg.svg',
            fit: BoxFit.cover,
            height: double.infinity,
            width: double.infinity,
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: SingleChildScrollView(
                physics: BouncingScrollPhysics(),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 40,),
                    Align(
                      alignment: Alignment.topLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: MediaQuery.of(context).size.width,
                            padding: EdgeInsets.all(8),
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: Colors.grey)
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text("Log In", style: TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.w800)),
                                Image(image: AssetImage('asset/images/removebg.png'), height: 80,),
                              ],
                            ),
                          ),
                          const SizedBox( height: 15),
                          Text('KHUSHAL KHAN KHATTAK UNIVERSITY OF KARAK',style: TextStyle(
                              fontWeight: FontWeight.bold,fontSize: 16,color: Colors.white54
                          ),),
                          const SizedBox( height: 50),
                          Text("Welcome Back!", style: TextStyle(fontSize: 18, color: Colors.white54, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),

                    //==========================================================================//
                    //                          TEXT FIELDS & LOGIN BUTTON SECTION              //
                    //==========================================================================//

                    const SizedBox(height: 15),
                    Container(
                      padding: EdgeInsets.only(left: 10,right: 10,top: 25),
                      height: 250,
                      width: double.infinity,
                      decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(14)
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: 10),
                          TextField(
                            style: const TextStyle(color: Colors.white),
                            controller: emailController,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.email_outlined,color: Colors.white54,),
                              filled: true,
                              fillColor: Color(0xFF1C2341),
                              hintStyle: TextStyle(color: Colors.white54),
                              hintText: "Email",
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.all(Radius.circular(12)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            style: const TextStyle(color: Colors.white),
                            controller: passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              prefixIcon: Icon(Icons.lock_open,color: Colors.white54,),
                              filled: true,
                              fillColor: const Color(0xFF1C2341),
                              hintText: "Password",
                              hintStyle: const TextStyle(color: Colors.white54),
                              border: const OutlineInputBorder(
                                borderRadius: BorderRadius.all(Radius.circular(12)),
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                  color: Colors.white,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height:25),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(fixedSize: const Size(300, 40)),
                            onPressed: login,
                            child: const Text('Login'),
                          ),
                        ],
                      ),
                    ),
                    //=========================================================================//
                    //                     Text field &  Login button ended                    //
                    //============== ==> Do you have no account? Signup section start <========//
                    //=========================================================================//
                    const SizedBox(height: 15),
                    Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Do you have no account?', style: TextStyle(color: Colors.white54)),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const SignupScreen()),
                            );
                          },
                          child: const Text('SignUp', style: TextStyle(color: Colors.blue, decoration: TextDecoration.underline)),
                        ),
                      ],
                    ),
                    //========================================================================================//
                    //                                     Ended                                              //
                    //========================================================================================//
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    //========================================================================================//
    //                                Scaffold Ended                                          //
    //========================================================================================//
  }
}
