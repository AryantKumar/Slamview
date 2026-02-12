import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class MatchDetailsPage extends StatefulWidget {
  final String matchId;
  final String source;

  const MatchDetailsPage({
    super.key,
    required this.matchId,
    required this.source,
  });

  @override
  State<MatchDetailsPage> createState() => _MatchDetailsPageState();
}

class _MatchDetailsPageState extends State<MatchDetailsPage>
    with TickerProviderStateMixin {
  late DatabaseReference _matchRef;
  late Stream<DatabaseEvent> _matchStream;
  late AnimationController _pulseController;
  late AnimationController _slideController;
  late AnimationController _bounceController;
  late Animation<double> _pulseAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _bounceAnimation;

  Map<String, dynamic> matchStatus = {};
  bool isLoadingStatus = true;

  // Premium Basketball Color Scheme
  static const Color primaryOrange = Color(0xFFFF8C00);
  static const Color deepOrange = Color(0xFFFF6B00);
  static const Color lightOrange = Color(0xFFFFB366);
  static const Color darkBrown = Color(0xFF8B4513);
  static const Color courtGreen = Color(0xFF228B22);
  static const Color basketballBrown = Color(0xFFD2691E);

  @override
  void initState() {
    super.initState();

    // Initialize animations
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(
      begin: 0.9,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.elasticOut,
    ));

    _bounceAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _bounceController,
      curve: Curves.bounceOut,
    ));

    // Live match reference
    _matchRef = FirebaseDatabase.instance
        .ref()
        .child('${widget.source}/${widget.matchId}');
    _matchStream = _matchRef.onValue;

    // Fetch status from /matches node
    fetchMatchStatus();

    // Start animations
    _slideController.forward();
    _bounceController.forward();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _slideController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  Future<void> fetchMatchStatus() async {
    setState(() => isLoadingStatus = true);

    final statusSnap = await FirebaseDatabase.instance
        .ref()
        .child('matches/${widget.matchId}')
        .get();

    if (statusSnap.exists) {
      setState(() {
        matchStatus = Map<String, dynamic>.from(statusSnap.value as Map);
        isLoadingStatus = false;
      });
    } else {
      setState(() {
        matchStatus = {};
        isLoadingStatus = false;
      });
    }
  }

  Widget _buildBasketballIcon({required Color color, required double size}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            basketballBrown,
            darkBrown,
          ],
          stops: const [0.7, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Basketball lines
          Positioned.fill(
            child: CustomPaint(
              painter: BasketballPainter(),
            ),
          ),
          Center(
            child: Icon(
              Icons.sports_basketball,
              size: size * 0.5,
              color: Colors.white.withOpacity(0.1),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F6F0),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: primaryOrange,
        title: Row(
          children: [
            _buildBasketballIcon(color: primaryOrange, size: 32),
            const SizedBox(width: 12),
            const Text(
              "Live Match",
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 22,
                color: primaryOrange,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [primaryOrange, deepOrange],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: primaryOrange.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(
                Icons.refresh_rounded,
                color: Colors.white,
              ),
              onPressed: () {
                fetchMatchStatus();
                _slideController.reset();
                _slideController.forward();
                _bounceController.reset();
                _bounceController.forward();
              },
              tooltip: "Refresh Match",
            ),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [
              const Color(0xFF1A1A1A),
              const Color(0xFF2D2D2D),
              const Color(0xFF1A1A1A),
            ]
                : [
              const Color(0xFFFFF8E1),
              const Color(0xFFFFE4B5),
              const Color(0xFFF8F6F0),
            ],
          ),
        ),
        child: StreamBuilder<DatabaseEvent>(
          stream: _matchStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting || isLoadingStatus) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _pulseAnimation.value,
                          child: _buildBasketballIcon(
                            color: primaryOrange,
                            size: 100,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    Text(
                      "Loading Match Data...",
                      style: TextStyle(
                        fontSize: 18,
                        color: primaryOrange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      backgroundColor: primaryOrange.withOpacity(0.2),
                      valueColor: AlwaysStoppedAnimation<Color>(primaryOrange),
                    ),
                  ],
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
              return Center(
                child: Container(
                  margin: const EdgeInsets.all(32),
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.red.shade100,
                        Colors.red.shade50,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.red.shade300,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withOpacity(0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildBasketballIcon(color: Colors.red, size: 80),
                      const SizedBox(height: 20),
                      Text(
                        "Match Not Found",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "This match has ended or doesn't exist",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.red.shade600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }

            final data = snapshot.data!.snapshot.value as Map;
            final teamA = data['teamA']?.toString() ?? 'Team A';
            final teamB = data['teamB']?.toString() ?? 'Team B';
            final scoreA = (data['scoreA'] ?? 0).toString();
            final scoreB = (data['scoreB'] ?? 0).toString();
            final quarter = data['quarter']?.toString() ?? 'Q1';
            final time = data['time']?.toString() ?? '12:00';
            final isLive = data['live'] ?? false;

            // Determine match status
            String displayStatus;
            Color statusColor;
            IconData statusIcon;

            if (matchStatus['status'] == 'completed') {
              displayStatus = 'FINAL';
              statusColor = Colors.grey.shade600;
              statusIcon = Icons.flag_rounded;
            } else if (isLive == true) {
              displayStatus = 'LIVE';
              statusColor = Colors.red.shade600;
              statusIcon = Icons.circle;
            } else {
              displayStatus = 'PAUSED';
              statusColor = Colors.orange.shade600;
              statusIcon = Icons.pause_circle_filled_rounded;
            }

            return SlideTransition(
              position: _slideAnimation,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        // Status Badge
                        ScaleTransition(
                          scale: _bounceAnimation,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 20),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  statusColor.withOpacity(0.8),
                                  statusColor,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(25),
                              boxShadow: [
                                BoxShadow(
                                  color: statusColor.withOpacity(0.4),
                                  blurRadius: 15,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (displayStatus == 'LIVE')
                                  AnimatedBuilder(
                                    animation: _pulseAnimation,
                                    builder: (context, child) {
                                      return Transform.scale(
                                        scale: _pulseAnimation.value,
                                        child: Icon(
                                          statusIcon,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                      );
                                    },
                                  )
                                else
                                  Icon(
                                    statusIcon,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                const SizedBox(width: 8),
                                Text(
                                  displayStatus,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Main Score Card - Premium Basketball Court Design
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                courtGreen.withOpacity(0.1),
                                Colors.white,
                                courtGreen.withOpacity(0.05),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: primaryOrange.withOpacity(0.3),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: primaryOrange.withOpacity(0.2),
                                blurRadius: 25,
                                offset: const Offset(0, 15),
                              ),
                            ],
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(30),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withOpacity(0.95),
                                  Colors.white.withOpacity(0.9),
                                ],
                              ),
                            ),
                            child: Column(
                              children: [
                                // Court Lines Decoration
                                Container(
                                  height: 4,
                                  margin: const EdgeInsets.only(bottom: 20),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        primaryOrange,
                                        Colors.transparent,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),

                                // Teams and Scores
                                Row(
                                  children: [
                                    // Team A
                                    Expanded(
                                      child: Column(
                                        children: [
                                          _buildBasketballIcon(
                                            color: primaryOrange,
                                            size: 90,
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            teamA,
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: darkBrown,
                                            ),
                                            textAlign: TextAlign.center,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 12),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [primaryOrange, deepOrange],
                                              ),
                                              borderRadius: BorderRadius.circular(20),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: primaryOrange.withOpacity(0.3),
                                                  blurRadius: 10,
                                                  offset: const Offset(0, 5),
                                                ),
                                              ],
                                            ),
                                            child: Text(
                                              scoreA,
                                              style: const TextStyle(
                                                fontSize: 42,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                                height: 1,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // VS Divider with Basketball Court Element
                                    Container(
                                      margin: const EdgeInsets.symmetric(horizontal: 12),
                                      child: Column(
                                        children: [
                                          Container(
                                            width: 60,
                                            height: 60,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: LinearGradient(
                                                colors: [
                                                  lightOrange.withOpacity(0.3),
                                                  primaryOrange.withOpacity(0.2),
                                                ],
                                              ),
                                              border: Border.all(
                                                color: primaryOrange,
                                                width: 3,
                                              ),
                                            ),
                                            child: const Center(
                                              child: Text(
                                                "VS",
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w900,
                                                  color: primaryOrange,
                                                  letterSpacing: 1,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // Team B
                                    Expanded(
                                      child: Column(
                                        children: [
                                          _buildBasketballIcon(
                                            color: deepOrange,
                                            size: 90,
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            teamB,
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: darkBrown,
                                            ),
                                            textAlign: TextAlign.center,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 12),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [deepOrange, Color(0xFFFF4500)],
                                              ),
                                              borderRadius: BorderRadius.circular(20),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: deepOrange.withOpacity(0.3),
                                                  blurRadius: 10,
                                                  offset: const Offset(0, 5),
                                                ),
                                              ],
                                            ),
                                            child: Text(
                                              scoreB,
                                              style: const TextStyle(
                                                fontSize: 42,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                                height: 1,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Game Info Cards
                        Row(
                          children: [
                            // Quarter Card
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      primaryOrange,
                                      deepOrange,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: primaryOrange.withOpacity(0.4),
                                      blurRadius: 15,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.timer_outlined,
                                        color: Colors.white,
                                        size: 28,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      "QUARTER",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      quarter,
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(width: 16),

                            // Time Card
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      darkBrown,
                                      basketballBrown,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: darkBrown.withOpacity(0.4),
                                      blurRadius: 15,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.access_time_rounded,
                                        color: Colors.white,
                                        size: 28,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      "TIME",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      time,
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),

                        // Live Updates Section
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withOpacity(0.9),
                                Colors.white.withOpacity(0.7),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: primaryOrange.withOpacity(0.3),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: primaryOrange.withOpacity(0.1),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [primaryOrange, deepOrange],
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Icon(
                                      Icons.live_tv_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  const Text(
                                    "Live Updates",
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: darkBrown,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: primaryOrange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  displayStatus == 'LIVE'
                                      ? "🏀 Real-time updates are streaming live! Experience every dribble, shot, and score as it happens on the court."
                                      : displayStatus == 'FINAL'
                                      ? "🏁 Game over! This match has reached its conclusion. Check out the final statistics above."
                                      : "⏸️ Timeout! The match is currently paused. Updates will resume when the action gets back underway.",
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: darkBrown,
                                    height: 1.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// Custom Painter for Basketball Lines
class BasketballPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withOpacity(0.3)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Horizontal line
    canvas.drawLine(
      Offset(0, center.dy),
      Offset(size.width, center.dy),
      paint,
    );

    // Vertical line
    canvas.drawLine(
      Offset(center.dx, 0),
      Offset(center.dx, size.height),
      paint,
    );

    // Curved lines
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.8),
      -1.5,
      3,
      false,
      paint,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.8),
      1.5,
      3,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}