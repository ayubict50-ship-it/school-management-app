import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../main.dart';
import '../screens/login_screen.dart';
import '../widgets/tea_pulse_loader.dart';

class AppStartupGate extends StatelessWidget {
  const AppStartupGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFFFFF8EE),
            body: Center(
              child: TeaPulseLoader(
                size: 76,
                label: 'অ্যাপ চালু হচ্ছে...',
              ),
            ),
          );
        }
        if (snapshot.hasData && snapshot.data != null) {
          return SchoolHomePage(user: snapshot.data!);
        }
        return const LoginScreen();
      },
    );
  }
}
