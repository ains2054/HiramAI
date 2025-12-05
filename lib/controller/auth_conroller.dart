import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> registerNewUser({
    required String name,
    required String email,
    required String password,
  }) async {
    String result = "Something went wrong";
    try {
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      await _firestore
          .collection('borrow_users')
          .doc(userCredential.user!.uid)
          .set({'name': name, 'email': email, 'uid': userCredential.user!.uid});

      result = "success";
    } catch (e) {}
    return result;
  }

  Future<String> loginUser({
    required String email,
    required String password,
  }) async {
    String result = "Something went wrong";
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      result = "success";
    } catch (e) {
      result = e.toString();
    }
    return result;
  }
}
