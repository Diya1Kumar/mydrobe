import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:mydrobe/constants/outfit_categories.dart';
import 'package:mydrobe/pages/dashboard.dart'; // 👈 Added import for Dashboard
import 'package:mydrobe/services/ml_services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OutfitResultPage extends StatefulWidget {
  final String topUrl;
  final String bottomUrl;
  final double score;
  final String outfitType;

  const OutfitResultPage({
    super.key,
    required this.topUrl,
    required this.bottomUrl,
    required this.score,
    required this.outfitType,
  });

  @override
  State<OutfitResultPage> createState() => _OutfitResultPageState();
}

class _OutfitResultPageState extends State<OutfitResultPage>
    with TickerProviderStateMixin {
  late AnimationController _topController;
  late AnimationController _bottomController;
  late AnimationController _fadeController;

  String hypeText = "You’re gonna slay this look 💃";
  final String baseUrl = "http://10.61.169.242:5050";
  String? _userId;

  @override
  void initState() {
    super.initState();

    final texts = [
      "You’re gonna slay this look 💃",
      "Dripping in confidence 😎",
      "This combo screams YOU 👑",
      "Absolutely flawless ✨",
      "I think you’ll rock this fit 🔥"
    ];
    hypeText = texts[Random().nextInt(texts.length)];

    _topController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _bottomController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );

    _topController.forward();
    Future.delayed(const Duration(milliseconds: 200),
        () => _bottomController.forward());
    Future.delayed(const Duration(milliseconds: 800),
        () => _fadeController.forward());

    _loadUserId();
  }

  @override
  void dispose() {
    _topController.dispose();
    _bottomController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadUserId() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _userId = prefs.getString('user_id');
    });
  }

  bool _matchesCategory(Map<String, dynamic> item, List<String> keywords) {
    final rawCategory = (item['category'] ?? '').toString().toLowerCase();
    final normalized = rawCategory.replaceAll(RegExp(r'[^a-z]'), '');
    for (final keyword in keywords) {
      final cleanKeyword =
          keyword.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
      if (cleanKeyword.isEmpty) continue;
      if (rawCategory.contains(cleanKeyword) ||
          normalized.contains(cleanKeyword)) {
        return true;
      }
    }
    return false;
  }

  Future<Map<String, dynamic>?> _fetchNewOutfit() async {
    if (_userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please log in again to generate outfits."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return null;
    }
    try {
      final response =
          await http.get(Uri.parse('$baseUrl/api/clothes/$_userId'));
      if (response.statusCode != 200) return null;
      final List<dynamic> clothes = jsonDecode(response.body);
      final List<Map<String, dynamic>> wardrobe =
          clothes.cast<Map<String, dynamic>>();

      final outfitConfig = kOutfitCategoryMap[widget.outfitType];
      final topKeywords =
          outfitConfig?['tops'] ?? kDefaultTopKeywords;
      final bottomKeywords =
          outfitConfig?['bottoms'] ?? kDefaultBottomKeywords;

      final tops = wardrobe
          .where((item) {
            final imageUrl = item["imageUrl"];
            if (imageUrl is! String || imageUrl.isEmpty) return false;
            return _matchesCategory(item, topKeywords);
          })
          .toList();

      final bottoms = wardrobe
          .where((item) {
            final imageUrl = item["imageUrl"];
            if (imageUrl is! String || imageUrl.isEmpty) return false;
            return _matchesCategory(item, bottomKeywords);
          })
          .toList();

      if (tops.isEmpty || bottoms.isEmpty) return null;
      final random = Random();
      final top = tops[random.nextInt(tops.length)];
      final bottom = bottoms[random.nextInt(bottoms.length)];
      return {
        "topUrl": top["imageUrl"],
        "bottomUrl": bottom["imageUrl"],
        "outfitType": widget.outfitType,
      };
    } catch (e) {
      print("⚠️ Outfit fetch error: $e");
      return null;
    }
  }

  Future<void> _generateNewOutfit() async {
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
        child: CircularProgressIndicator(color: Color(0xFFED8F8F)),
      ),
    );

    final outfit = await _fetchNewOutfit();
    if (!mounted) return;
    if (outfit == null) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Not enough items to generate another outfit!")));
      return;
    }

    final mlService = MLService();
    await mlService.loadModels();
    List<Float32List> embeddings = [
      Float32List.fromList(List.filled(2048, 0.5)),
      Float32List.fromList(List.filled(2048, 0.6)),
    ];
    double score = mlService.getCompatibilityScore(embeddings);
    if (!mounted) return;
    Navigator.pop(context);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => OutfitResultPage(
          topUrl: outfit["topUrl"],
          bottomUrl: outfit["bottomUrl"],
          score: score,
          outfitType: widget.outfitType,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true, // ✅ Fixes cutoff
      backgroundColor: Colors.transparent,
      body: Stack(
        alignment: Alignment.center,
        children: [
          // 🌸 Background same as dashboard
          Positioned.fill(
            child: Image.asset(
              "assets/images/dashboard_bg.png",
              fit: BoxFit.cover,
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // 🔙 Back Arrow (clean + working)
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, left: 8),
                    child: GestureDetector(
                      onTap: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const DashboardPage()),
                        );
                      },
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.9),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Image.asset(
                            "assets/images/arrow_back.png",
                            width: 24,
                            height: 24,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // 💬 Hype Text
                FadeTransition(
                  opacity: _fadeController,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 40, bottom: 0), // 👈 ADJUST HERE
                    child: Text(
                      hypeText,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.italianno(
                        fontSize: 40,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // 👚 + 👖 Outfit stacked in center
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(-1.2, 0),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(
                            parent: _topController, curve: Curves.easeOutBack)),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 330),
                          child: Image.network(
                            widget.topUrl,
                            width: 260,
                            height: 260,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(1.2, 0),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(
                            parent: _bottomController,
                            curve: Curves.easeOutBack)),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 130),
                          child: Image.network(
                            widget.bottomUrl,
                            width: 310,
                            height: 310,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 🔁 Try Another Outfit Button
                FadeTransition(
                  opacity: _fadeController,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 30, bottom: 40),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFED8F8F),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 30, vertical: 12),
                        elevation: 5,
                      ),
                      onPressed: _generateNewOutfit,
                     
                      label: Text(
                        "Try Another Outfit",
                        style: GoogleFonts.kodchasan(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
