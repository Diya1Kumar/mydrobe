import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'dashboard.dart';
import 'questions_widgets.dart';

class QuestionFlowPage extends StatefulWidget {
  const QuestionFlowPage({super.key});

  @override
  State<QuestionFlowPage> createState() => _QuestionFlowPageState();
}

class _QuestionFlowPageState extends State<QuestionFlowPage> {
  // 1 = Goal, 2 = Last satisfied, 3 = Age, 4 = Skin color,
  // 5 = Gender, 6 = Body shape, 7 = Final “We’ve decoded…”
  int step = 1;

  String? goal;
  String? satisfied;
  String? age;
  String? skin;
  String? gender;
  String? bodyShape;

  bool _loadingProfile = true;
  bool _savingProfile = false;

  static const _brandBrown = Color(0xFF8B5E55);
  static const _baseUrl = "http://10.61.169.242:5050";

  @override
  void initState() {
    super.initState();
    debugAsset('assets/images/triangle.png');
    debugAsset('assets/images/pear.png');
    debugAsset('assets/images/rectangle.png');
    debugAsset('assets/images/hourglass.png');
    debugAsset('assets/images/oval.png');
    _loadExistingProfile();
  }

  Future<void> debugAsset(String path) async {
    final manifest = await rootBundle.loadString('AssetManifest.json');
    if (manifest.contains(path)) {
      debugPrint('✅ In bundle: $path');
    } else {
      debugPrint('❌ NOT in bundle: $path');
    }
  }

  void next() => setState(() => step = (step + 1).clamp(1, 7));
  void back() => setState(() => step = (step - 1).clamp(1, 7));

