import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 🔥 1. සාමාන්‍ය ලොගින් ෆන්ක්ෂන් එක
  Future<Map<String, dynamic>> loginUser(String email, String password) async {
    try {
      // Firebase Auth එකෙන් ලොග් වෙනවා
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      // ලොග් වුණාට පස්සේ Firestore එකෙන් යූසර්ගේ Role එක ගන්නවා
      DocumentSnapshot doc = await _firestore.collection('users').doc(userCredential.user!.uid).get();

      if (doc.exists) {
        return {'success': true, 'role': doc['role'] ?? 'Employee'};
      } else {
        return {'success': true, 'role': 'Employee'};
      }
    } on FirebaseAuthException catch (e) {
      return {'success': false, 'message': e.message};
    } catch (e) {
      // වෙන මොකක් හරි ලෙඩක් ආවොත් ඇත්තම ලෙඩේ ස්ක්‍රීන් එකේ පෙන්වනවා
      return {'success': false, 'message': e.toString()};
    }
  }

  // 🔥 2. Admin ට විතරක් අලුත් Users ලව හදන්න පුළුවන් ෆන්ක්ෂන් එක (Admin ලොග් අවුට් වෙන්නේ නෑ!)
  Future<Map<String, dynamic>?> registerNewUserByAdmin({
    required String email,
    required String password,
    required String name,
    required String role,
    required String employeeId,
  }) async {
    try {
      // Admin ව ලොග් අවුට් නොවී තියාගන්න Temporary Firebase App එකක් හදනවා
      FirebaseApp tempApp = await Firebase.initializeApp(
        name: 'TemporaryRegisterApp',
        options: Firebase.app().options,
      );

      // ඒ Temporary App එකෙන් අලුත් User ව රෙජිස්ටර් කරනවා
      UserCredential userCredential = await FirebaseAuth.instanceFor(app: tempApp)
          .createUserWithEmailAndPassword(email: email, password: password);

      // අලුත් User ගේ විස්තර ටික Firestore Database එකට සේව් කරනවා
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'uid': userCredential.user!.uid,
        'name': name,
        'email': email,
        'role': role,
        'employeeId': employeeId,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // වැඩේ ඉවර වුණාම Temporary App එක මකලා දානවා
      await tempApp.delete();

      return {'success': true};
    } on FirebaseAuthException catch (e) {
      return {'success': false, 'error': e.message};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // 🔥 3. ලොග් අවුට් වෙන ෆන්ක්ෂන් එක
  Future<void> signOut() async {
    await _auth.signOut();
  }
}