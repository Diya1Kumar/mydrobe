import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

class CategoryGalleryPage extends StatefulWidget {
  final String category;
  const CategoryGalleryPage({super.key, required this.category});

  @override
  State<CategoryGalleryPage> createState() => _CategoryGalleryPageState();
}

class _CategoryGalleryPageState extends State<CategoryGalleryPage> {
  List<Map<String, dynamic>> clothes = [];
  bool isLoading = true;

  final String baseUrl = 'http://192.168.29.232:5050'; // 👈 your backend IP
  final String userId = 'user123'; // later replace with real userId

  @override
  void initState() {
    super.initState();
    fetchImages();
  }

  Future<void> fetchImages() async {
    setState(() => isLoading = true);
    try {
      final response = await http.get(Uri.parse('$baseUrl/api/clothes/$userId'));
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        final filtered = data
            .where((item) => item['category'] == widget.category)
            .map<Map<String, dynamic>>((item) => {
                  "_id": item["_id"],
                  "imageUrl": item["imageUrl"],
                  "category": item["category"]
                })
            .toList();

        setState(() {
          clothes = filtered;
          isLoading = false;
        });
      } else {
        print('❌ Failed to load images: ${response.statusCode}');
        setState(() => isLoading = false);
      }
    } catch (e) {
      print('⚠️ Error fetching images: $e');
      setState(() => isLoading = false);
    }
  }

  /// 🧹 Delete cloth by ID
Future<void> deleteCloth(String id) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text("Delete Item"),
      content: const Text("Are you sure you want to delete this item?"),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text("Cancel"),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text("Delete", style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );

  if (confirmed != true) return;

  try {
    final response = await http.delete(Uri.parse('$baseUrl/api/clothes/$id'));

    if (response.statusCode == 200) {
      setState(() {
        clothes.removeWhere((item) => item["_id"] == id);
      });

      // 🩷 Custom success popup
      final snackBar = SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: const Color(0xFFED8F8F),
        elevation: 8,
        duration: const Duration(seconds: 2),
        content: Row(
          children: [
       
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                "Item deleted successfully 💫",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ),
      );

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(snackBar);
    } else {
      print('❌ Delete failed: ${response.statusCode}');
    }
  } catch (e) {
    print('⚠️ Error deleting cloth: $e');
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              "assets/images/dashboard_bg.png",
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: RefreshIndicator(
              onRefresh: fetchImages,
              color: const Color(0xFFED8F8F),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Column(
                  children: [
                    // 🔹 Top Bar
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
                          widget.category,
                          style: GoogleFonts.italianno(
                            fontSize: 42,
                            fontWeight: FontWeight.w400,
                            color: Colors.black87,
                          ),
                        ),
                        Image.asset(
                          "assets/images/settings_icon.png",
                          width: 40,
                          height: 40,
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),

                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "${widget.category} Collection",
                        style: GoogleFonts.kodchasan(
                          fontSize: 16,
                          color: Colors.black87,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 🔹 Gallery Grid
                    Expanded(
                      child: isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: Color(0xFFED8F8F),
                              ),
                            )
                          : clothes.isEmpty
                              ? Center(
                                  child: Text(
                                    "No ${widget.category} uploaded yet 😅",
                                    style: GoogleFonts.kodchasan(
                                      fontSize: 15,
                                      color: Colors.black54,
                                    ),
                                  ),
                                )
                              : GridView.builder(
                                  physics: const BouncingScrollPhysics(),
                                  padding:
                                      const EdgeInsets.only(top: 10, bottom: 30),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 18,
                                    mainAxisSpacing: 18,
                                    childAspectRatio: 0.75,
                                  ),
                                  itemCount: clothes.length,
                                  itemBuilder: (context, index) {
                                    final cloth = clothes[index];

                                    return Stack(
                                      children: [
                                        // 🖼️ Image card
                                        Container(
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(
                                                color: Colors.black26, width: 1),
                                            boxShadow: [
                                              BoxShadow(
                                                color:
                                                    Colors.black.withOpacity(0.1),
                                                blurRadius: 6,
                                                offset: const Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            child: Image.network(
                                              cloth["imageUrl"],
                                              fit: BoxFit.cover,
                                              errorBuilder:
                                                  (context, error, stackTrace) =>
                                                      const Icon(Icons.broken_image,
                                                          color: Colors.red),
                                            ),
                                          ),
                                        ),

                                        // 🗑️ Delete icon (custom asset)
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: GestureDetector(
                                            onTap: () => deleteCloth(cloth["_id"]),
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: Colors.white.withOpacity(0.9),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withOpacity(0.15),
                                                    blurRadius: 4,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                              padding: const EdgeInsets.all(6),
                                              child: Image.asset(
                                                "assets/images/trash.png", // 👈 make sure this path matches your asset
                                                width: 20,
                                                height: 20,
                                                fit: BoxFit.contain,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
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
