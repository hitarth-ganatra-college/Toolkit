import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Full-screen alarm reminder screen perfectly matching Samsung Calendar's incoming event screen.
/// Features:
/// - Soft radial/linear multi-layer pastel green gradient
/// - Clean typography: Title, "Today 11:55 AM", "Just started"
/// - Central circular dismiss button with inner/outer glow rings
/// - Bottom bar with snooze duration and - / + adjustment buttons
class AlarmReminderScreen extends StatefulWidget {
  const AlarmReminderScreen({
    super.key,
    required this.title,
    this.subtitle,
    this.timeStr,
    this.entityType = 'Task',
  });

  final String title;
  final String? subtitle;
  final String? timeStr;
  final String entityType;

  @override
  State<AlarmReminderScreen> createState() => _AlarmReminderScreenState();
}

class _AlarmReminderScreenState extends State<AlarmReminderScreen>
    with SingleTickerProviderStateMixin {
  int _snoozeMinutes = 5;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _dismiss() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _snooze() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Snoozed for $_snoozeMinutes minutes'),
        duration: const Duration(seconds: 2),
      ),
    );
    _dismiss();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final timeFormatted = widget.timeStr ?? DateFormat('h:mm a').format(now);

    return Scaffold(
      body: Stack(
        children: [
          // ── Samsung Calendar Soft Gradient Background ─────────────────────
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF389B71), // Top deep emerald/mint green
                  Color(0xFF5EAE80), // Mid-top soft green
                  Color(0xFF90C28A), // Center pastel chartreuse
                  Color(0xFFBFD492), // Lower warm yellow-green
                  Color(0xFFDACAA0), // Bottom subtle warm amber tint
                ],
                stops: [0.0, 0.25, 0.55, 0.82, 1.0],
              ),
            ),
          ),

          // ── Ambient Soft Organic Curved Overlay (like Samsung Calendar) ───
          Positioned(
            top: -120,
            right: -100,
            child: Container(
              width: 480,
              height: 480,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            top: 60,
            left: -140,
            child: Container(
              width: 420,
              height: 420,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),

          // ── Main Content Area ─────────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 2),

                // ── Event Title & Timestamps ────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      Text(
                        widget.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Today $timeFormatted',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontSize: 18,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.subtitle ?? 'Just started',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 17,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 5),

                // ── Samsung Circular Dismiss Button with Outer Glow Ring ────
                GestureDetector(
                  onTap: _dismiss,
                  child: AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _pulseAnimation.value,
                        child: child,
                      );
                    },
                    child: Container(
                      width: 124,
                      height: 124,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 16,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: Color(0xFF00897B),
                          size: 34,
                        ),
                      ),
                    ),
                  ),
                ),

                const Spacer(flex: 2),

                // ── Bottom Snooze Controls (— Snooze X mins +) ──────────────
                Padding(
                  padding: const EdgeInsets.only(bottom: 28),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Minus button
                      IconButton(
                        onPressed: () {
                          if (_snoozeMinutes > 5) {
                            setState(() => _snoozeMinutes -= 5);
                          }
                        },
                        icon: const Icon(
                          Icons.remove,
                          color: Colors.white70,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Snooze pill button
                      GestureDetector(
                        onTap: _snooze,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Text(
                            'Snooze $_snoozeMinutes mins',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Plus button
                      IconButton(
                        onPressed: () {
                          if (_snoozeMinutes < 60) {
                            setState(() => _snoozeMinutes += 5);
                          }
                        },
                        icon: const Icon(
                          Icons.add,
                          color: Colors.white70,
                          size: 26,
                        ),
                      ),
                    ],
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
