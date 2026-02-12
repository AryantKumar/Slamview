import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import 'auth_page.dart';
import 'home_page.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  Future<bool> isUserInUsersAppAuth(String uid) async {
    final snapshot =
    await FirebaseDatabase.instance.ref().child('usersappauth/$uid').get();
    return snapshot.exists;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        if (user == null) {
          return const AuthPage();
        }

        // Check if user is present in usersappauth node
        return FutureBuilder<bool>(
          future: isUserInUsersAppAuth(user.uid),
          builder: (context, asyncSnapshot) {
            if (asyncSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (asyncSnapshot.data == true) {
              return const HomePage();
            } else {
              FirebaseAuth.instance.signOut(); // Sign them out if not valid
              return const AuthPage();
            }
          },
        );
      },
    );
  }
}
