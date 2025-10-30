import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CategoryGalleryPage extends StatefulWidget {
  final String category;
  const CategoryGalleryPage({super.key, required this.category});

  @override
  State<CategoryGalleryPage> createState() => _CategoryGalleryPageState();
}

class _CategoryGalleryPageState extends State<CategoryGalleryPage> {
  List<Map<String, dynamic>> clothes = [];
  bool isLoading = true;
  String? _userId;

  final String baseUrl = "http://10.61.169.242:5050";
  String _normalizeCategory(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  @override
  void initState() {
    super.initState();
    _loadUserIdAndFetch();
  }

  Future<void> _loadUserIdAndFetch() async {
    final prefs = await SharedPreferences.getInstance();
    final storedUserId = prefs.getString('user_id');
    if (!mounted) return;
    setState(() {
      _userId = storedUserId;
    });
    await fetchImages();
  }

  // 🧠 Fetch uploaded clothes from backend
  Future<void> fetchImages() async {
    if (_userId == null) {
      setState(() => isLoading = false);
      return;
    }
    setState(() => isLoading = true);
    try {
      final response =
          await http.get(Uri.parse('$baseUrl/api/clothes/$_userId'));
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        final targetCategory = _normalizeCategory(widget.category);
        final filtered = data
            .where((item) {
              final raw = (item['category'] ?? '').toString();
              return _normalizeCategory(raw) == targetCategory;
            })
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

  // 🗑️ Delete cloth from DB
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
        if (!mounted) return;
        setState(() {
          clothes.removeWhere((item) => item["_id"] == id);
        });

        if (!mounted) return;
        final snackBar = SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: const Color(0xFFED8F8F),
          elevation: 8,
          duration: const Duration(seconds: 2),
          content: Row(
            children: const [
              
              SizedBox(width: 12),
              Expanded(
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
          // 🌸 Dashboard-style background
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                    const SizedBox(height: 20),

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

                    // 🔹 Transparent Floating Gallery
                    Expanded(
                      child: isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: Color(0xFFED8F8F),
                              ),
                            )
                          : _userId == null
                              ? ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  children: const [
                                    SizedBox(height: 120),
                                    Center(
                                      child: Text(
                                        "Please log in again to view your wardrobe.",
                                        style: TextStyle(
                                          color: Colors.black54,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ],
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
                                  padding: const EdgeInsets.only(
                                      top: 10, bottom: 30),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 18,
                                    mainAxisSpacing: 18,
                                    childAspectRatio: 0.8,
                                  ),
                                  itemCount: clothes.length,
                                  itemBuilder: (context, index) {
                                    final cloth = clothes[index];

                                    return Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        // 🖼️ Transparent floating image
                                        Center(
                                          child: Image.network(
                                            cloth["imageUrl"],
                                            fit: BoxFit.contain,
                                            loadingBuilder:
                                                (context, child, progress) {
                                              if (progress == null) return child;
                                              return const Center(
                                                  child:
                                                      CircularProgressIndicator(
                                                          color:
                                                              Color(0xFFED8F8F),
                                                          strokeWidth: 2));
                                            },
                                            errorBuilder: (context, error,
                                                    stackTrace) =>
                                                const Icon(
                                              Icons.broken_image,
                                              color: Colors.redAccent,
                                              size: 40,
                                            ),
                                          ),
                                        ),

                                        // 🗑️ Floating delete icon
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: GestureDetector(
                                            onTap: () =>
                                                deleteCloth(cloth["_id"]),
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: Colors.white
                                                    .withOpacity(0.9),
                                                shape: BoxShape.circle,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withOpacity(0.2),
                                                    blurRadius: 4,
                                                    offset:
                                                        const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                              padding: const EdgeInsets.all(6),
                                              child: Image.asset(
                                                "assets/images/trash.png",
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
