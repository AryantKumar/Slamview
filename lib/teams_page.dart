import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TeamsPage extends StatefulWidget {
  const TeamsPage({super.key});

  @override
  State<TeamsPage> createState() => _TeamsPageState();
}

class _TeamsPageState extends State<TeamsPage> with TickerProviderStateMixin {
  List<Map<String, dynamic>> boysTeams = [];
  List<Map<String, dynamic>> girlsTeams = [];
  Set<String> followedTeams = {};
  bool isLoading = true;
  final user = FirebaseAuth.instance.currentUser;
  Timer? _refreshTimer;
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _bounceAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
    );

    fetchFollowedTeams();
    fetchTeams(showLoading: true);
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _bounceController.dispose();
    super.dispose();
  }

  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      fetchTeams();
    });
  }

  Future<void> fetchFollowedTeams() async {
    if (user == null) return;

    final ref = FirebaseDatabase.instance.ref('usersappauth/${user!.uid}/followed_teams');
    final snapshot = await ref.get();

    if (snapshot.exists) {
      final List list = snapshot.value as List;
      setState(() {
        followedTeams = Set<String>.from(list.map((e) => e.toString()));
      });
    }
  }

  Future<void> fetchTeams({bool showLoading = false}) async {
    if (showLoading) {
      setState(() => isLoading = true);
    }

    final dbRef = FirebaseDatabase.instance.ref().child('teams');

    try {
      final allTeamsSnapshot = await dbRef.get();
      final List<Map<String, dynamic>> boys = [];
      final List<Map<String, dynamic>> girls = [];

      if (allTeamsSnapshot.exists) {
        for (var userEntry in allTeamsSnapshot.children) {
          final genderNodes = userEntry.value as Map;

          // Boys Teams
          if (genderNodes.containsKey('boys')) {
            final boysMap = genderNodes['boys'] as Map;
            boysMap.forEach((teamKey, teamData) {
              final team = teamData as Map;
              Map<String, dynamic> players = {};
              if (team['players'] is List) {
                for (var player in team['players']) {
                  if (player is Map && player['name'] != null) {
                    players[player['name']] = player['score'] ?? 0;
                  }
                }
              }
              boys.add({
                'teamName': team['teamName'] ?? teamKey,
                'players': players,
                'gender': 'boys',
              });
            });
          }

          // Girls Teams
          if (genderNodes.containsKey('girls')) {
            final girlsMap = genderNodes['girls'] as Map;
            girlsMap.forEach((teamKey, teamData) {
              final team = teamData as Map;
              Map<String, dynamic> players = {};
              if (team['players'] is List) {
                for (var player in team['players']) {
                  if (player is Map && player['name'] != null) {
                    players[player['name']] = player['score'] ?? 0;
                  }
                }
              }
              girls.add({
                'teamName': team['teamName'] ?? teamKey,
                'players': players,
                'gender': 'girls',
              });
            });
          }
        }
      }

      setState(() {
        boysTeams = boys;
        girlsTeams = girls;
        if (showLoading) isLoading = false;
      });
    } catch (e) {
      if (showLoading) {
        setState(() => isLoading = false);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error fetching teams: $e'),
          backgroundColor: _getBasketballGradient().colors.first,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> toggleFollow(String gender, String teamName) async {
    if (user == null) return;

    // Haptic feedback for better UX
    HapticFeedback.lightImpact();

    final key = "${gender}_$teamName";
    final ref = FirebaseDatabase.instance.ref('usersappauth/${user!.uid}/followed_teams');

    setState(() {
      if (followedTeams.contains(key)) {
        followedTeams.remove(key);
      } else {
        followedTeams.add(key);
      }
    });

    await ref.set(followedTeams.toList());
  }

  // Enhanced Basketball-themed gradients and colors
  LinearGradient _getBasketballGradient() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LinearGradient(
      colors: isDark
          ? [const Color(0xFFFF6B35), const Color(0xFFE63946), const Color(0xFFD62828)]
          : [const Color(0xFFFF8500), const Color(0xFFFF6B35), const Color(0xFFE63946)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  LinearGradient _getCourtGradient() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LinearGradient(
      colors: isDark
          ? [const Color(0xFF1A1A1A), const Color(0xFF2D2D2D), const Color(0xFF1A1A1A)]
          : [const Color(0xFFFFF8E1), const Color(0xFFF5F5DC), const Color(0xFFEFEBE0)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  LinearGradient _getAccentGradient() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LinearGradient(
      colors: isDark
          ? [const Color(0xFF4A4A4A), const Color(0xFF6A6A6A)]
          : [const Color(0xFFBDBDBD), const Color(0xFF9E9E9E)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  Color _getPrimaryColor() {
    return Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFFF6B35)
        : const Color(0xFFFF8500);
  }

  Widget _buildEnhancedBasketballIcon({double size = 28}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: _getBasketballGradient(),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: _getPrimaryColor().withOpacity(0.4),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: CustomPaint(
        painter: EnhancedBasketballPainter(
          lineColor: Colors.white,
          lineWidth: 1.5,
        ),
      ),
    );
  }

  Widget buildEnhancedTeamCard(String teamName, Map<String, dynamic> players, String gender) {
    final key = "${gender}_$teamName";
    final isFollowed = followedTeams.contains(key);
    final hasPlayers = players.isNotEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: _getCourtGradient(),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.3) : Colors.grey.withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(0, 6),
            spreadRadius: 0,
          ),
          if (isFollowed) BoxShadow(
            color: _getPrimaryColor().withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 0),
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          backgroundColor: Colors.transparent,
          collapsedBackgroundColor: Colors.transparent,
          iconColor: _getPrimaryColor(),
          collapsedIconColor: _getPrimaryColor(),
          shape: const Border(),
          title: Row(
            children: [
              _buildEnhancedBasketballIcon(size: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      teamName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: isDark ? Colors.white : Colors.black87,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      "${players.length} ${players.length == 1 ? 'Player' : 'Players'}",
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _bounceAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _bounceAnimation.value,
                    child: GestureDetector(
                      onTapDown: (_) => _bounceController.forward(),
                      onTapUp: (_) => _bounceController.reverse(),
                      onTapCancel: () => _bounceController.reverse(),
                      onTap: () => toggleFollow(gender, teamName),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        decoration: BoxDecoration(
                          gradient: isFollowed ? _getBasketballGradient() : null,
                          color: isFollowed ? null : Colors.transparent,
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(
                            color: _getPrimaryColor(),
                            width: 2,
                          ),
                          boxShadow: isFollowed ? [
                            BoxShadow(
                              color: _getPrimaryColor().withOpacity(0.4),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ] : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isFollowed ? Icons.favorite : Icons.favorite_border,
                              color: isFollowed ? Colors.white : _getPrimaryColor(),
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isFollowed ? 'Following' : 'Follow',
                              style: TextStyle(
                                color: isFollowed ? Colors.white : _getPrimaryColor(),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),
              Container(
                decoration: BoxDecoration(
                  color: _getPrimaryColor().withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.expand_more,
                  color: _getPrimaryColor(),
                  size: 24,
                ),
              ),
            ],
          ),
          children: hasPlayers
              ? players.entries.map((entry) {
            return Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [Colors.white.withOpacity(0.05), Colors.white.withOpacity(0.1)]
                      : [Colors.black.withOpacity(0.02), Colors.black.withOpacity(0.05)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.1),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: _getBasketballGradient(),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _getPrimaryColor().withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        entry.key.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.key,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : Colors.black87,
                            letterSpacing: 0.3,
                          ),
                        ),
                        Text(
                          "Team Player",
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: _getBasketballGradient(),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: _getPrimaryColor().withOpacity(0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.sports_basketball,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${entry.value}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList()
              : [
            Container(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.sports_basketball_outlined,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      size: 48,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "No players found",
                    style: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Check back later for updates",
                    style: TextStyle(
                      color: isDark ? Colors.grey[500] : Colors.grey[500],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnhancedSectionHeader(String title, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
      margin: const EdgeInsets.only(bottom: 16, top: 8),
      decoration: BoxDecoration(
        gradient: _getBasketballGradient(),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _getPrimaryColor().withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              title == "Boys Teams" ? "${boysTeams.length}" : "${girlsTeams.length}",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0D0D0D) : const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Row(
          children: [
            _buildEnhancedBasketballIcon(size: 32),
            const SizedBox(width: 16),
            const Text(
              "Teams",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 26,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: _getBasketballGradient(),
          ),
        ),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
      ),
      body: isLoading
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: _getBasketballGradient(),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  strokeWidth: 4,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "Loading teams...",
              style: TextStyle(
                color: isDark ? Colors.grey[400] : Colors.grey[600],
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: () => fetchTeams(showLoading: true),
        color: _getPrimaryColor(),
        backgroundColor: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildEnhancedSectionHeader("Boys Teams", Icons.male),
            ...boysTeams.map((team) => buildEnhancedTeamCard(
                team['teamName'],
                team['players'],
                'boys'
            )),
            const SizedBox(height: 32),
            _buildEnhancedSectionHeader("Girls Teams", Icons.female),
            ...girlsTeams.map((team) => buildEnhancedTeamCard(
                team['teamName'],
                team['players'],
                'girls'
            )),
            const SizedBox(height: 60), // Extra space at bottom
          ],
        ),
      ),
    );
  }
}

// Enhanced Custom painter for basketball lines
class EnhancedBasketballPainter extends CustomPainter {
  final Color lineColor;
  final double lineWidth;

  EnhancedBasketballPainter({
    required this.lineColor,
    this.lineWidth = 2.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = lineWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Draw curved lines to mimic basketball pattern
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.8),
      -1.5,
      3.0,
      false,
      paint,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.8),
      1.5,
      3.0,
      false,
      paint,
    );

    // Add horizontal line
    canvas.drawLine(
      Offset(center.dx - radius * 0.7, center.dy),
      Offset(center.dx + radius * 0.7, center.dy),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}