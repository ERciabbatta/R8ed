import 'package:flutter/material.dart';

class RegisterClient extends StatefulWidget {
  const RegisterClient({super.key});

  @override
  State<RegisterClient> createState() => _RegisterClientState();
}

class _RegisterClientState extends State<RegisterClient> {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text("Telecamera per qr code"),
    );
  }
}
