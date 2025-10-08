import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AuthLayout extends StatelessWidget {
  final Widget child; // page content
  final String title; // page title ("Login" / "Create Account")

  const AuthLayout({super.key, required this.child, required this.title});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 40),

        // Logo
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(50),
          ),
          alignment: Alignment.center,
          child: Image.asset(
            'assets/images/logo_hanger.png',
            width: 70,
            height: 70,
            fit: BoxFit.contain,
          ),
        ),

        const SizedBox(height: 12),

        // App name
        Text(
          'MyDrobe',
          style: GoogleFonts.italianno(
            fontSize: 72,
            fontWeight: FontWeight.w400,
            color: Colors.black,
            height: 1.2,
          ),
        ),

        const SizedBox(height: 8),

        // Subtitle
        Text(
          title,
          textAlign: TextAlign.center,
          style: GoogleFonts.kodchasan(
            fontSize: 24,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF6C453B),
          ),
        ),

        const SizedBox(height: 32),

        // Page-specific content
        child,

        const SizedBox(height: 40),
      ],
    );
  }
}
