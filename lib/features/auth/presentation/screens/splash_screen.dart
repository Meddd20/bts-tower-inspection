import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _pingController;
  late AnimationController _dotController;

  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _pingScale;
  late Animation<double> _pingOpacity;

  int _activeDot = 0;
  int _textIndex = 0;

  final List<String> _loadingTexts = [
    'Checking session...',
    'Loading data...',
    'Almost ready...',
  ];

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _startDotCycle();
  }

  void _setupAnimations() {
    // Logo scale + fade in
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _logoScale = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: Curves.elasticOut,
      ),
    );

    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );

    // Ping ring — expand + fade out, looping
    _pingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _pingScale = Tween<double>(begin: 1.0, end: 1.4).animate(
      CurvedAnimation(
        parent: _pingController,
        curve: Curves.easeOut,
      ),
    );

    _pingOpacity = Tween<double>(begin: 0.6, end: 0.0).animate(
      CurvedAnimation(
        parent: _pingController,
        curve: Curves.easeOut,
      ),
    );

    // Dot cycling timer
    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _logoController.forward();
  }

  void _startDotCycle() {
    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() {
        _activeDot = (_activeDot + 1) % 3;
        _textIndex = _activeDot;
      });
      _startDotCycle();
    });
  }

  @override
  void dispose() {
    _logoController.dispose();
    _pingController.dispose();
    _dotController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1EFE8),
      body: SafeArea(
        child: Stack(
          children: [
            // — Center content —
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Logo dengan ping ring
                  _LogoWithPing(
                    logoScale: _logoScale,
                    logoOpacity: _logoOpacity,
                    pingScale: _pingScale,
                    pingOpacity: _pingOpacity,
                  ),
                  const SizedBox(height: 24),

                  // App name
                  FadeTransition(
                    opacity: _logoOpacity,
                    child: const Text(
                      'SiteCheck',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF2C2C2A),
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),

                  FadeTransition(
                    opacity: _logoOpacity,
                    child: const Text(
                      'Field inspection, simplified',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF5F5E5A),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Dots + loading text
                  _DotsIndicator(
                    activeDot: _activeDot,
                    loadingText: _loadingTexts[_textIndex],
                  ),
                ],
              ),
            ),

            // — Version number bottom —
            const Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: 32),
                child: Text(
                  'v1.0.0',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFFB4B2A9),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Logo dengan ping ring ────────────────────────────────────

class _LogoWithPing extends StatelessWidget {
  final Animation<double> logoScale;
  final Animation<double> logoOpacity;
  final Animation<double> pingScale;
  final Animation<double> pingOpacity;

  const _LogoWithPing({
    required this.logoScale,
    required this.logoOpacity,
    required this.pingScale,
    required this.pingOpacity,
  });

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: logoScale,
      child: FadeTransition(
        opacity: logoOpacity,
        child: SizedBox(
          width: 96,
          height: 96,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Ping ring
              AnimatedBuilder(
                animation: pingScale,
                builder: (_, __) {
                  return Transform.scale(
                    scale: pingScale.value,
                    child: Opacity(
                      opacity: pingOpacity.value,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: const Color(0xFF185FA5),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Logo box
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: const Color(0xFF185FA5),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.verified_outlined,
                  color: Colors.white,
                  size: 36,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Dots indicator ───────────────────────────────────────────

class _DotsIndicator extends StatelessWidget {
  final int activeDot;
  final String loadingText;

  const _DotsIndicator({
    required this.activeDot,
    required this.loadingText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == activeDot ? const Color(0xFF185FA5) : const Color(0xFF185FA5).withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            loadingText,
            key: ValueKey(loadingText),
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF888780),
            ),
          ),
        ),
      ],
    );
  }
}
