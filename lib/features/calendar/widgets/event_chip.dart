import 'package:flutter/material.dart';

/// A compact event chip for calendar day cells.
///
/// Renders a small rounded rectangle with a colored left bar,
/// an icon, and a truncated title. Fully tappable.
class EventChip extends StatelessWidget {
  const EventChip({
    super.key,
    required this.color,
    required this.icon,
    required this.title,
    this.onTap,
  });

  final Color color;
  final IconData icon;
  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(6),
          border: Border(
            left: BorderSide(color: color, width: 3),
          ),
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              // Icon
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                child: Icon(icon, size: 12, color: color),
              ),
              // Title
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 4, top: 3, bottom: 3),
                  child: Text(
                    title,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onSurface,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
