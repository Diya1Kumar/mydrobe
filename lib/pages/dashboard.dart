import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mydrobe/pages/upload_page.dart';
import 'package:mydrobe/pages/category_gallery_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  static const String kBg = "assets/images/dashboard_bg.png"; // 👈 your bg

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // 🔹 Background image
          Positioned.fill(
            child: Image.asset(
              kBg,
              fit: BoxFit.cover,
            ),
          ),

          // 🔹 Foreground content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🔹 Top Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Image.asset("assets/images/side_bar.png",
                          width: 40, height: 40),
                      Text("MyDrobe",
                          style: GoogleFonts.italianno(
                              fontSize: 48, fontWeight: FontWeight.w400)),
                      Image.asset("assets/images/settings_icon.png",
                          width: 40, height: 40),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // 🔹 Search + icons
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
                      Image.asset("assets/images/bell_icon.png",
                          width: 40, height: 40),
                      const SizedBox(width: 12),
                      Image.asset("assets/images/heart.png",
                          width: 40, height: 40),
                    ],
                  ),
                  const SizedBox(height: 17),

                  // 🔹 Categories Grid
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.75,
                    children: [
                      // Upload
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const UploadPage()),
                          );
                        },
                        child: buildCategory(
                            "assets/images/upload.png", "Upload"),
                      ),

                      // All categories
                      _categoryTile(context, "assets/images/tops.png", "Tops"),
                      _categoryTile(
                          context, "assets/images/skirts.png", "Skirts"),
                      _categoryTile(
                          context, "assets/images/jeans.png", "Jeans"),
                      _categoryTile(
                          context, "assets/images/dress.png", "Dresses"),
                      _categoryTile(context, "assets/images/tshirts.png",
                          "T-shirts"),
                      _categoryTile(context, "assets/images/trousers.png",
                          "Trousers"),
                      _categoryTile(
                          context, "assets/images/shirts.png", "Shirts"),
                      _categoryTile(
                          context, "assets/images/jackets.png", "Jackets"),
                      _categoryTile(
                          context, "assets/images/hoodies.png", "Hoodies"),
                      _categoryTile(
                          context, "assets/images/kurta.png", "Kurta"),
                      _categoryTile(
                          context, "assets/images/footwear.png", "Footwear"),
                      _categoryTile(context, "assets/images/accessories.png",
                          "Accessory"),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // 🔹 Tags block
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

                  // 🔹 Create Outfit button
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 40, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFED8F8F),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.black87, width: 1),
                      ),
                      child: Text(
                        "Create Outfit",
                        style: GoogleFonts.kodchasan(
                            fontSize: 18,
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

  // 🔹 Reusable grid item (icon + label)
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
          child:
              Image.asset(iconPath, width: 55, height: 55, fit: BoxFit.contain),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          softWrap: true,
          style: GoogleFonts.kodchasan(
              fontSize: 12, fontWeight: FontWeight.w400),
        ),
      ],
    );
  }

  // 🔹 Category tile with navigation
Widget _categoryTile(BuildContext context, String icon, String label) {
  return GestureDetector(
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CategoryGalleryPage(category: label),
        ),
      );
    },
    child: buildCategory(icon, label),
  );
}
}
