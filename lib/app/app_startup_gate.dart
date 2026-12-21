import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../main.dart';
import '../screens/login_screen.dart';
import '../widgets/tea_pulse_loader.dart';

class AppStartupGate extends StatefulWidget {
  const AppStartupGate({super.key});

  @override
  State<AppStartupGate> createState() => _AppStartupGateState();
}

class _AppStartupGateState extends State<AppStartupGate> {
  bool _minSplashDone = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2000), () {
      if (mounted) {
        setState(() => _minSplashDone = true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        final isWaiting =
            !_minSplashDone || snapshot.connectionState == ConnectionState.waiting;

        if (isWaiting) {
          return const Scaffold(
            backgroundColor: Color(0xFFFFF8EE),
            body: Center(
              child: TeaPulseLoader(
                size: 82,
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
