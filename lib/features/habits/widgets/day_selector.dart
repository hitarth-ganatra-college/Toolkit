import 'package:flutter/material.dart';

/// A row of 7 toggle chips (M T W T F S S) for selecting days of week.
///
/// [selectedDays] uses 0-indexed days: 0=Mon, 1=Tue, …, 6=Sun.
/// [color] is used as the fill color for selected chips.
/// [enabled] controls interactivity (read-only when false).
class DaySelectorWidget extends StatefulWidget {
  const DaySelectorWidget({
    super.key,
    required this.selectedDays,
    required this.onChanged,
    required this.color,
    this.enabled = true,
  });

  final List<int> selectedDays;
  final void Function(List<int> days) onChanged;
  final Color color;
  final bool enabled;

  @override
  State<DaySelectorWidget> createState() => _DaySelectorWidgetState();
}

class _DaySelectorWidgetState extends State<DaySelectorWidget> {
  static const List<String> _labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  late List<int> _selected;

  @override
  void initState() {
    super.initState();
    _selected = List<int>.from(widget.selectedDays);
  }

  @override
  void didUpdateWidget(covariant DaySelectorWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_listEquals(oldWidget.selectedDays, widget.selectedDays)) {
      _selected = List<int>.from(widget.selectedDays);
    }
  }

  bool _listEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _toggle(int day) {
    if (!widget.enabled) return;
    setState(() {
      if (_selected.contains(day)) {
        _selected = _selected.where((d) => d != day).toList();
      } else {
        _selected = [..._selected, day]..sort();
      }
    });
    widget.onChanged(List<int>.from(_selected));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(7, (index) {
        final isSelected = _selected.contains(index);
        final label = _labels[index];

        final Color bgColor =
            isSelected ? widget.color : cs.surfaceContainerHighest;
        final Color fgColor = isSelected
            ? _contrastColor(widget.color)
            : cs.onSurface.withOpacity(0.6);

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: GestureDetector(
              onTap: () => _toggle(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeInOut,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(10),
                  border: isSelected
                      ? Border.all(
                          color: widget.color.withOpacity(0.4), width: 1.5)
                      : Border.all(
                          color: cs.outlineVariant.withOpacity(0.5), width: 1),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: fgColor,
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  /// Returns black or white depending on background luminance.
  Color _contrastColor(Color bg) {
    final luminance = bg.computeLuminance();
    return luminance > 0.4 ? Colors.black87 : Colors.white;
  }
}