  /// Prevent going forward without a choice on selection steps.
  VoidCallback _guardNext(String? value) {
    return () {
      if (value == null || value.isEmpty) {
        _showSnack('Please select an option to continue');
        return;
      }
      next();
    };
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _loadExistingProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("auth_token");
      if (token == null) {
        if (mounted) {
          setState(() => _loadingProfile = false);
        }
        return;
      }

      final res = await http.get(
        Uri.parse("$_baseUrl/api/users/me/style-profile"),
        headers: {"Authorization": "Bearer $token"},
      );

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final profile = decoded["styleProfile"] as Map<String, dynamic>?;
        if (profile != null) {
          setState(() {
            goal = profile["goal"] as String?;
            satisfied = profile["satisfied"] as String?;
            age = profile["ageRange"] as String?;
            skin = profile["skinTone"] as String?;
            gender = profile["gender"] as String?;
            bodyShape = profile["bodyShape"] as String?;
          });
        }
      } else if (res.statusCode == 401) {
        _showSnack('Session expired. Please log in again.');
      }
    } catch (e) {
      debugPrint('Failed to load style profile: $e');
    } finally {
      if (mounted) {
        setState(() => _loadingProfile = false);
      }
    }
  }

  Future<bool> _submitAnswers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("auth_token");
    if (token == null) {
      _showSnack('Please log in to continue.');
      return false;
    }

    if (mounted) {
      setState(() => _savingProfile = true);
    }

    try {
      final res = await http.put(
        Uri.parse("$_baseUrl/api/users/me/style-profile"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "goal": goal,
          "satisfied": satisfied,
          "ageRange": age,
          "skinTone": skin,
          "gender": gender,
          "bodyShape": bodyShape,
        }),
      );

      if (res.statusCode == 200) {
        return true;
      }

      String errorMessage = 'Failed to save your answers. Please try again.';
      try {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        if (decoded["message"] is String) {
          errorMessage = decoded["message"] as String;
        }
      } catch (_) {
        // ignore json decode error for non-json response
      }
      _showSnack(errorMessage);
      return false;
    } catch (e) {
      _showSnack('Unable to save answers. Check your connection.');
      return false;
    } finally {
      if (mounted) {
        setState(() => _savingProfile = false);
      }
    }
  }

  Future<void> _completeFlow() async {
    final saved = await _submitAnswers();
    if (!mounted || !saved) return;
    setState(() => step = 7);
  }

  Future<void> _handleBodyShapeNext() async {
    if (bodyShape == null || bodyShape!.isEmpty) {
      _showSnack('Please select an option to continue');
      return;
    }
    await _completeFlow();
  }

  Future<void> _handleGenderNext() async {
    if (gender == null || gender!.isEmpty) {
      _showSnack('Please select an option to continue');
      return;
    }
    if (gender == 'Male') {
      if (mounted) {
        setState(() => bodyShape = null);
      }
      await _completeFlow();
    } else {
      next();
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      // Hardware back button goes to previous step (unless on step 1)
      onWillPop: () async {
        if (_savingProfile) {
          return false;
        }
        if (step > 1) {
          back();
          return false;
        }
        return true;
      },
      child: Scaffold(
        body: Stack(
          children: [
            // Page-specific background
            Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage("assets/images/q_bg.png"),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            // Foreground
            SafeArea(
              child: _loadingProfile
                  ? Center(
                      child: CircularProgressIndicator(
                        valueColor: const AlwaysStoppedAnimation<Color>(_brandBrown),
                      ),
                    )
                  : AbsorbPointer(
                      absorbing: _savingProfile,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: _buildStep(context),
                      ),
                    ),
            ),
            if (_savingProfile)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.2),
                  alignment: Alignment.center,
                  child: const CircularProgressIndicator(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep(BuildContext context) {
    switch (step) {
      case 1:
        return _QuestionScaffold(
          key: const ValueKey('q1'),
          titleTop: 'About you',
          title: 'What is your main goal when it comes to your wardrobe?',
          options: const [
            'Discover my best color palette',
            'Boost Confidence',
            'Shop Smarter',
            'Create a stylish wardrobe',
            'Stay comfortable',
          ],
          selected: goal,
          onSelect: (v) => setState(() => goal = v),
          onBack: null, // first screen → no back arrow
          onNext: _guardNext(goal),
        );

      case 2:
        return _QuestionScaffold(
          key: const ValueKey('q2'),
          titleTop: 'About you',
          title:
              'When did you last feel truly satisfied with your overall look and style?',
          options: const [
            'I`m always satisfied',
            'Less than a year ago',
            '2–3 years ago',
            'More than 5 years ago',
            'Never',
          ],
          selected: satisfied,
          onSelect: (v) => setState(() => satisfied = v),
          onBack: back,
          onNext: _guardNext(satisfied),
        );

      case 3:
        return _QuestionScaffold(
          key: const ValueKey('q3'),
          titleTop: 'About you',
          title: "What’s your age?",
          options: const ['15–20', '20–30', '30–40', '40–50', '50+'],
          selected: age,
          onSelect: (v) => setState(() => age = v),
          onBack: back,
          onNext: _guardNext(age),
        );

      case 4:
        return _SkinColor(
          key: const ValueKey('q4'),
          selected: skin,
          onSelect: (v) => setState(() => skin = v),
          onBack: back,
          onNext: _guardNext(skin),
        );

      
      case 5:
        return _QuestionScaffold(
          key: const ValueKey('q5'),
          titleTop: 'About you',
          title: "What’s your Gender?",
          options: const ['Female', 'Male', 'Prefer not to say'],
          selected: gender,
          onSelect: (v) => setState(() => gender = v),
          onBack: back,
          onNext: () {
            _handleGenderNext();
          },
        );

      case 6:
        return _BodyShape(
          key: const ValueKey('q6'),
          selected: bodyShape,
          onSelect: (v) => setState(() => bodyShape = v),
          onBack: back,
          onNext: () {
            _handleBodyShapeNext();
          },
        );

      case 7:
      default:
        return const _Decoded(key: ValueKey('final'));
    }
  }
}

/// --------------------------------------
/// Generic “About you” screen with pills
/// --------------------------------------
class _QuestionScaffold extends StatelessWidget {
  final String titleTop;
  final String title;
  final List<String> options;
  final String? selected;
  final ValueChanged<String> onSelect;
  final VoidCallback? onBack; // null = hide back arrow
  final VoidCallback onNext;

  const _QuestionScaffold({
    super.key,
    required this.titleTop,
    required this.title,
    required this.options,
    required this.onSelect,
    required this.onNext,
    required this.selected,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 20),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Text(
            titleTop,
            style: GoogleFonts.kodchasan(fontSize: 16, color: Colors.black87),
          ),
          const SizedBox(height: 60),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.kodchasan(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 30),
          ...options.map(
            (o) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: PillOption(
                label: o,
                selected: selected == o,
                onTap: () => onSelect(o),
              ),
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (onBack != null) ArrowBack(onTap: onBack!),
              const Spacer(),
              ArrowNext(onTap: onNext),
            ],
          ),
        ],
      ),
    );
  }
}

