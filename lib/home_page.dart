import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'auth_page.dart';
import 'live_matches_page.dart';
import 'teams_page.dart';
import 'completed_matches_page.dart';
import 'followed_teams_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  int liveCount = 0;
  int followingCount = 0;
  Timer? _timer;
  bool hasInitialLoaded = false;
  late AnimationController _bounceController;
  late AnimationController _slideController;
  late Animation<double> _bounceAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _requestNotificationPermission();
    _fetchQuickStats(initial: true);
    _timer = Timer.periodic(const Duration(seconds: 2), (_) {
      _fetchQuickStats();
    });
  }

  void _initializeAnimations() {
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _bounceAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _bounceController,
      curve: Curves.elasticOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    // Start animations
    _bounceController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _bounceController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  Future<void> _requestNotificationPermission() async {
    final messaging = FirebaseMessaging.instance;

    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('✅ Notification permission granted.');
    } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
      debugPrint('⚠️ Provisional permission granted.');
    } else {
      debugPrint('❌ Notification permission denied.');
    }
  }

  Future<void> _fetchQuickStats({bool initial = false}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !mounted) return;

    final db = FirebaseDatabase.instance.ref();

    try {
      final results = await Future.wait([
        db.child('live_score').get(),
        db.child('custom_live_score').get(),
        db.child('usersappauth/${user.uid}/followed_teams').get(),
      ]);

      final liveScoreSnapshot = results[0];
      final customLiveScoreSnapshot = results[1];
      final followedSnapshot = results[2];

      int live = 0;
      if (liveScoreSnapshot.exists) {
        live += liveScoreSnapshot.children
            .where((e) => e.child('live').value == true)
            .length;
      }
      if (customLiveScoreSnapshot.exists) {
        live += customLiveScoreSnapshot.children
            .where((e) => e.child('live').value == true)
            .length;
      }

      int following = followedSnapshot.exists ? followedSnapshot.children.length : 0;

      if (mounted) {
        setState(() {
          liveCount = live;
          followingCount = following;
          if (initial) hasInitialLoaded = true;
        });
      }
    } catch (e) {
      debugPrint('Quick stats fetch error: $e');
    }
  }

  void _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AuthPage()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: AnimatedBuilder(
          animation: _bounceAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _bounceAnimation.value,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.orange.shade600,
                          Colors.deepOrange.shade700,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.orange.withOpacity(0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.sports_basketball,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [
                        Colors.orange.shade600,
                        Colors.deepOrange.shade800,
                      ],
                    ).createShader(bounds),
                    child: const Text(
                      'SlamView',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 24,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        backgroundColor: colorScheme.surface.withOpacity(0.95),
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colorScheme.error.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Icon(
                  Icons.logout_rounded,
                  color: colorScheme.error,
                  size: 20,
                ),
              ),
              onPressed: () => _logout(context),
              tooltip: 'Logout',
            ),
          ),
        ],
      ),
      body: !hasInitialLoaded
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: Colors.orange.shade600,
              strokeWidth: 3,
            ),
            const SizedBox(height: 16),
            Text(
              'Loading your basketball dashboard...',
              style: TextStyle(
                color: colorScheme.onSurface.withOpacity(0.7),
                fontSize: 16,
              ),
            ),
          ],
        ),
      )
          : Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDarkMode
                ? [
              colorScheme.surface,
              colorScheme.background,
            ]
                : [
              Colors.orange.shade50.withOpacity(0.3),
              colorScheme.background,
            ],
          ),
        ),
        child: RefreshIndicator(
          onRefresh: () => _fetchQuickStats(initial: true),
          color: Colors.orange.shade600,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(
              left: 16,
              right: 16,
              top: 120, // Increased top padding for AppBar
              bottom: 32,
            ),
            child: SlideTransition(
              position: _slideAnimation,
              child: Column(
                children: [
                  _buildWelcomeBanner(context, isDarkMode, colorScheme),
                  const SizedBox(height: 32), // Increased spacing
                  _buildNavigationGrid(context, colorScheme, isDarkMode),
                  const SizedBox(height: 32), // Increased spacing
                  _buildQuickStats(context, colorScheme),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeBanner(BuildContext context, bool isDarkMode, ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32), // Increased padding
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDarkMode
              ? [
            Colors.orange.shade800,
            Colors.deepOrange.shade900,
            Colors.red.shade900,
          ]
              : [
            Colors.orange.shade400,
            Colors.deepOrange.shade500,
            Colors.red.shade600,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.4),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.deepOrange.withOpacity(0.2),
            blurRadius: 40,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12), // Increased padding
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16), // Increased radius
                ),
                child: const Text(
                  '🏀',
                  style: TextStyle(fontSize: 28), // Increased font size
                ),
              ),
              const SizedBox(width: 16), // Increased spacing
              const Expanded(
                child: Text(
                  'Game Time!',
                  style: TextStyle(
                    fontSize: 32, // Increased font size
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16), // Increased spacing
          Text(
            'Stay courtside with live scores, team stats, and never miss a buzzer-beater moment',
            style: TextStyle(
              fontSize: 18, // Increased font size
              color: Colors.white.withOpacity(0.95),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 24), // Increased spacing
          Row(
            children: [
              _buildMiniStat('🔴 Live', '$liveCount'),
              const SizedBox(width: 24), // Increased spacing
              _buildMiniStat('❤️ Following', '$followingCount'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), // Increased padding
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(24), // Increased radius
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14, // Increased font size
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 10), // Increased spacing
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), // Increased padding
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12), // Increased radius
            ),
            child: Text(
              value,
              style: TextStyle(
                color: Colors.orange.shade800,
                fontSize: 14, // Increased font size
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationGrid(BuildContext context, ColorScheme colorScheme, bool isDarkMode) {
    final cards = [
      {
        'icon': Icons.live_tv_rounded,
        'label': 'Live Matches',
        'subtitle': 'Watch the action',
        'color': Colors.red.shade600,
        'gradient': [Colors.red.shade500, Colors.red.shade700],
        'page': const LiveMatchesPage(),
      },
      {
        'icon': Icons.groups_rounded,
        'label': 'Teams',
        'subtitle': 'Squad profiles',
        'color': Colors.blue.shade600,
        'gradient': [Colors.blue.shade500, Colors.blue.shade700],
        'page': const TeamsPage(),
      },
      {
        'icon': Icons.sports_basketball_rounded,
        'label': 'Completed',
        'subtitle': 'Game results',
        'color': Colors.green.shade600,
        'gradient': [Colors.green.shade500, Colors.green.shade700],
        'page': const CompletedMatchesPage(),
      },
      {
        'icon': Icons.favorite_rounded,
        'label': 'Followed',
        'subtitle': 'Your favorites',
        'color': Colors.purple.shade600,
        'gradient': [Colors.purple.shade500, Colors.purple.shade700],
        'page': const FollowedTeamsPage(),
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.0, // Adjusted aspect ratio for better proportions
        crossAxisSpacing: 20, // Increased spacing
        mainAxisSpacing: 20, // Increased spacing
      ),
      itemCount: cards.length,
      itemBuilder: (context, index) {
        final card = cards[index];
        return _buildNavigationCard(
          context: context,
          icon: card['icon'] as IconData,
          label: card['label'] as String,
          subtitle: card['subtitle'] as String,
          color: card['color'] as Color,
          gradient: card['gradient'] as List<Color>,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => card['page'] as Widget),
            );
          },
        );
      },
    );
  }

  Widget _buildNavigationCard({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
    required List<Color> gradient,
    required VoidCallback onPressed,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(24), // Increased radius
          border: Border.all(
            color: colorScheme.outline.withOpacity(0.1),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isDarkMode
                  ? Colors.black.withOpacity(0.4)
                  : color.withOpacity(0.1),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: isDarkMode
                  ? Colors.black.withOpacity(0.2)
                  : Colors.white.withOpacity(0.7),
              blurRadius: 1,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24), // Increased radius
          child: Stack(
            children: [
              // Gradient overlay
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: 90, // Increased size
                  height: 90, // Increased size
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color.withOpacity(0.1),
                        color.withOpacity(0.05),
                      ],
                    ),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(45), // Increased radius
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24), // Increased padding
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16), // Increased padding
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: gradient),
                        borderRadius: BorderRadius.circular(18), // Increased radius
                        boxShadow: [
                          BoxShadow(
                            color: color.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        icon,
                        color: Colors.white,
                        size: 28, // Increased icon size
                      ),
                    ),
                    const Spacer(),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 20, // Increased font size
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6), // Increased spacing
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14, // Increased font size
                        color: colorScheme.onSurface.withOpacity(0.7),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickStats(BuildContext context, ColorScheme colorScheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28), // Increased padding
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24), // Increased radius
        border: Border.all(
          color: colorScheme.outline.withOpacity(0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12), // Increased padding
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.orange.shade400,
                      Colors.deepOrange.shade600,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16), // Increased radius
                ),
                child: const Icon(
                  Icons.trending_up_rounded,
                  color: Colors.white,
                  size: 24, // Increased icon size
                ),
              ),
              const SizedBox(width: 16), // Increased spacing
              Text(
                'Dashboard Overview',
                style: TextStyle(
                  fontSize: 22, // Increased font size
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24), // Increased spacing
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  context: context,
                  icon: Icons.live_tv,
                  label: 'Live Games',
                  value: '$liveCount',
                  color: Colors.red.shade600,
                ),
              ),
              const SizedBox(width: 20), // Increased spacing
              Expanded(
                child: _buildStatCard(
                  context: context,
                  icon: Icons.favorite,
                  label: 'Followed Teams',
                  value: '$followingCount',
                  color: Colors.purple.shade600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(20), // Increased padding
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20), // Increased radius
        border: Border.all(
          color: color.withOpacity(0.2),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 28, // Increased icon size
          ),
          const SizedBox(height: 12), // Increased spacing
          Text(
            value,
            style: TextStyle(
              fontSize: 28, // Increased font size
              fontWeight: FontWeight.w900,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6), // Increased spacing
          Text(
            label,
            style: TextStyle(
              fontSize: 14, // Increased font size
              color: colorScheme.onSurface.withOpacity(0.7),
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}