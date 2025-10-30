import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:mydrobe/services/upload_services.dart'; // 👈 Add this import
import 'package:shared_preferences/shared_preferences.dart';

class UploadPage extends StatefulWidget {
  const UploadPage({super.key});

  @override
  State<UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage> {
  final ImagePicker _picker = ImagePicker();
  File? _capturedImage;
  String? _userId;

  final List<Map<String, String>> categories = [
    {"label": "Tops", "icon": "assets/images/tops.png"},
    {"label": "Skirts", "icon": "assets/images/skirts.png"},
    {"label": "Jeans", "icon": "assets/images/jeans.png"},
    {"label": "Dresses", "icon": "assets/images/dress.png"},
    {"label": "T-shirts", "icon": "assets/images/tshirts.png"},
    {"label": "Trousers", "icon": "assets/images/trousers.png"},
    {"label": "Shirts", "icon": "assets/images/shirts.png"},
    {"label": "Jackets", "icon": "assets/images/jackets.png"},
    {"label": "Hoodies", "icon": "assets/images/hoodies.png"},
    {"label": "Kurta", "icon": "assets/images/kurta.png"},
    {"label": "Footwear", "icon": "assets/images/footwear.png"},
    {"label": "Accessory", "icon": "assets/images/accessories.png"},
  ];

  @override
  void initState() {
    super.initState();
    _loadUserId();
  }

  Future<void> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _userId = prefs.getString('user_id');
    });
  }

  /// ✅ Function: Open camera, save locally, and upload to backend
  Future<void> _captureImage(String category) async {
    try {
      if (_userId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please log in again to upload outfits.'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      // 1️⃣ Capture photo from camera
      final XFile? photo = await _picker.pickImage(source: ImageSource.camera);
      if (photo == null) return;

      // 2️⃣ Create local directory (per category)
      final Directory appDir = await getApplicationDocumentsDirectory();
      final categoryDir = Directory('${appDir.path}/$category');
      if (!await categoryDir.exists()) {
        await categoryDir.create(recursive: true);
      }

      // 3️⃣ Save photo locally
      final String filePath =
          '${categoryDir.path}/${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(photo.path).copy(filePath);

      setState(() => _capturedImage = File(filePath));

      // 4️⃣ Upload to backend
      final uploadService = UploadService();
      await uploadService.uploadCloth(
        userId: _userId!,
        category: category,
        imageFile: File(filePath),
      );

      // 5️⃣ Confirmation Snackbar
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Uploaded and saved in $category folder!'),
          backgroundColor: const Color(0xFFED8F8F),
        ),
      );
    } catch (e) {
      print('⚠️ Error capturing or uploading image: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Failed to upload. Check connection.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          /// 🔹 Background image
          Positioned.fill(
            child: Image.asset(
              "assets/images/dashboard_bg.png",
              fit: BoxFit.cover,
            ),
          ),

          /// 🔹 Foreground content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// 🔹 Top bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Image.asset(
                          "assets/images/arrow_back.png",
                          width: 40,
                          height: 40,
                        ),
                      ),
                      Text(
                        "Upload Clothes",
                        style: GoogleFonts.italianno(
                          fontSize: 42,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      Image.asset("assets/images/settings_icon.png",
                          width: 40, height: 40),
                    ],
                  ),

                  const SizedBox(height: 20),

                  /// 🔹 Camera preview / placeholder
                  Center(
                    child: Container(
                      height: 200,
                      width: 200,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(color: Colors.black26, width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: _capturedImage != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(100),
                              child: Image.file(
                                _capturedImage!,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Padding(
                              padding: const EdgeInsets.all(40),
                              child: Image.asset(
                                "assets/images/camera.png",
                                fit: BoxFit.contain,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 25),
                  Center(
                    child: Text(
                      "Tap a category to capture an image",
                      style: GoogleFonts.kodchasan(
                        fontSize: 14,
                        color: Colors.black87,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  /// 🔹 Category grid
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.only(top: 10, bottom: 30),
                      itemCount: categories.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.75,
                      ),
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        return GestureDetector(
                          onTap: () => _captureImage(category["label"]!),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    )
                                  ],
                                ),
                                child: Image.asset(
                                  category["icon"]!,
                                  width: 55,
                                  height: 55,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                category["label"]!,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.kodchasan(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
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
}
