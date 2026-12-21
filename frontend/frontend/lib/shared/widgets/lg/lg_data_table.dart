import 'package:flutter/material.dart';
import '../../../app/theme/lg_tokens.dart';

class LgTableColumn<T> {
  final String header;
  final double? width;
  final int flex;
  final TextAlign align;
  final Widget Function(BuildContext context, T row) cell;

  const LgTableColumn({
    required this.header,
    this.width,
    this.flex = 1,
    this.align = TextAlign.start,
    required this.cell,
  });
}

/// Data table cloned from `DataTable` in `LaboratoryManagement/Frontend/src/components/lg/Data.tsx`
/// and `.lg-table` in `lg-product.css`: 36px subhead ink-2 header, 44px rows, hairline dividers,
/// tabular right-aligned numbers, horizontal scroll on narrow screens.
class LgDataTable<T> extends StatelessWidget {
  final List<LgTableColumn<T>> columns;
  final List<T> rows;
  final ValueChanged<T>? onRowTap;
  final double minWidth;
  final Widget? emptyWidget;
  final bool compact;

  const LgDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.onRowTap,
    this.minWidth = 640,
    this.emptyWidget,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final rowH = compact ? LgSpacing.rowCompact : LgSpacing.rowHeight;

    if (rows.isEmpty && emptyWidget != null) {
      return emptyWidget!;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final effectiveWidth = constraints.maxWidth > minWidth
            ? constraints.maxWidth
            : minWidth;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: effectiveWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: LgSpacing.rowCompact,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: lg.surface2,
                    border: Border(
                      bottom: BorderSide(color: lg.hairline, width: 1),
                    ),
                  ),
                  child: Row(
                    children: [
                      for (final col in columns)
                        _buildCellBox(
                          col,
                          Text(
                            col.header,
                            textAlign: col.align,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LgText.subhead(lg),
                          ),
                        ),
                    ],
                  ),
                ),
                for (int i = 0; i < rows.length; i++) ...[
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onRowTap != null ? () => onRowTap!(rows[i]) : null,
                      hoverColor: lg.ink.withValues(alpha: 0.025),
                      child: Container(
                        constraints: BoxConstraints(minHeight: rowH),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          border: i < rows.length - 1
                              ? Border(
                                  bottom: BorderSide(color: lg.hairline, width: 1),
                                )
                              : null,
                        ),
                        child: Row(
                          children: [
                            for (final col in columns)
                              _buildCellBox(
                                col,
                                Align(
                                  alignment: col.align == TextAlign.end
                                      ? Alignment.centerRight
                                      : col.align == TextAlign.center
                                          ? Alignment.center
                                          : Alignment.centerLeft,
                                  child: DefaultTextStyle.merge(
                                    style: LgText.body(lg),
                                    child: col.cell(context, rows[i]),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCellBox(LgTableColumn<T> col, Widget child) {
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: child,
    );
    if (col.width != null) {
      return SizedBox(width: col.width, child: padded);
    }
    return Expanded(flex: col.flex, child: padded);
  }
}
