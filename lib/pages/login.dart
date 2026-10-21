import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(
              width: MediaQuery.of(context).size.width,
              height: MediaQuery.of(context).size.height / 2,
              child: Image.asset(
                "placeholder.png",
                fit: BoxFit.fill,
              ),
            ),
            SizedBox(
              height: MediaQuery.of(context).size.width / 5,
            ),
            Text(
              "People Personal Stars Valutation",
              style: GoogleFonts.montserrat(
                color: Color.fromARGB(255, 31, 111, 92),
                fontSize: 15,
              ),
            ),
            Padding(
              padding: EdgeInsets.only(top: 20),
              child: Text(
                "Lorem ipsum dolor",
                style: GoogleFonts.montserrat(
                  color: Color.fromARGB(255, 20, 32, 28),
                  fontSize: 35,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(top: 20),
              child: Text(
                "Lorem ipsum dolor sit amet, consectetur adipiscing elit. Nunc eu ullamcorper sapien. ",
                style: GoogleFonts.montserrat(
                  color: Color.fromARGB(255, 92, 107, 102),
                  fontSize: 25,
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 32,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: FractionallySizedBox(
                    widthFactor: 0.875,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: () {},
                            style: ButtonStyle(
                              backgroundColor: const WidgetStatePropertyAll(
                                Color.fromARGB(255, 31, 111, 92),
                              ),
                              foregroundColor: const WidgetStatePropertyAll(Colors.white),
                              shape: WidgetStatePropertyAll(
                                RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                            child: Text(
                              "Inizia",
                              style: GoogleFonts.montserrat(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () {},
                          style: const ButtonStyle(
                            foregroundColor: WidgetStatePropertyAll(
                              Color.fromARGB(255, 31, 111, 92),
                            ),
                          ),
                          child: Text(
                            "Ho già un account",
                            style: GoogleFonts.montserrat(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
