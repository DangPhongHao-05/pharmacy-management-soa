import 'package:flutter/material.dart';
import '../../../app/theme/lg_tokens.dart';

/// Segmented control cloned from `SegmentedControl` in `LaboratoryManagement/Frontend`.
/// Solid subtle track with hairline + crisp surface active segment.
class LgSegmentedControl<T> extends StatelessWidget {
  final List<(T value, String label)> items;
  final T value;
  final ValueChanged<T> onChanged;
  final bool expand;

  const LgSegmentedControl({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);

    final track = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: lg.surface3.withValues(alpha: 0.7),
        borderRadius: LgRadius.controlAll,
        border: Border.all(color: lg.hairline, width: 1),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: items.map((item) {
          final selected = item.$1 == value;
          final child = GestureDetector(
            onTap: () => onChanged(item.$1),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? lg.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(LgRadius.control - 2),
                border: selected
                    ? Border.all(color: lg.hairline, width: 1)
                    : null,
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                item.$2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? lg.ink : lg.ink2,
                ),
              ),
            ),
          );
          return expand ? Expanded(child: child) : child;
        }).toList(),
      ),
    );

    if (expand) return track;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: track,
    );
  }
}
