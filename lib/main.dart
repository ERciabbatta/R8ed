import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:r8ed/pages/worker/home_worker.dart';
import 'package:r8ed/pages/employer/home_employer.dart';
import 'package:r8ed/pages/welcome.dart';
import 'package:r8ed/widgets/passport_hero.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:r8ed/widgets/push_service.dart';
import 'package:r8ed/services/user_service.dart';
import 'package:r8ed/app_router/app_router.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'R8ed',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const AuthGate(),
      routes: AppRouter.routes,
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _AuthLoadingScreen();
        }
        final user = authSnapshot.data;
        if (user == null) {
          UserService.clearCache();
          return const Welcome();
        }

        return _AuthDestination(
          key: ValueKey(user.uid),
          user: user,
        );
      },
    );
  }
}

class _AuthDestination extends StatefulWidget {
  final User user;

  const _AuthDestination({super.key, required this.user});

  @override
  State<_AuthDestination> createState() => _AuthDestinationState();
}

class _AuthDestinationState extends State<_AuthDestination> {
  late final Future<Widget> _destinationFuture;

  @override
  void initState() {
    super.initState();
    _destinationFuture = _destination(widget.user);
  }

  Future<Widget> _destination(User user) async {
    final data = await UserService.getUserData(userId: user.uid);
    if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
      return const Welcome();
    }
    if (data == null) return const Welcome();

    final role = data['role']?.toString();
    if (role == 'worker') {
      unawaited(PushService.init());
      return const HomeWorker();
    }
    if (role == 'employer') {
      unawaited(PushService.init());
      return const HomeEmployer();
    }

    await FirebaseAuth.instance.signOut();
    UserService.clearCache();
    return const Welcome();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _destinationFuture,
      builder: (context, destinationSnapshot) {
        if (destinationSnapshot.connectionState == ConnectionState.waiting) {
          return const _AuthLoadingScreen();
        }
        if (destinationSnapshot.hasError) return const Welcome();
        return destinationSnapshot.data ?? const Welcome();
      },
    );
  }
}

class _AuthLoadingScreen extends StatelessWidget {
  const _AuthLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF0B1A3A),
      body: Center(
        child: FractionallySizedBox(
          widthFactor: 0.7,
          child: AspectRatio(
            aspectRatio: 1,
            child: PassportHero(),
          ),
        ),
      ),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: null,
      body: null,
    );
  }
}
