import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import 'auth_page.dart';
import 'auth_wrapper.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _brandController;
  late AnimationController _backgroundController;
  late AnimationController _particleController;
  late AnimationController _taglineController;
  late AnimationController _creditsController;

  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _logoGlow;
  late Animation<double> _brandSlide;
  late Animation<double> _brandOpacity;
  late Animation<double> _backgroundGradient;
  late Animation<double> _particleFloat;
  late Animation<double> _taglineReveal;
  late Animation<double> _creditsReveal;
  late Animation<Offset> _logoPosition;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startBrandAnimation();
    _checkAuthAndNavigate(); // 🔄 moved logic here
  }

  Future<void> _checkAuthAndNavigate() async {
    final auth = FirebaseAuth.instance;
    final db = FirebaseDatabase.instance;

    // Wait for animations to play
    await Future.delayed(const Duration(milliseconds: 4500));

    final user = auth.currentUser;

    if (user == null) {
      _navigateTo(const AuthPage());
      return;
    }

    final snapshot = await db.ref('usersappauth/${user.uid}').get();

    if (snapshot.exists) {
      _navigateTo(const AuthWrapper());
    } else {
      await auth.signOut();
      _navigateTo(const AuthPage());
    }
  }

  void _navigateTo(Widget page) {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionDuration: const Duration(milliseconds: 800),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  void _initializeAnimations() {
    _logoController = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    );

    _brandController = AnimationController(
      duration: const Duration(milliseconds: 2200),
      vsync: this,
    );

    _backgroundController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );

    _particleController = AnimationController(
      duration: const Duration(milliseconds: 4000),
      vsync: this,
    )..repeat();

    _taglineController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _creditsController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _logoScale = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: const Cubic(0.23, 1, 0.32, 1)),
    );

    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: const Interval(0.2, 0.8)),
    );

    _logoGlow = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: const Interval(0.4, 1.0)),
    );

    _logoPosition = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
      CurvedAnimation(parent: _logoController, curve: const Cubic(0.23, 1, 0.32, 1)),
    );

    _brandSlide = Tween<double>(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(parent: _brandController, curve: const Cubic(0.23, 1, 0.32, 1)),
    );

    _brandOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _brandController, curve: const Interval(0.3, 0.9)),
    );

    _backgroundGradient = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _backgroundController, curve: Curves.easeInOut),
    );

    _particleFloat = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _particleController, curve: Curves.linear),
    );

    _taglineReveal = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _taglineController, curve: const Cubic(0.23, 1, 0.32, 1)),
    );

    _creditsReveal = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _creditsController, curve: const Cubic(0.23, 1, 0.32, 1)),
    );
  }

  void _startBrandAnimation() async {
    _backgroundController.forward();
    await Future.delayed(const Duration(milliseconds: 400));
    _logoController.forward();
    await Future.delayed(const Duration(milliseconds: 800));
    _brandController.forward();
    await Future.delayed(const Duration(milliseconds: 1200));
    _taglineController.forward();
    await Future.delayed(const Duration(milliseconds: 800));
    _creditsController.forward();
  }

  @override
  void dispose() {
    _logoController.dispose();
    _brandController.dispose();
    _backgroundController.dispose();
    _particleController.dispose();
    _taglineController.dispose();
    _creditsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(
        children: [
          AnimatedBuilder(
            animation: _backgroundController,
            builder: (context, child) {
              return Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.3, -0.4),
                    radius: 1.5,
                    colors: [
                      Color.lerp(const Color(0xFF1A0B2E), const Color(0xFF7C3AED), _backgroundGradient.value * 0.3)!,
                      Color.lerp(const Color(0xFF0F0415), const Color(0xFF3B1F7A), _backgroundGradient.value * 0.4)!,
                      const Color(0xFF0A0A0A),
                    ],
                  ),
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: _particleController,
            builder: (context, child) {
              return CustomPaint(
                size: Size(size.width, size.height),
                painter: PremiumParticlesPainter(_particleFloat.value),
              );
            },
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: _logoController,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(
                        _logoPosition.value.dx * size.width,
                        _logoPosition.value.dy * size.height,
                      ),
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: Opacity(
                          opacity: _logoOpacity.value,
                          child: Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.deepPurple.withOpacity(_logoGlow.value * 0.4),
                                  blurRadius: 40,
                                  spreadRadius: 10,
                                ),
                                BoxShadow(
                                  color: Colors.purple.withOpacity(_logoGlow.value * 0.6),
                                  blurRadius: 80,
                                  spreadRadius: 20,
                                ),
                                BoxShadow(
                                  color: Colors.white.withOpacity(_logoGlow.value * 0.1),
                                  blurRadius: 120,
                                  spreadRadius: 30,
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(70),
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    colors: [
                                      Colors.orange.shade400,
                                      Colors.deepOrange.shade600,
                                      Colors.orange.shade800,
                                    ],
                                  ),
                                ),
                                child: const Icon(
                                  Icons.sports_basketball,
                                  size: 80,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 60),
                AnimatedBuilder(
                  animation: _brandController,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, _brandSlide.value),
                      child: Opacity(
                        opacity: _brandOpacity.value,
                        child: Column(
                          children: [
                            ShaderMask(
                              shaderCallback: (bounds) => const LinearGradient(
                                colors: [Colors.white, Color(0xFFE0E0E0), Colors.white],
                              ).createShader(bounds),
                              child: const Text(
                                'SLAMVIEW',
                                style: TextStyle(
                                  fontSize: 48,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 8.0,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              height: 2,
                              width: 120,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.transparent,
                                    Colors.orange.shade400,
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                AnimatedBuilder(
                  animation: _taglineController,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _taglineReveal.value,
                      child: Text(
                        'POWERED BY SLAMSTAT',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 4.0,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 40),
                AnimatedBuilder(
                  animation: _taglineController,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _taglineReveal.value,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.orange.shade600.withOpacity(0.2),
                              Colors.deepOrange.shade700.withOpacity(0.3),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: Colors.orange.shade400.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.sports_basketball, color: Colors.orange.shade300, size: 16),
                            const SizedBox(width: 8),
                            const Text(
                              'ELEVATE YOUR GAME',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(Icons.sports_basketball, color: Colors.orange.shade300, size: 16),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                // Developer Credits
                AnimatedBuilder(
                  animation: _creditsController,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _creditsReveal.value,
                      child: Text(
                        'Designed and Developed by\nAryant Kumar and Suraj Kumar',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 1.0,
                          height: 1.4,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 80,
            left: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: _brandController,
              builder: (context, child) {
                return Opacity(
                  opacity: _brandOpacity.value * 0.8,
                  child: Column(
                    children: [
                      SizedBox(
                        width: 40,
                        height: 40,
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.orange.shade400),
                          strokeWidth: 2,
                          backgroundColor: Colors.white.withOpacity(0.1),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'LOADING EXPERIENCE',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 2.0,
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
    );
  }
}

class PremiumParticlesPainter extends CustomPainter {
  final double animation;
  PremiumParticlesPainter(this.animation);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < 15; i++) {
      final progress = (animation + i * 0.1) % 1.0;
      final x = size.width * 0.1 + (size.width * 0.8) * ((i * 47) % 100) / 100;
      final y = size.height + 100 - (size.height + 200) * progress;

      final opacity = math.sin(progress * math.pi) * 0.6;
      final particleSize = 2.0 + math.sin(animation * 2 * math.pi + i) * 1.0;

      paint.color = Color.lerp(
        Colors.purple.shade300,
        Colors.orange.shade300,
        (i % 3) / 2.0,
      )!
          .withOpacity(opacity);

      canvas.drawCircle(Offset(x, y), particleSize, paint);
      paint.color = paint.color.withOpacity(opacity * 0.3);
      canvas.drawCircle(Offset(x, y), particleSize * 2, paint);
    }

    final streakPaint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 5; i++) {
      final angle = (animation * 0.5 + i * 0.4) * 2 * math.pi;
      final startX = size.width * 0.5 + math.cos(angle) * 200;
      final startY = size.height * 0.5 + math.sin(angle) * 200;
      final endX = size.width * 0.5 + math.cos(angle) * 300;
      final endY = size.height * 0.5 + math.sin(angle) * 300;

      canvas.drawLine(Offset(startX, startY), Offset(endX, endY), streakPaint);
    }
  }

  @override
  bool shouldRepaint(PremiumParticlesPainter oldDelegate) =>
      oldDelegate.animation != animation;
}