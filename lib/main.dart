import 'package:flutter/material.dart';
import 'package:ppsv/pages/worker/home_worker.dart';
import 'package:ppsv/pages/login.dart';
import 'package:ppsv/pages/client/register_client.dart';
import 'package:ppsv/pages/worker/messages_worker.dart';
import 'package:ppsv/pages/worker/profile_worker.dart';
import 'package:ppsv/pages/worker/register_worker.dart';
import 'package:ppsv/pages/employer/register_employer.dart';
import 'package:ppsv/pages/welcome.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:ppsv/pages/worker/settings_worker.dart';
import 'package:ppsv/widgets/push_service.dart';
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
      home: const Welcome(),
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
