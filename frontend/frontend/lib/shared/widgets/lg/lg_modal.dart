import 'package:flutter/material.dart';
import '../../../app/theme/lg_tokens.dart';
import 'lg_button.dart';

/// Modal dialog cloned from `LaboratoryManagement/Frontend/src/components/ui/Modal.tsx`:
/// r 12 window radius, solid surface, 1px hairline border, header with close button,
/// scrollable body, optional footer separated by hairlines.
Future<T?> showLgModal<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  IconData? icon,
  Color? iconColor,
  double maxWidth = 520,
  required Widget Function(BuildContext dialogContext) builder,
  List<Widget> Function(BuildContext dialogContext)? footerBuilder,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: LgColors.of(context).scrim,
    builder: (ctx) => _LgModalDialog(
      title: title,
      subtitle: subtitle,
      icon: icon,
      iconColor: iconColor,
      maxWidth: maxWidth,
      body: builder(ctx),
      footer: footerBuilder?.call(ctx),
    ),
  );
}

class _LgModalDialog extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final double maxWidth;
  final Widget body;
  final List<Widget>? footer;

  const _LgModalDialog({
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    required this.maxWidth,
    required this.body,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final screenH = MediaQuery.sizeOf(context).height;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: lg.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: LgRadius.windowAll,
        side: BorderSide(color: lg.hairline, width: 1),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: screenH * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (icon != null) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 2, right: 10),
                      child: Icon(icon, size: 20, color: iconColor ?? lg.ink2),
                    ),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: LgText.title2(lg)),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(subtitle!, style: LgText.callout(lg)),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    icon: Icon(Icons.close_rounded, size: 18, color: lg.ink2),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: lg.hairline),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: body,
              ),
            ),
            if (footer != null && footer!.isNotEmpty) ...[
              Divider(height: 1, color: lg.hairline),
              Container(
                color: lg.surface2,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: footer!,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Confirmation dialog styled after `ConfirmDialog.tsx`.
Future<bool> showLgConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Xác nhận',
  String cancelLabel = 'Hủy',
  bool destructive = false,
  IconData? icon,
}) async {
  final lg = LgColors.of(context);
  final confirmed = await showLgModal<bool>(
    context: context,
    title: title,
    icon: icon ?? (destructive ? Icons.warning_amber_rounded : Icons.help_outline_rounded),
    iconColor: destructive ? lg.dangerText : lg.ink2,
    maxWidth: 420,
    builder: (ctx) => Text(message, style: LgText.body(lg, color: lg.ink2)),
    footerBuilder: (ctx) => [
      LgButton(
        label: cancelLabel,
        variant: LgButtonVariant.secondary,
        onPressed: () => Navigator.of(ctx).pop(false),
      ),
      LgButton(
        label: confirmLabel,
        variant: destructive ? LgButtonVariant.destructive : LgButtonVariant.accent,
        onPressed: () => Navigator.of(ctx).pop(true),
      ),
    ],
  );
  return confirmed == true;
}
