import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'login_page.dart';
import 'auth_layout.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _obscure1 = true;
  bool _obscure2 = true;
  int _step = 1;

  static const Color kBrown = Color(0xFF8B5E55);
  final String baseUrl = "http://192.168.29.232:5050";

  void _goNext() => setState(() => _step = 2);

  Future<void> _register() async {
    try {
      if (_passCtrl.text != _confirmCtrl.text) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Passwords do not match")),
        );
        return;
      }

      final res = await http.post(
        Uri.parse("$baseUrl/api/auth/signup"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "name": _nameCtrl.text.trim(),
          "phone": _phoneCtrl.text.trim(),
          "email": _emailCtrl.text.trim(),
          "password": _passCtrl.text,
        }),
      );

      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data["success"] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Account created successfully!")),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data["message"] ?? "Signup failed")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Network error")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage("assets/images/login_bg.png"),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Container(color: Colors.white.withOpacity(0.25)),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: AuthLayout(
                title: "Create Account",
                child: _step == 1 ? _buildStepOne() : _buildStepTwo(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepOne() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label("Name"),
        _field(controller: _nameCtrl, hint: "Enter your name"),
        _label("Phone no."),
        _field(controller: _phoneCtrl, hint: "Enter your phone no."),
        _label("Email"),
        _field(controller: _emailCtrl, hint: "Enter your email"),
        const SizedBox(height: 28),
        Center(
          child: ElevatedButton(
            onPressed: _goNext,
            style: ElevatedButton.styleFrom(
              backgroundColor: kBrown,
              shape: const StadiumBorder(),
              padding:
                  const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
            ),
            child: Text("Next",
                style: GoogleFonts.poppins(fontSize: 18, color: Colors.white)),
          ),
        ),
      ],
    );
  }

  Widget _buildStepTwo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label("Create a Password"),
        _field(
          controller: _passCtrl,
          hint: "******",
          password: true,
          obscure: _obscure1,
          onToggle: () => setState(() => _obscure1 = !_obscure1),
        ),
        _label("Confirm Password"),
        _field(
          controller: _confirmCtrl,
          hint: "******",
          password: true,
          obscure: _obscure2,
          onToggle: () => setState(() => _obscure2 = !_obscure2),
        ),
        const SizedBox(height: 28),
        Center(
          child: ElevatedButton(
            onPressed: _register,
            style: ElevatedButton.styleFrom(
              backgroundColor: kBrown,
              shape: const StadiumBorder(),
              padding:
                  const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
            ),
            child: Text("Register",
                style: GoogleFonts.poppins(fontSize: 18, color: Colors.white)),
          ),
        ),
      ],
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 18),
        child: Text(
          text,
          style:
              GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w500),
        ),
      );

  Widget _field({
    required TextEditingController controller,
    required String hint,
    bool password = false,
    bool obscure = false,
    VoidCallback? onToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: password ? obscure : false,
      style: GoogleFonts.poppins(color: Colors.white, fontSize: 16),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(color: Colors.white70, fontSize: 15),
        filled: true,
        fillColor: kBrown,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        suffixIcon: password
            ? IconButton(
                icon: Icon(
                  obscure ? Icons.visibility_off : Icons.visibility,
                  color: Colors.white,
                ),
                onPressed: onToggle,
              )
            : null,
      ),
    );
  }
}
