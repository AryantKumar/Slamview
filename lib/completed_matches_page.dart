import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class CompletedMatchesPage extends StatefulWidget {
  const CompletedMatchesPage({super.key});

  @override
  State<CompletedMatchesPage> createState() => _CompletedMatchesPageState();
}

class _CompletedMatchesPageState extends State<CompletedMatchesPage>
    with TickerProviderStateMixin {
  List<Map<String, dynamic>> completedMatches = [];
  bool isInitialLoading = true;
  bool isRefreshing = false;
  Timer? refreshTimer;
  late AnimationController _refreshController;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _refreshController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    fetchCompletedMatches(isInitial: true);
    refreshTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      fetchCompletedMatches(isInitial: false);
    });
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    _refreshController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  // Helper method to safely parse integers from Firebase
  int _parseToInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  // Helper method to extract clean team name and gender from Firebase data
  Map<String, String> _parseTeamData(dynamic teamData) {
    String teamName = 'Unknown Team';
    String gender = '';

    if (teamData == null) {
      return {'name': teamName, 'gender': gender};
    }

    // If it's a string, it might be JSON-like or just a plain name
    if (teamData is String) {
      if (teamData.contains('name:')) {
        // Parse string like "{gender: custom, players: [Asus], name: Asus}"
        RegExp nameRegex = RegExp(r'name:\s*([^}]+)');
        RegExp genderRegex = RegExp(r'gender:\s*([^,}]+)');

        var nameMatch = nameRegex.firstMatch(teamData);
        var genderMatch = genderRegex.firstMatch(teamData);

        if (nameMatch != null) {
          teamName = nameMatch.group(1)?.trim() ?? teamName;
        }
        if (genderMatch != null) {
          gender = genderMatch.group(1)?.trim() ?? '';
        }
      } else {
        // It's just a plain team name
        teamName = teamData;
      }
    } else if (teamData is Map) {
      // If it's already a map
      teamName = (teamData['name'] ?? teamData['teamName'] ?? 'Unknown Team').toString();
      gender = (teamData['gender'] ?? '').toString();
    }

    return {'name': teamName, 'gender': gender};
  }

  Future<void> fetchCompletedMatches({bool isInitial = false}) async {
    if (isInitial) {
      setState(() {
        isInitialLoading = true;
      });
    } else {
      setState(() {
        isRefreshing = true;
      });
    }

    final dbRef = FirebaseDatabase.instance.ref().child('matches');

    try {
      final snapshot = await dbRef.get();
      final List<Map<String, dynamic>> matches = [];

      if (snapshot.exists) {
        for (var match in snapshot.children) {
          final data = match.value as Map<Object?, Object?>;

          if (data['status'] == 'completed') {
            // Parse team data properly
            var teamAData = _parseTeamData(data['teamA']);
            var teamBData = _parseTeamData(data['teamB']);

            matches.add({
              'teamA': teamAData['name']!,
              'teamB': teamBData['name']!,
              'genderA': teamAData['gender']!,
              'genderB': teamBData['gender']!,
              'scoreA': _parseToInt(data['finalScoreA']),
              'scoreB': _parseToInt(data['finalScoreB']),
              'format': (data['format'] ?? '').toString(),
              'type': (data['type'] ?? '').toString(),
              'endedAt': (data['endedAt'] ?? '').toString(),
            });
          }
        }
      }

      // Sort matches by most recent first
      matches.sort((a, b) {
        String endTimeA = a['endedAt'] as String;
        String endTimeB = b['endedAt'] as String;
        if (endTimeA.isEmpty || endTimeB.isEmpty) return 0;
        return endTimeB.compareTo(endTimeA);
      });

      setState(() {
        completedMatches = matches;
        if (isInitial) {
          isInitialLoading = false;
        }
        isRefreshing = false;
      });

      if (isInitial && !isInitialLoading) {
        _fadeController.forward();
      }
    } catch (e) {
      setState(() {
        if (isInitial) {
          isInitialLoading = false;
        }
        isRefreshing = false;
      });

      if (isInitial || !mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text('Error loading matches: $e')),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Widget buildMatchCard(Map<String, dynamic> match, int index) {
    String teamA = match['teamA'] as String;
    String teamB = match['teamB'] as String;
    String genderA = match['genderA'] as String;
    String genderB = match['genderB'] as String;
    int scoreA = match['scoreA'] as int;
    int scoreB = match['scoreB'] as int;

    String winner;
    Color winnerColor;
    IconData winnerIcon;

    if (scoreA > scoreB) {
      winner = "$teamA Won!";
      winnerColor = Colors.green;
      winnerIcon = Icons.emoji_events;
    } else if (scoreB > scoreA) {
      winner = "$teamB Won!";
      winnerColor = Colors.green;
      winnerIcon = Icons.emoji_events;
    } else {
      winner = "Draw Match";
      winnerColor = Colors.orange;
      winnerIcon = Icons.handshake;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Card(
        elevation: 4,
        shadowColor: Colors.black26,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).cardColor,
                Theme.of(context).cardColor.withOpacity(0.8),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with match number and date
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.blue.shade800.withOpacity(0.3)
                            : Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Match #${index + 1}',
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.blue.shade300
                              : Colors.blue.shade700,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    if (match['endedAt'] as String != '')
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.grey.shade800
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _formatEndTime(match['endedAt'] as String),
                          style: TextStyle(
                            color: Theme.of(context).textTheme.bodySmall?.color,
                            fontSize: 11,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // Teams and Score Section
                Row(
                  children: [
                    // Team A
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scoreA > scoreB
                              ? (Theme.of(context).brightness == Brightness.dark
                              ? Colors.green.shade900.withOpacity(0.5)
                              : Colors.green.shade100)
                              : (Theme.of(context).brightness == Brightness.dark
                              ? Colors.grey.shade800
                              : Colors.grey.shade100),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.sports,
                              color: scoreA > scoreB
                                  ? (Theme.of(context).brightness == Brightness.dark
                                  ? Colors.green.shade400
                                  : Colors.green.shade700)
                                  : (Theme.of(context).brightness == Brightness.dark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade600),
                              size: 24,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              teamA,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: scoreA > scoreB
                                    ? (Theme.of(context).brightness == Brightness.dark
                                    ? Colors.green.shade300
                                    : Colors.green.shade800)
                                    : Theme.of(context).textTheme.bodyLarge?.color,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (genderA.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                genderA,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(context).textTheme.bodySmall?.color,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // VS and Score
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.indigo.shade600,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'VS',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? Colors.grey.shade800
                                  : Colors.grey.shade900,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              '$scoreA - $scoreB',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Team B
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scoreB > scoreA
                              ? (Theme.of(context).brightness == Brightness.dark
                              ? Colors.green.shade900.withOpacity(0.5)
                              : Colors.green.shade100)
                              : (Theme.of(context).brightness == Brightness.dark
                              ? Colors.grey.shade800
                              : Colors.grey.shade100),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.sports,
                              color: scoreB > scoreA
                                  ? (Theme.of(context).brightness == Brightness.dark
                                  ? Colors.green.shade400
                                  : Colors.green.shade700)
                                  : (Theme.of(context).brightness == Brightness.dark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade600),
                              size: 24,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              teamB,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: scoreB > scoreA
                                    ? (Theme.of(context).brightness == Brightness.dark
                                    ? Colors.green.shade300
                                    : Colors.green.shade800)
                                    : Theme.of(context).textTheme.bodyLarge?.color,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (genderB.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                genderB,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(context).textTheme.bodySmall?.color,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Winner Section
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: winnerColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: winnerColor.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(winnerIcon, color: winnerColor, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        winner,
                        style: TextStyle(
                          color: winnerColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),

                // Match Details - only show if data exists
                if ((match['format'] as String).isNotEmpty || (match['type'] as String).isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if ((match['format'] as String).isNotEmpty)
                        Expanded(
                          child: _buildDetailChip(
                            Icons.category,
                            'Format: ${match['format'] as String}',
                            Colors.purple.shade600,
                          ),
                        ),
                      if ((match['format'] as String).isNotEmpty && (match['type'] as String).isNotEmpty)
                        const SizedBox(width: 8),
                      if ((match['type'] as String).isNotEmpty)
                        Expanded(
                          child: _buildDetailChip(
                            Icons.sports_soccer,
                            'Type: ${match['type'] as String}',
                            Colors.blue.shade600,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailChip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  String _formatEndTime(String endTime) {
    if (endTime.isEmpty) return '';

    try {
      // If it's a timestamp, convert it to readable date
      if (endTime.contains('-') && endTime.length >= 10) {
        return endTime.substring(0, 10);
      }
      // If it's already formatted, return as is
      return endTime.length > 10 ? endTime.substring(0, 10) : endTime;
    } catch (e) {
      return endTime;
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.grey.shade800
                  : Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.sports_score,
              size: 64,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.grey.shade500
                  : Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No Completed Matches',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.headlineSmall?.color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Completed matches will appear here once games finish',
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).textTheme.bodyMedium?.color,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          "Completed Matches",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Theme.of(context).primaryColor,
        elevation: 0,
        actions: [
          AnimatedBuilder(
            animation: _refreshController,
            builder: (context, child) {
              return Transform.rotate(
                angle: _refreshController.value * 2 * 3.14159,
                child: IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  onPressed: () {
                    _refreshController.repeat();
                    fetchCompletedMatches(isInitial: false).then((_) {
                      _refreshController.stop();
                      _refreshController.reset();
                    });
                  },
                  tooltip: "Refresh Matches",
                ),
              );
            },
          ),
        ],
      ),
      body: isInitialLoading
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
            ),
            const SizedBox(height: 16),
            Text(
              'Loading matches...',
              style: TextStyle(
                color: Theme.of(context).textTheme.bodyMedium?.color,
                fontSize: 16,
              ),
            ),
          ],
        ),
      )
          : completedMatches.isEmpty
          ? _buildEmptyState()
          : FadeTransition(
        opacity: _fadeAnimation,
        child: RefreshIndicator(
          onRefresh: () => fetchCompletedMatches(isInitial: false),
          color: Colors.indigo.shade600,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: completedMatches.length,
            itemBuilder: (context, index) =>
                buildMatchCard(completedMatches[index], index),
          ),
        ),
      ),
    );
  }
}