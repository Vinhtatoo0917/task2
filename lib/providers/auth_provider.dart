import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart' as g_sign_in;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:task2/models/user_chat.dart';

enum Status {
  uninitialized,
  authenticated,
  authenticating,
  authenticateError,
  authenticateCanceled,
}

class AppAuthProvider extends ChangeNotifier {
  final g_sign_in.GoogleSignIn googleSignIn;
  final FirebaseAuth firebaseAuth;
  final FirebaseFirestore firebaseFirestore;
  final SharedPreferences prefs;

  Status _status = Status.uninitialized;

  Status get status => _status;

  AppAuthProvider({
    required this.firebaseAuth,
    required this.googleSignIn,
    required this.prefs,
    required this.firebaseFirestore,
  });

  String? getUserFirebaseId() {
    return prefs.getString('id');
  }

  Future<bool> isLoggedIn() async {
    bool isLoggedIn = await googleSignIn.isSignedIn();
    if (isLoggedIn && prefs.getString('id') != null) {
      return true;
    } else {
      return false;
    }
  }

  Future<bool> handleSignIn() async {
    _status = Status.authenticating;
    notifyListeners();

    try {
      g_sign_in.GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser != null) {
        g_sign_in.GoogleSignInAuthentication googleAuth = await googleUser.authentication;
        final AuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        User? firebaseUser = (await firebaseAuth.signInWithCredential(credential)).user;

        if (firebaseUser != null) {
          final QuerySnapshot result = await firebaseFirestore
              .collection('users')
              .where('id', isEqualTo: firebaseUser.uid)
              .get();
          final List<DocumentSnapshot> documents = result.docs;
          if (documents.isEmpty) {
            // Writing data to server because here is a new user
            await firebaseFirestore.collection('users').doc(firebaseUser.uid).set({
              'nickname': firebaseUser.displayName,
              'photoUrl': firebaseUser.photoURL,
              'id': firebaseUser.uid,
              'createdAt': DateTime.now().millisecondsSinceEpoch.toString(),
              'chattingWith': null
            });

            // Write data to local storage
            User? currentUser = firebaseUser;
            await prefs.setString('id', currentUser.uid);
            await prefs.setString('nickname', currentUser.displayName ?? "");
            await prefs.setString('photoUrl', currentUser.photoURL ?? "");
          } else {
            // Existing user, read data from firestore
            DocumentSnapshot documentSnapshot = documents[0];
            UserChat userChat = UserChat.fromDocument(documentSnapshot);
            // Write data to local storage
            await prefs.setString('id', userChat.id);
            await prefs.setString('nickname', userChat.nickname);
            await prefs.setString('photoUrl', userChat.photoUrl);
            await prefs.setString('aboutMe', userChat.aboutMe);
          }
          _status = Status.authenticated;
          notifyListeners();
          return true;
        } else {
          _status = Status.authenticateError;
          notifyListeners();
          return false;
        }
      } else {
        _status = Status.authenticateCanceled;
        notifyListeners();
        return false;
      }
    } catch (e) {
      print("LOGIN ERROR: $e");
      _status = Status.authenticateError;
      notifyListeners();
      return false;
    }
  }

  Future<void> handleSignOut() async {
    _status = Status.uninitialized;
    await firebaseAuth.signOut();
    await googleSignIn.disconnect();
    await googleSignIn.signOut();
  }
}
