import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mydrobe/constants/outfit_categories.dart';
import 'package:mydrobe/pages/upload_page.dart';
import 'package:mydrobe/pages/category_gallery_page.dart';
import 'package:mydrobe/pages/outfit_result_page.dart';
import 'package:mydrobe/services/ml_services.dart';
import 'login_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final String baseUrl = "http://10.61.169.242:5050";
  String? _userId;
  bool _isDarkMode = false;
  final MLService _mlService = MLService();
  static const int _maxItemsPerCategory = 8;
  String _selectedOutfitType = "Casual";

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _userId = prefs.getString("user_id");
    });
  }

  // 🧠 Generate the best outfit suggestion using the ML models
  Future<Map<String, dynamic>> _generateOutfitSuggestion() async {
    Map<String, dynamic>? fallbackPair;
    try {
      if (_userId == null) {
        debugPrint('⚠️ Cannot fetch outfits without a user ID.');
        return {"error": true};
      }

      final response =
          await http.get(Uri.parse('$baseUrl/api/clothes/$_userId'));
      if (response.statusCode != 200) {
        return {"error": true};
      }

      final List<dynamic> clothes = jsonDecode(response.body);

      bool matchesCategory(Map<String, dynamic> item, List<String> keywords) {
        final rawCategory = (item['category'] ?? '').toString().toLowerCase();
        final normalized = rawCategory.replaceAll(RegExp(r'[^a-z]'), '');
        return keywords.any((keyword) =>
            rawCategory.contains(keyword) || normalized.contains(keyword));
      }

      final outfitConfig = kOutfitCategoryMap[_selectedOutfitType];
      final topKeywords =
          outfitConfig?['tops'] ?? kDefaultTopKeywords;
      final bottomKeywords =
          outfitConfig?['bottoms'] ?? kDefaultBottomKeywords;

      List<dynamic> tops =
          clothes.where((item) => matchesCategory(item, topKeywords)).toList();
      List<dynamic> bottoms = clothes
          .where((item) => matchesCategory(item, bottomKeywords))
          .toList();

      String? firstImageUrl(List<dynamic> items) {
        for (final item in items) {
          final url = item["imageUrl"];
          if (url is String && url.isNotEmpty) {
            return url;
          }
        }
        return null;
      }

      debugPrint(
          '🧥 Wardrobe stats ($_selectedOutfitType) → total:${clothes.length} tops:${tops.length} bottoms:${bottoms.length}');

      if (tops.isEmpty || bottoms.isEmpty) {
        return fallbackPair ?? {"insufficient": true};
      }

      final limitedTops = tops.take(_maxItemsPerCategory).toList();
      final limitedBottoms = bottoms.take(_maxItemsPerCategory).toList();

      final fallbackTopUrl = firstImageUrl(limitedTops);
      final fallbackBottomUrl = firstImageUrl(limitedBottoms);
      if (fallbackTopUrl != null && fallbackBottomUrl != null) {
        fallbackPair = {
          "topUrl": fallbackTopUrl,
          "bottomUrl": fallbackBottomUrl,
          "score": 0.0,
          "isFallback": true,
          "outfitType": _selectedOutfitType,
        };
      }

      await _mlService.loadModels();

      final Map<String, Float32List> embeddingCache = {};

      Future<Float32List?> embeddingFor(String url) async {
        if (embeddingCache.containsKey(url)) {
          return embeddingCache[url];
        }
        final embedding = await _mlService.embeddingFromImageUrl(url);
        if (embedding != null) {
          embeddingCache[url] = embedding;
        }
        return embedding;
      }

      double bestScore = -double.infinity;
      Map<String, dynamic>? bestPair;

      for (final top in limitedTops) {
        final String topUrl = top["imageUrl"] as String? ?? "";
        if (topUrl.isEmpty) continue;
        final topEmbedding = await embeddingFor(topUrl);
        if (topEmbedding == null) continue;

        for (final bottom in limitedBottoms) {
          final String bottomUrl = bottom["imageUrl"] as String? ?? "";
          if (bottomUrl.isEmpty) continue;
          final bottomEmbedding = await embeddingFor(bottomUrl);
          if (bottomEmbedding == null) continue;

          final score =
              _mlService.getCompatibilityScore([topEmbedding, bottomEmbedding]);
          if (score > bestScore) {
            bestScore = score;
            bestPair = {
              "topUrl": topUrl,
              "bottomUrl": bottomUrl,
              "score": score,
              "outfitType": _selectedOutfitType,
            };
          }
        }
      }

      if (bestPair == null || !bestScore.isFinite) {
        return fallbackPair ?? {"error": true};
      }

      bestPair["isFallback"] = false;
      return bestPair;
    } catch (e) {
      debugPrint("⚠️ Outfit suggestion error: $e");
      return fallbackPair ?? {"error": true};
    }
  }

  void _openSettingsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _isDarkMode ? Colors.grey[900] : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Settings",
              style: GoogleFonts.roboto(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: _isDarkMode ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Dark Mode",
                  style: GoogleFonts.roboto(
                    fontSize: 16,
                    color: _isDarkMode ? Colors.white70 : Colors.black87,
                  ),
                ),
                Switch(
                  activeThumbColor: const Color(0xFFED8F8F),
                  value: _isDarkMode,
                  onChanged: (val) {
                    setState(() => _isDarkMode = val);
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove("auth_token");
    await prefs.remove("user_id");
    await prefs.remove("user_name");

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Logged out successfully."),
        backgroundColor: Colors.redAccent,
      ),
    );

    await Future.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgDecoration = !_isDarkMode
        ? const BoxDecoration(
            image: DecorationImage(
              image: AssetImage("assets/images/dashboard_bg.png"),
              fit: BoxFit.cover,
            ),
          )
        : const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.black, Colors.black87],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          );

    final textColor = _isDarkMode ? Colors.white : Colors.black87;

    return Scaffold(
      drawer: _buildSideDrawer(context, textColor),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        decoration: bgDecoration,
        width: double.infinity,
        height: double.infinity,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🔹 Header Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Builder(
                      builder: (context) => GestureDetector(
                        onTap: () => Scaffold.of(context).openDrawer(),
                        child: Image.asset(
                          "assets/images/side_bar.png",
                          width: 40,
                          height: 40,
                        ),
                      ),
                    ),
                    Text(
                      "MyDrobe",
                      style: GoogleFonts.italianno(
                        fontSize: 52,
                        fontWeight: FontWeight.w400,
                        color: textColor,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _openSettingsSheet(context),
                      child: Image.asset(
                        "assets/images/settings_icon.png",
                        width: 40,
                        height: 40,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),

                // 🔹 Search Bar + Icons
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: _isDarkMode ? Colors.grey[800] : Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: TextField(
                          style: TextStyle(
                            color:
                                _isDarkMode ? Colors.white : Colors.black87,
                          ),
                          decoration: InputDecoration(
                            hintText: "search...",
                            hintStyle: TextStyle(
                              color: _isDarkMode
                                  ? Colors.white54
                                  : Colors.black45,
                            ),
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
                const SizedBox(height: 15),

                // 🔹 Category Grid
                _buildCategoryGrid(textColor),

                // 🌸 Outfit Type Tags (Casual, Traditional, etc.)
                _buildOutfitTags(textColor),

                const SizedBox(height: 20),

                // ✨ Shiny Generate Outfit Button
                Center(
                  child: GestureDetector(
                    onTap: () async {
                      if (_userId == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Please log in again to generate outfits."),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }

                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => const Center(
                          child:
                              CircularProgressIndicator(color: Color(0xFFED8F8F)),
                        ),
                      );

                      final outfit = await _generateOutfitSuggestion();
                      if (!context.mounted) return;
                      Navigator.pop(context);
                      if (!context.mounted) return;

                      if (outfit["insufficient"] == true) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                "Not enough clothes uploaded to generate outfit!"),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }

                      if (outfit["error"] == true ||
                          outfit["topUrl"] == null ||
                          outfit["bottomUrl"] == null) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text("We couldn't generate an outfit right now. Please try again."),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }

                      final double score =
                          (outfit["score"] as double?) ?? 0.0;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OutfitResultPage(
                            topUrl: outfit["topUrl"],
                            bottomUrl: outfit["bottomUrl"],
                            score: score,
                            outfitType:
                                (outfit["outfitType"] as String?) ?? _selectedOutfitType,
                          ),
                        ),
                      );
                    },
                    child: _buildShinyButton(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 🔹 Drawer Menu
  Drawer _buildSideDrawer(BuildContext context, Color textColor) {
    return Drawer(
      backgroundColor: _isDarkMode ? Colors.grey[900] : Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: const Color(0xFFED8F8F).withOpacity(0.9),
            ),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                "MyDrobe Menu",
                style: GoogleFonts.roboto(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.settings, color: Color(0xFFED8F8F)),
            title: Text("Settings",
                style: TextStyle(color: textColor, fontSize: 16)),
            onTap: () {
              Navigator.pop(context);
              _openSettingsSheet(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: Text("Logout",
                style: TextStyle(color: textColor, fontSize: 16)),
            onTap: () {
              Navigator.pop(context);
              _logout();
            },
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              "v1.0.0 • MyDrobe",
              style: TextStyle(
                color: _isDarkMode ? Colors.white54 : Colors.black45,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 🔹 Category Grid Builder
  Widget _buildCategoryGrid(Color textColor) {
    final categories = [
      ["assets/images/upload.png", "Upload"],
      ["assets/images/tops.png", "Tops"],
      ["assets/images/tshirts.png", "T-Shirts"],
      ["assets/images/jeans.png", "Jeans"],
      ["assets/images/trousers.png", "Trousers"],
      ["assets/images/skirts.png", "Skirts"],
      ["assets/images/dress.png", "Dresses"],
      ["assets/images/shirts.png", "Shirts"],
      ["assets/images/jackets.png", "Jackets"],
      ["assets/images/hoodies.png", "Hoodies"],
      ["assets/images/kurta.png", "Kurta"],
      ["assets/images/footwear.png", "Footwear (Soon)"],
      ["assets/images/accessories.png", "Accessory (Soon)"],
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: categories.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.75,
      ),
      itemBuilder: (context, index) {
        final icon = categories[index][0];
        final label = categories[index][1];
        final isDisabled = label.contains("(Soon)");

        return GestureDetector(
          onTap: isDisabled
              ? null
              : () {
                  if (label == "Upload") {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const UploadPage()),
                    );
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CategoryGalleryPage(
                          category:
                              label.replaceAll("(Soon)", "").trim(),
                        ),
                      ),
                    );
                  }
                },
          child: Opacity(
            opacity: isDisabled ? 0.6 : 1,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: _isDarkMode ? Colors.grey[800] : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Image.asset(
                    icon,
                    width: 50,
                    height: 50,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.roboto(
                    fontSize: 12,
                    color: textColor,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 🌸 Outfit Tags Section
  Widget _buildOutfitTags(Color textColor) {
    final tags = [
      "Casual",
      "Traditional",
      "Party",
      "Festive",
      "Work",
      "Summer",
      "Winter",
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 10,
        children: tags
            .map(
              (tag) {
                final bool isSelected = tag == _selectedOutfitType;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedOutfitType = tag;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFED8F8F)
                          : const Color(0xFFED8F8F).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFFED8F8F)
                            : const Color(0xFFED8F8F).withOpacity(0.6),
                        width: 1.2,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color:
                                    const Color(0xFFED8F8F).withOpacity(0.35),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      tag,
                      style: GoogleFonts.roboto(
                        fontSize: 14,
                        color: isSelected ? Colors.white : textColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              },
            )
            .toList(),
      ),
    );
  }

  // 🌟 Shiny “Generate Outfit” Button Widget
// 🌟 Gender-Neutral Shiny “Generate Outfit” Button Widget
// 🌿 Elegant Nude “Generate Outfit” Button Widget
// 💛 Golden “Generate Outfit” Button Widget
Widget _buildShinyButton() {
  return StatefulBuilder(
    builder: (context, setState) {
      bool isPressed = false;

      return GestureDetector(
        onTapDown: (_) => setState(() => isPressed = true),
        onTapUp: (_) => setState(() => isPressed = false),
        onTapCancel: () => setState(() => isPressed = false),

        // ✅ The outfit generation logic (fully functional)
        onTap: () async {
          if (_userId == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Please log in again to generate outfits."),
                backgroundColor: Colors.redAccent,
              ),
            );
            return;
          }

          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => const Center(
              child: CircularProgressIndicator(color: Color(0xFFF1C40F)),
            ),
          );

          try {
            final outfit = await _generateOutfitSuggestion();
            if (!context.mounted) return;
            Navigator.pop(context);
            if (!context.mounted) return;

            if (outfit["insufficient"] == true) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                      "Not enough clothes uploaded to generate outfit!"),
                  backgroundColor: Colors.redAccent,
                ),
              );
              return;
            }

            if (outfit["error"] == true ||
                outfit["topUrl"] == null ||
                outfit["bottomUrl"] == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                      "We couldn't generate an outfit right now. Please try again."),
                  backgroundColor: Colors.redAccent,
                ),
              );
              return;
            }

            final double score = (outfit["score"] as double?) ?? 0.0;

            // 🪄 Navigate to Result Page
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => OutfitResultPage(
                  topUrl: outfit["topUrl"],
                  bottomUrl: outfit["bottomUrl"],
                  score: score,
                  outfitType:
                      (outfit["outfitType"] as String?) ?? _selectedOutfitType,
                ),
              ),
            );
          } catch (e) {
            if (!context.mounted) return;
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("Error generating outfit: $e"),
                backgroundColor: Colors.redAccent,
              ),
            );
          }
        },

        // ✨ Button UI
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          transform: Matrix4.identity()..scale(isPressed ? 0.97 : 1.0),
          padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color.fromARGB(255, 223, 143, 68), // soft amber-gold
                Color(0xFFF1C40F), // deep golden yellow
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(35),
            boxShadow: [
              BoxShadow(
                color: const Color.fromARGB(255, 210, 57, 98).withOpacity(0.5),
                blurRadius: isPressed ? 8 : 18,
                spreadRadius: isPressed ? 1 : 3,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              
              
              Text(
                "Generate Outfit",
                style: GoogleFonts.roboto(
                  fontSize: 18,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
}