/// ---------------------
/// Skin color selector
/// ---------------------
class _SkinColor extends StatelessWidget {
  final String? selected;
  final ValueChanged<String> onSelect;
  final VoidCallback onNext;
  final VoidCallback onBack;

  const _SkinColor({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.onNext,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      ('Fair-light', Color(0xFFF4E1D2)),
      ('Medium', Color(0xFFD9AE94)),
      ('Brown', Color(0xFFB07B62)),
      ('Tan/Dark', Color(0xFF8C5C47)),
      ('Deep/Rich', Color(0xFF5E3B2E)),
      ('I choose not to share', null),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Text('About you', style: GoogleFonts.kodchasan(fontSize: 16)),
          const SizedBox(height: 16),
          Text(
            "What’s your skin color?",
            style: GoogleFonts.kodchasan(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 22),
          ...items.map((e) {
            final label = e.$1;
            final swatch = e.$2;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: PillOption(
                label: label,
                prefix: swatch == null
                    ? null
                    : Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: swatch,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black12),
                        ),
                      ),
                selected: selected == label,
                onTap: () => onSelect(label),
              ),
            );
          }),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ArrowBack(onTap: onBack),
              const Spacer(),
              ArrowNext(onTap: onNext),
            ],
          ),
        ],
      ),
    );
  }
}

/// ----------------------
/// Body shape grid page
/// ----------------------
class _BodyShape extends StatelessWidget {
  final String? selected;
  final ValueChanged<String> onSelect;
  final VoidCallback onNext;
  final VoidCallback onBack;

  const _BodyShape({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.onNext,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    // Strongly type this for safety.
    const List<Map<String, String>> shapes = [
      {'label': 'APPLE', 'asset': 'assets/images/apple.png'},
      {'label': 'INVERTED TRIANGLE', 'asset': 'assets/images/triangle.png'},
      {'label': 'PEAR / TRIANGLE', 'asset': 'assets/images/pear.png'},
      {'label': 'RECTANGLE', 'asset': 'assets/images/rectangle.png'},
      {'label': 'HOURGLASS', 'asset': 'assets/images/hourglass.png'},
      {'label': 'OVAL', 'asset': 'assets/images/oval.png'},
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        children: [
          Text('About you', style: GoogleFonts.kodchasan(fontSize: 18)),
          const SizedBox(height: 14),
          Text(
            'What is your body shape?',
            style: GoogleFonts.kodchasan(
              fontSize: 19,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 18),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: shapes.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.85,
            ),
            itemBuilder: (context, i) {
              final label = shapes[i]['label']!;
              final asset = shapes[i]['asset']!;
              final isSel = selected == label;

              return GestureDetector(
                onTap: () => onSelect(label),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSel ? const Color(0xFF8B5E55) : Colors.black12,
                      width: isSel ? 2 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(.06),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Expanded(child: Image.asset(asset, fit: BoxFit.contain)),
                      const SizedBox(height: 8),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.kodchasan(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ArrowBack(onTap: onBack),
              const Spacer(),
              ArrowNext(onTap: onNext),
            ],
          ),
        ],
      ),
    );
  }
}

/// ----------------------------------
/// Final “We’ve decoded your style”
/// ----------------------------------
class _Decoded extends StatefulWidget {
  const _Decoded({super.key});

  @override
  State<_Decoded> createState() => _DecodedState();
}

class _DecodedState extends State<_Decoded> {
  @override
  void initState() {
    super.initState();
    // Auto transition after 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DashboardPage()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 🎨 Page-specific background for the decoded screen
        Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage("assets/images/style_bg.png"),
              // ^^^ use your actual asset (e.g. "assets/images/set_bg.png")
              fit: BoxFit.cover,
            ),
          ),
        ),
        // Content
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "We’ve decoded your\nunique style!",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.kodchasan(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  "Are you ready to try some\nnew outfit ideas?",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.kodchasan(
                    fontSize: 14,
                    color: Colors.black.withOpacity(.7),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  "LET’S START!",
                  style: GoogleFonts.kodchasan(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 26),

                // Optional: let users skip the wait
                // PrimaryButton(
                //   label: "Continue",
                //   onPressed: () {
                //     Navigator.pushReplacement(
                //       context,
                //       MaterialPageRoute(builder: (_) => const DashboardPage()),
                //     );
                //   },
                // ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// ----------------------
/// Back arrow (local UI)
/// ----------------------
