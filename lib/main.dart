import 'package:flutter/material.dart';
import 'package:ppsv/pages/login.dart';
import 'package:ppsv/pages/register.dart';
import 'package:ppsv/pages/register_employer.dart';
import 'package:ppsv/pages/welcome.dart';

void main() {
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
      home: Welcome(),
      routes: {
        '/login': (context) => Login(),
        '/register': (context) => Register(),
        '/register-employer': (context) {
          final data = ModalRoute.of(context)!.settings.arguments
          as Map<String, dynamic>;
          return RegisterEmployer(userData: data);
        },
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
