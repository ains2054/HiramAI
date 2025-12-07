import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> registerNewUser({
    required String name,
    required String email,
    required String password,
    bool isAdmin = false, // <--- NEW
  }) async {
    String result = "Something went wrong";

    try {
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      await _firestore
          .collection('borrow_users')
          .doc(userCredential.user!.uid)
          .set({
            'name': name,
            'email': email,
            'uid': userCredential.user!.uid,
            'role': isAdmin ? "admin" : "user", // <--- NEW
          });

      result = "success";
    } catch (e) {
      result = e.toString();
    }

    return result;
  }

  Future<Map<String, dynamic>> loginUser({
    required String email,
    required String password,
  }) async {
    try {
      // Login auth
      await _auth.signInWithEmailAndPassword(email: email, password: password);

      // Fetch user data
      final uid = _auth.currentUser!.uid;
      final userDoc =
          await _firestore.collection('borrow_users').doc(uid).get();

      if (!userDoc.exists) {
        return {"status": "error", "message": "User data not found"};
      }

      return {
        "status": "success",
        "role": userDoc['role'], // <--- admin or user
      };
    } catch (e) {
      return {"status": "error", "message": e.toString()};
    }
  }
}
