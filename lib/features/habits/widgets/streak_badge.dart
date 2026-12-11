import 'package:flutter/material.dart';

/// Displays a 🔥 + streak count badge.
///
/// - streak == 0      → muted dash
/// - streak >= 7      → golden color
/// - streak >= 30     → animated shimmer effect
enum StreakBadgeSize { small, large }

class StreakBadge extends StatefulWidget {
  const StreakBadge({
    super.key,
    required this.streak,
    this.size = StreakBadgeSize.small,
  });

  final int streak;
  final StreakBadgeSize size;

  @override
  State<StreakBadge> createState() => _StreakBadgeState();
}

class _StreakBadgeState extends State<StreakBadge>
    with SingleTickerProviderStateMixin {
  AnimationController? _shimmerController;
  Animation<double>? _shimmerAnim;

  @override
  void initState() {
    super.initState();
    _initShimmer();
  }

  @override
  void didUpdateWidget(covariant StreakBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.streak != widget.streak) {
      _disposeShimmer();
      _initShimmer();
    }
  }

  void _initShimmer() {
    if (widget.streak >= 30) {
      _shimmerController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1500),
      )..repeat(reverse: true);
      _shimmerAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _shimmerController!, curve: Curves.easeInOut),
      );
    }
  }

  void _disposeShimmer() {
    _shimmerController?.dispose();
    _shimmerController = null;
    _shimmerAnim = null;
  }

  @override
  void dispose() {
    _disposeShimmer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.streak == 0) {
      return _buildEmpty(context);
    }
    if (widget.streak >= 30 && _shimmerAnim != null) {
      return AnimatedBuilder(
        animation: _shimmerAnim!,
        builder: (context, child) => _buildBadge(context, shimmer: true),
      );
    }
    return _buildBadge(context, shimmer: false);
  }

  Widget _buildEmpty(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fontSize = widget.size == StreakBadgeSize.large ? 14.0 : 11.0;
    return Text(
      '—',
      style: TextStyle(
        fontSize: fontSize,
        color: cs.onSurface.withOpacity(0.35),
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildBadge(BuildContext context, {required bool shimmer}) {
    final cs = Theme.of(context).colorScheme;
    final isLarge = widget.size == StreakBadgeSize.large;

    final double fontSize = isLarge ? 15.0 : 11.5;
    final double emojiFontSize = isLarge ? 16.0 : 12.0;
    final double paddingH = isLarge ? 10.0 : 6.0;
    final double paddingV = isLarge ? 5.0 : 3.0;
    final double borderRadius = isLarge ? 10.0 : 8.0;

    final Color baseColor;
    if (widget.streak >= 30) {
      // Deep gold for 30+
      baseColor = const Color(0xFFFF8F00);
    } else if (widget.streak >= 7) {
      // Golden for 7+
      baseColor = const Color(0xFFFFC107);
    } else {
      // Default teal-ish accent
      baseColor = cs.tertiary;
    }

    final Color shimmerColor = shimmer
        ? Color.lerp(baseColor, Colors.white, _shimmerAnim!.value * 0.4)!
        : baseColor;

    final Color bgColor = shimmerColor.withOpacity(0.15);
    final Color fgColor = shimmerColor;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: paddingH, vertical: paddingV),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: fgColor.withOpacity(0.4), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('🔥', style: TextStyle(fontSize: emojiFontSize)),
          const SizedBox(width: 2),
          Text(
            '${widget.streak}',
            style: TextStyle(
              fontSize: fontSize,
              color: fgColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
