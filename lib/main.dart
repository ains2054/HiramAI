import 'package:borrowapp/controller/auth_conroller.dart';
import 'package:borrowapp/view/Auth/registration_page.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:io';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load .env first
  await dotenv.load(fileName: ".env");

  // Initialize Firebase
  if (Platform.isAndroid) {
    await Firebase.initializeApp(
      name: 'testproject-77b2d',
      options: const FirebaseOptions(
        apiKey: 'AIzaSyAcW3r-jp8q7FxpTu5coHDlZv5E8mWhLmQ',
        appId: '1:390336231592:android:017224e3b571dd847cea9d',
        messagingSenderId: '390336231592',
        projectId: 'testproject-77b2d',
      ),
    );
  } else {
    await Firebase.initializeApp();
  }

  runApp(const MyApp());
}

void createAdminAccount() async {
  AuthController authController = AuthController();

  String result = await authController.registerNewUser(
    name: "Admin",
    email: "admin@gmail.com",
    password: "admin123",
    isAdmin: true,
  );

  print(result); // "success" if created
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: RegisterScreen(),
    );
  }
}
