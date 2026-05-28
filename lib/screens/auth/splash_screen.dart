import 'package:flutter/material.dart';
import 'welcome_screen.dart'; // Ensure this path matches your folder structure

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _rotationController;

  @override
  void initState() {
    super.initState();

    // Initialize pulse animation for the logo
    _pulseController = AnimationController(
        duration: const Duration(milliseconds: 1500),
        vsync: this
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.05).animate(
        CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut)
    );

    // Initialize rotation animation for the outer ring
    _rotationController = AnimationController(
        duration: const Duration(milliseconds: 2000),
        vsync: this
    )..repeat();

    // Trigger navigation to the Welcome Screen
    _navigateToWelcome();
  }

  // Handle navigation safely using Future.delayed
  void _navigateToWelcome() async {
    // Wait for 5 seconds
    await Future.delayed(const Duration(seconds: 5));

    // Ensure the widget is still in the tree before navigating to prevent memory leaks
    if (!mounted) return;

    Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const WelcomeScreen())
    );
  }

  @override
  void dispose() {
    // Dispose animation controllers to free up resources
    _pulseController.dispose();
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: _pulseAnimation,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      RotationTransition(
                        turns: _rotationController,
                        child: SizedBox(
                          width: 110,
                          height: 110,
                          child: CircularProgressIndicator(
                            value: 0.35,
                            strokeWidth: 4,
                            backgroundColor: Colors.blue.withOpacity(0.15),
                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF0D253F)),
                          ),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                                color: Colors.blue.withOpacity(0.1),
                                blurRadius: 20,
                                spreadRadius: 5
                            )
                          ],
                        ),
                        child: const CircleAvatar(
                            radius: 45,
                            backgroundColor: Color(0xFF0D253F),
                            child: Icon(Icons.sync, size: 45, color: Colors.white)
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                    'Staff Sync',
                    style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0D253F)
                    )
                ),
                const SizedBox(height: 8),
                const Text(
                    'BIG GROW LANKA',
                    style: TextStyle(
                        fontSize: 13,
                        letterSpacing: 3,
                        color: Colors.grey,
                        fontWeight: FontWeight.w600
                    )
                ),
                const SizedBox(height: 40),
                Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildDot(0.3),
                      _buildDot(0.6),
                      _buildDot(1.0)
                    ]
                ),
              ],
            ),
          ),

          // Bottom wave decoration
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: ClipPath(
              clipper: ModernWaveClipper(),
              child: Container(
                height: 180,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      colors: [Color(0xFF4A729E), Color(0xFF0D253F)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to build loading dots
  Widget _buildDot(double opacity) {
    return Container(
        margin: const EdgeInsets.symmetric(horizontal: 5),
        width: 8,
        height: 8,
        decoration: BoxDecoration(
            color: const Color(0xFF0D253F).withOpacity(opacity),
            shape: BoxShape.circle
        )
    );
  }
}

// Custom clipper for the bottom wave effect
class ModernWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, 60);
    path.quadraticBezierTo(size.width / 4, 0, size.width / 2, 45);
    path.quadraticBezierTo(size.width * 0.75, 90, size.width, 30);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}