import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:r8ed/pages/worker/home_worker.dart';
import 'package:r8ed/pages/employer/home_employer.dart';
import 'package:r8ed/pages/login.dart';
import 'package:r8ed/pages/client/register_client.dart';
import 'package:r8ed/pages/worker/messages_worker.dart';
import 'package:r8ed/pages/worker/profile_worker.dart';
import 'package:r8ed/pages/worker/register_worker.dart';
import 'package:r8ed/pages/employer/register_employer.dart';
import 'package:r8ed/pages/welcome.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:r8ed/pages/worker/settings_worker.dart';
import 'package:r8ed/widgets/push_service.dart';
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
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const AuthGate(),
      routes: {
        '/login': (context) => const Login(),
        '/register_client': (context) => const RegisterClient(),
        '/register_employer': (_) => const RegisterEmployer(),
        '/register_worker': (context) => const RegisterWorker(),
        '/home_worker': (context) => const HomeWorker(),
        '/profile_worker': (context) => const ProfileWorker(),
        '/settings_worker': (context) => const SettingsWorker(),
        '/jobs_worker': (context) => const SettingsWorker(),
        '/messages_worker': (context) => const MessagesWorker(),
      }
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  Future<Widget> _destination(User user) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final role = snapshot.data()?['role']?.toString();
    if (role == 'worker') return const HomeWorker();
    if (role == 'employer') return const HomeEmployer();
    await FirebaseAuth.instance.signOut();
    return const Welcome();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _AuthLoadingScreen();
        }
        final user = authSnapshot.data;
        if (user == null) return const Welcome();

        return FutureBuilder<Widget>(
          future: _destination(user),
          builder: (context, destinationSnapshot) {
            if (destinationSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const _AuthLoadingScreen();
            }
            if (destinationSnapshot.hasError) {
              return const Welcome();
            }
            return destinationSnapshot.data ?? const Welcome();
          },
        );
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
        child: CircularProgressIndicator(color: Color(0xFFE6B84E)),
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
    return Scaffold(
      appBar: null,
      body: null,
    );
  }
}
