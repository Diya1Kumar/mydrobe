import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
// import 'dashboard.dart'; // enable when you want to go next
import 'question_flow_page.dart';

class ColorGuidePage extends StatelessWidget {
  const ColorGuidePage({super.key});

  static const kBrown = Color(0xFF8B5E55);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background for Color Guide
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage("assets/images/color_guide.png"),
                fit: BoxFit.cover,
              ),
            ),
          ),
          SafeArea(
            child: Center(
              
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    const SizedBox(height: 120),
                    Text("Color Guide",
                        style: GoogleFonts.kodchasan(
                          fontSize: 42,
                          fontWeight: FontWeight.w700,
                          color: Colors.black,
                        )),
                    const SizedBox(height: 50),
                    Text(
                      "Enhance your natural beauty\nwith colors tailored to you!",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.kodchasan(
                        fontSize: 25,
                        color: Colors.black87,
                        fontWeight: FontWeight.w500
                      ),
                    ),
                    const SizedBox(height: 80),
                    Text(
                      "Get your personal color palette",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.kodchasan(
                        fontSize: 20,
                        color: Colors.black87,
                        fontWeight: FontWeight.w600
                      ),
                    ),
                    const SizedBox(height: 90),

                    // Keep this button if you want to continue to Dashboard/next step
                    ElevatedButton(
                     onPressed: () {
                      // 👇 Go to the questions flow when tapped
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const QuestionFlowPage(),
                        ),
                      );
                    },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kBrown,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 30, vertical: 10),
                      ),
                      child: Text("Let’s Start",
                          style: GoogleFonts.kodchasan(
                            fontSize: 22,
                            color: Colors.white,
                          )),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
