import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  static const String kBg = "assets/images/dashboard_bg.png"; // 👈 your bg

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Let the background image be visible edge-to-edge
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // 🔹 Background image (fills screen)
          Positioned.fill(
            child: Image.asset(
              kBg,
              fit: BoxFit.cover,
            ),
          ),

          // (Optional) soft white veil to keep text readable
          // Positioned.fill(child: ColoredBox(color: Colors.white.withOpacity(0.08))),

          // 🔹 Foreground content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Image.asset("assets/images/side_bar.png", width: 40, height: 40),
                      Text("MyDrobe",
                          style: GoogleFonts.italianno(fontSize: 48, fontWeight: FontWeight.w400)),
                      Image.asset("assets/images/settings_icon.png", width: 40, height: 40),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Search + icons
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const TextField(
                            decoration: InputDecoration(
                              hintText: "search...",
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Image.asset("assets/images/bell_icon.png", width: 40, height: 40),
                      const SizedBox(width: 12),
                      Image.asset("assets/images/heart.png", width: 40, height: 40),
                    ],
                  ),
                  const SizedBox(height: 17),

                  // Categories grid
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.75,
                    children: [
                      buildCategory("assets/images/upload.png", "Upload"),
                      buildCategory("assets/images/tops.png", "Tops"),
                      buildCategory("assets/images/skirts.png", "Skirts"),
                      buildCategory("assets/images/jeans.png", "Jeans"),
                      buildCategory("assets/images/dress.png", "Dresses"),
                      buildCategory("assets/images/tshirts.png", "T-shirts"),
                      buildCategory("assets/images/trousers.png", "Trousers"),
                      buildCategory("assets/images/shirts.png", "Shirts"),
                      buildCategory("assets/images/jackets.png", "Jackets"),
                      buildCategory("assets/images/hoodies.png", "Hoodies"),
                      buildCategory("assets/images/kurta.png", "Kurta"),
                      buildCategory("assets/images/footwear.png", "Footwear"),
                      buildCategory("assets/images/accessories.png", "Accessory"),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Tags block
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.black87, width: 1),
                      ),
                      child: Text(
                        "Sports  Work  Festive  Party  Travel-ready\nSeason (Summer  Winter  Autumn  Rainy)",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.patrickHand(fontSize: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Create Outfit
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFED8F8F),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.black87, width: 1),
                      ),
                      child: Text(
                        "Create Outfit",
                        style: GoogleFonts.kodchasan(fontSize: 18,
                        color: Colors.white,
                         fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Reusable grid item
  Widget buildCategory(String iconPath, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Image.asset(iconPath, width: 55, height: 55, fit: BoxFit.contain),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          softWrap: true,
          style: GoogleFonts.kodchasan(fontSize: 12, fontWeight: FontWeight.w400),
        ),
      ],
    );
  }
}
